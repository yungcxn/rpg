//! a shape drawn apart round a px, then laid on the world a row at a time in a line of ink

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const Color = palette.Color;

const Apart = @This();

const word = Weave.word;
/// px to each side of its middle at most
pub const widest = 64;
const most = 2 * widest + 3;
const Row = [std.mem.alignForward(usize, most, word)]u8;

// one empty px all round; stale past `side`
px: [most]Row,
side: usize,
// the world px of its px 0, 0
corner: [2]i32,

/// clean, `reach` px to all sides of the whole px `at`: what is put past them is dropped
pub fn begin(apart: *Apart, at: [2]f64, reach: usize) Pen {
    apart.side = 2 * reach + 3;
    const off: i32 = @intCast(reach + 1);
    apart.corner = .{ Weave.px_of(at[0]) - off, Weave.px_of(at[1]) - off };
    for (0..apart.words()) |i| {
        // whole words down a column: along a row they would become a call each row
        for (apart.px[0..apart.side]) |*row| row[word * i ..][0..word].* = @splat(0);
    }
    return .{ .apart = apart, .off = off };
}

// of a row, its last px left out: nothing is ever put there
fn words(apart: *const Apart) usize {
    return (apart.side - 1 + word - 1) / word;
}

/// px from its middle, a half to the even one
pub const Pen = struct {
    apart: *Apart,
    off: i32,

    pub fn put(pen: Pen, x: f64, y: f64, color: Color) void {
        // what is under the first is over all of them
        const column: u32 = @bitCast(Weave.px_of(x) + pen.off - 1);
        const row: u32 = @bitCast(Weave.px_of(y) + pen.off - 1);
        const inside = pen.apart.side - 2;
        if (column >= inside or row >= inside) return;
        pen.apart.px[row + 1][column + 1] = @backingInt(color);
    }
};

/// what was put since `begin`, a px of ink round it, none past its reach
pub fn lay(apart: *const Apart, on: anytype) void {
    const count = apart.words();
    var over: Line = @splat(0);
    var own = apart.drawn(1);
    for (1..apart.side - 1) |y| {
        const under = apart.drawn(y + 1);
        for (0..count) |i| {
            const before = if (i > 0) own[i - 1] >> word - 1 else 0;
            const after = if (i + 1 < count) own[i + 1] << word - 1 else 0;
            const near = own[i] << 1 | before | own[i] >> 1 | after | over[i] | under[i];
            var shown = own[i] | near;
            if (i == 0) shown &= ~@as(u64, 1);
            if (i + 1 == count) shown &= ~@as(u64, 0) >> @intCast(word * count + 1 - apart.side);
            if (shown == 0) continue;
            const px: @Vector(word, u8) = apart.px[y][word * i ..][0..word].*;
            const ink: @Vector(word, u8) = @splat(@backingInt(Color.ink));
            const row: [word]u8 = @select(u8, px == @as(@Vector(word, u8), @splat(0)), ink, px);
            const x = apart.corner[0] + @as(i32, @intCast(word * i));
            Weave.put_row(on, .{ x, apart.corner[1] + @as(i32, @intCast(y)) }, shown, &row);
        }
        over = own;
        own = under;
    }
}

// a bit a px of a row
const Line = [@sizeOf(Row) / word]u64;

fn drawn(apart: *const Apart, y: usize) Line {
    var line: Line = @splat(0);
    for (line[0..apart.words()], 0..) |*bits, i| {
        const row: @Vector(word, u8) = apart.px[y][word * i ..][0..word].*;
        bits.* = ~@as(u64, @bitCast(row == @as(@Vector(word, u8), @splat(0))));
    }
    return line;
}

test "apart: it lays what the scratch lays, its line of ink over a word's end too" {
    const t = std.testing;
    const Scratch = @import("../../cyborg/Scratch.zig");
    const scraps_shape = @import("../flag/Scraps/shape.zig");
    const PxSum = @import("../gun/piece/PxSum.zig");
    var apart: Apart = undefined;
    var scratch: Scratch = undefined;
    var rolls: number.Rolls = .init(3);
    for ([_]usize{ 5, 31, 40, 64 }) |reach| {
        var got: u64 = 0;
        var want: u64 = 0;
        const at = [2]f64{ 90, 70 };
        const pen = apart.begin(at, reach);
        const spot = scraps_shape.spot(PxSum{ .sum = &want }, at);
        const other = spot.apart(&scratch, reach);
        const far: f64 = @floatFromInt(reach + 2);
        for (0..300) |_| {
            const x = rolls.between(-far, far);
            const y = rolls.between(-far, far);
            const color: Color = @fromBackingInt(@as(u4, @intCast(1 + rolls.below(15))));
            pen.put(x, y, color);
            other.put(x, y, color);
        }
        apart.lay(PxSum{ .sum = &got });
        spot.edged(&scratch, .ink);
        try t.expect(want != 0);
        try t.expectEqual(want, got);
    }
}
