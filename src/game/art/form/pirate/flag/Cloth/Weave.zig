//! a drawing of the flag made apart: px with their glow, then laid out with the ink round them

// not cyborg/Scratch.zig: ink gets no second line of ink here, fire lies under the cloth's own
// line, and what glows is known by the px, not by its color
const std = @import("std");
const palette = @import("palette");
const Color = palette.Color;

pub const side = 176;
/// for `lay`: all of it
pub const no_floor = std.math.inf(f64);

const glow_bit: u8 = 0x10;
// filled in where the cloth was torn by its own turning: no neighbor counts it
const mended_bit: u8 = 0x20;
const color_bits: u8 = 0x0f;

// one empty px all round, a row a whole number of words
px: Plane,
// stale till something burns
fire: Plane,
burns: bool,
// the world px of 1, 1
corner: [2]i32,
size: [2]usize,

const Weave = @This();

/// room for all from `from` to `to`; what is past `side` px is dropped
pub fn begin(weave: *Weave, from: [2]f64, to: [2]f64) void {
    for (&weave.corner, &weave.size, from, to) |*corner, *size, low, high| {
        corner.* = @intFromFloat(@floor(low));
        size.* = @intFromFloat(std.math.clamp(@ceil(high) - @floor(low) + 1, 1, side));
    }
    weave.burns = false;
    weave.clear(&weave.px);
}

fn clear(weave: *const Weave, plane: *Plane) void {
    // whole words down a column: along a row they would become a call each row
    for (0..weave.words()) |i| {
        for (plane[0 .. weave.size[1] + 2]) |*row| row[word * i ..][0..word].* = @splat(0);
    }
}

fn words(weave: *const Weave) usize {
    return (weave.size[0] + 2 + word - 1) / word;
}

fn spot(weave: *const Weave, x: f64, y: f64) ?[2]usize {
    // what is under 0 is over all sizes
    const column: u32 = @bitCast(px_of(x) - weave.corner[0]);
    const row: u32 = @bitCast(px_of(y) - weave.corner[1]);
    if (column >= weave.size[0] or row >= weave.size[1]) return null;
    return .{ column + 1, row + 1 };
}

/// the px a place falls in: a half goes to the even one
pub fn px_of(x: f64) i32 {
    const whole = 0x1.8p52;
    return @truncate(@as(i64, @bitCast(x + whole)) - @as(i64, @bitCast(@as(f64, whole))));
}

pub fn put(weave: *Weave, x: f64, y: f64, color: Color, glows: bool) void {
    const at = weave.spot(x, y) orelse return;
    weave.px[at[1]][at[0]] = @backingInt(color) | if (glows) glow_bit else 0;
}

/// px across a stroke `put_across` takes, its middle the fourth
pub const across = 8;

/// a row of a stroke, its middle at a px: where `is`, `put` with a color a px
pub fn put_across(
    weave: *Weave,
    x: i32,
    y: i32,
    colors: @Vector(across, u8),
    is: @Vector(across, bool),
    glows: bool,
) void {
    const row: u32 = @bitCast(y - weave.corner[1]);
    // from the empty px on its left
    const from = x - 3 - weave.corner[0] + 1;
    if (row >= weave.size[1] or from <= -across or from > weave.size[0]) return;
    const line = &weave.px[row + 1];
    const start: usize = @intCast(std.math.clamp(from, 0, line.len - across));
    const past = from - @as(i32, @intCast(start));
    var shown: u8 = @bitCast(is);
    var own = colors;
    if (past != 0) {
        var wide: [3 * across]u8 = @splat(0);
        wide[across..][0..across].* = colors;
        own = wide[@intCast(across - past)..][0..across].*;
        shown = if (past < 0) shown >> @intCast(-past) else shown << @intCast(past);
    }
    // only its own columns, the px round them stay empty
    const columns = @as(@Vector(across, i32), @splat(@intCast(start))) + std.simd.iota(i32, across);
    const last: @Vector(across, i32) = @splat(@intCast(weave.size[0]));
    const inside = (columns >= @as(@Vector(across, i32), @splat(1))) & (columns <= last);
    if (glows) own |= @splat(glow_bit);
    const px = line[start..][0..across];
    const is_put = inside & @as(@Vector(across, bool), @bitCast(shown));
    px.* = @select(u8, is_put, own, @as(@Vector(across, u8), px.*));
}

/// only where nothing is yet
pub fn put_under(weave: *Weave, x: f64, y: f64, color: Color) void {
    const at = weave.spot(x, y) orelse return;
    if (weave.px[at[1]][at[0]] == 0) weave.px[at[1]][at[0]] = @backingInt(color);
}

/// a px of fire: the first on a spot stays, the drawing and its ink lie over it
pub fn burn(weave: *Weave, x: f64, y: f64, color: Color) void {
    const at = weave.spot(x, y) orelse return;
    if (!weave.burns) weave.clear(&weave.fire);
    weave.burns = true;
    if (weave.fire[at[1]][at[0]] == 0) weave.fire[at[1]][at[0]] = @backingInt(color);
}

/// no thread of grass shows through where it is stretched or turned; `front` 1: with the color to
/// its left, -1: to its right
pub fn mend(weave: *Weave, front: f64) void {
    for (0..weave.size[1] + 2) |y| for (0..weave.size[0] + 2) |x| {
        if (weave.px[y][x] != 0) continue;
        var first: u8 = 0;
        var near: usize = 0;
        var around_it = weave.around(&weave.px, x, y);
        if (front < 0) std.mem.swap(u8, &around_it[0], &around_it[1]);
        for (around_it) |own| {
            if (own == 0 or own & mended_bit != 0) continue;
            if (first == 0) first = own;
            near += 1;
        }
        if (near > 2) weave.px[y][x] = first | mended_bit;
    };
}

/// px of a row a pen takes at once
pub const word = 64;
const Plane = [side + 2][std.mem.alignForward(usize, side + 2, word)]u8;

// left, right, over, under
fn around(weave: *const Weave, plane: *const Plane, x: usize, y: usize) [4]u8 {
    return .{
        if (x > 0) plane[y][x - 1] else 0,
        if (x <= weave.size[0]) plane[y][x + 1] else 0,
        if (y > 0) plane[y - 1][x] else 0,
        if (y <= weave.size[1]) plane[y + 1][x] else 0,
    };
}

/// the drawing in its ink, over the fire in its `rim`, nothing under the world's line `floor`:
/// what glows on `burning`, the rest on `lit`
pub fn lay(weave: *const Weave, lit: anytype, burning: anytype, rim: Color, floor: f64) void {
    const rows = weave.size[1] + 2;
    const count = weave.words();
    const last = ~@as(u64, 0) >> @intCast(word * count - (weave.size[0] + 2));
    var over: Row = .{};
    var own: Row = .of(weave, 0);
    for (0..rows) |y| {
        const world_y = weave.corner[1] + @as(i32, @intCast(y)) - 1;
        if (to_float(world_y) > floor) return;
        const under: Row = if (y + 1 < rows) .of(weave, y + 1) else .{};
        for (0..count) |i| {
            // most drawings are mostly empty: a word of a row at a time
            const inside = if (i + 1 == count) last else ~@as(u64, 0);
            const cloth = (own.px[i] | beside(&over.colored, &own.colored, &under.colored, i)) &
                inside;
            const flames = if (weave.burns)
                (own.fire[i] | beside(&over.bare, &own.bare, &under.bare, i)) & inside & ~cloth
            else
                0;
            if (cloth | flames == 0) continue;
            const x = weave.corner[0] + @as(i32, @intCast(word * i)) - 1;
            weave.lay_word(lit, burning, rim, .{ y, i }, .{ x, world_y }, cloth, flames);
        }
        over = own;
        own = under;
    }
}

inline fn lay_word(
    weave: *const Weave,
    lit: anytype,
    burning: anytype,
    rim: Color,
    from: [2]usize,
    at: [2]i32,
    cloth: u64,
    flames: u64,
) void {
    const px: @Vector(word, u8) = weave.px[from[0]][word * from[1] ..][0..word].*;
    const none: @Vector(word, u8) = @splat(0);
    const ink: @Vector(word, u8) = @splat(@backingInt(Color.ink));
    var colors = @select(u8, px == none, ink, px & @as(@Vector(word, u8), @splat(color_bits)));
    if (flames != 0) {
        const fire: @Vector(word, u8) = weave.fire[from[0]][word * from[1] ..][0..word].*;
        const edge: @Vector(word, u8) = @splat(@backingInt(rim));
        const shown = @select(u8, fire == none, edge, fire);
        colors = @select(u8, @as(@Vector(word, bool), @bitCast(flames)), shown, colors);
    }
    const glows = cloth & ~are(px & @as(@Vector(word, u8), @splat(glow_bit)), 0) | flames;
    const row: [word]u8 = colors;
    if (comptime takes_rows(@TypeOf(lit)) and takes_rows(@TypeOf(burning))) {
        if (cloth & ~glows != 0) lit.put_row(at, cloth & ~glows, &row);
        if (glows != 0) burning.put_row(at, glows, &row);
        return;
    }
    var rest = cloth | flames;
    while (rest != 0) : (rest &= rest - 1) {
        const x: u6 = @intCast(@ctz(rest));
        const world_x = to_float(at[0]) + to_float(x);
        if (glows >> x & 1 != 0)
            burning.put(world_x, to_float(at[1]), color_of(row[x]))
        else
            lit.put(world_x, to_float(at[1]), color_of(row[x]));
    }
}

/// a pen may take a row of `word` px from a place on: a bit of `mask` a px, a color a byte
pub fn put_row(pen: anytype, at: [2]i32, mask: u64, row: *const [word]u8) void {
    if (comptime takes_rows(@TypeOf(pen))) return pen.put_row(at, mask, row);
    var rest = mask;
    while (rest != 0) : (rest &= rest - 1) {
        const x: u6 = @intCast(@ctz(rest));
        pen.put(to_float(at[0]) + to_float(x), to_float(at[1]), color_of(row[x]));
    }
}

fn takes_rows(comptime Pen: type) bool {
    return std.meta.hasMethod(Pen, "put_row");
}

// a bit a px of a row
const Line = [@typeInfo(@typeInfo(Plane).array.child).array.len / word]u64;

const Row = struct {
    // what is drawn; of that what gets ink round it: ink itself gets none
    px: Line = @splat(0),
    colored: Line = @splat(0),
    // the fire; of that what no cloth lies on: it gets a rim
    fire: Line = @splat(0),
    bare: Line = @splat(0),

    fn of(weave: *const Weave, y: usize) Row {
        var row: Row = .{};
        for (0..weave.words()) |i| {
            const px: @Vector(word, u8) = weave.px[y][word * i ..][0..word].*;
            const colors = px & @as(@Vector(word, u8), @splat(color_bits));
            row.px[i] = ~are(px, 0);
            row.colored[i] = ~(are(colors, 0) | are(colors, @backingInt(Color.ink)));
            if (!weave.burns) continue;
            row.fire[i] = ~are(weave.fire[y][word * i ..][0..word].*, 0);
            row.bare[i] = row.fire[i] & ~row.px[i];
        }
        return row;
    }
};

fn are(line: @Vector(word, u8), px: u8) u64 {
    return @bitCast(line == @as(@Vector(word, u8), @splat(px)));
}

// word i of what lies left, right, over, under
fn beside(over: *const Line, own: *const Line, under: *const Line, i: usize) u64 {
    const before = if (i > 0) own[i - 1] >> word - 1 else 0;
    const after = if (i + 1 < own.len) own[i + 1] << word - 1 else 0;
    return own[i] << 1 | before | own[i] >> 1 | after | over[i] | under[i];
}

fn color_of(px: u8) Color {
    return @fromBackingInt(@as(u4, @truncate(px & color_bits)));
}

fn to_float(n: anytype) f64 {
    return @floatFromInt(n);
}

test "weave: laid by rows it is what a px and its four neighbors ask for, fire and all" {
    const t = std.testing;
    const number = @import("../../../../base/number.zig");
    const PxSum = @import("../../gun/piece/PxSum.zig");
    var weave: Weave = undefined;
    var rolls: number.Rolls = .init(3);
    for ([_][2]f64{ .{ 176, 40 }, .{ 30, 9 }, .{ 300, 176 } }) |size| {
        weave.begin(.{ -7, -20 }, .{ size[0] - 8, size[1] - 21 });
        for (0..900) |i| {
            const x = rolls.between(-8, size[0]);
            const y = rolls.between(-21, size[1]);
            const color: Color = @fromBackingInt(@as(u4, @intCast(1 + rolls.below(15))));
            if (i % 3 == 0) weave.burn(x, y, color) else weave.put(x, y, color, i % 2 == 0);
        }
        weave.mend(1);
        for ([_]f64{ 6, no_floor }) |floor| {
            var got: [2]u64 = @splat(0);
            var want: [2]u64 = @splat(0);
            weave.lay(PxSum{ .sum = &got[0] }, PxSum{ .sum = &got[1] }, .wine, floor);
            weave.lay_plainly(PxSum{ .sum = &want[0] }, PxSum{ .sum = &want[1] }, .wine, floor);
            try t.expectEqual(want, got);
            try t.expect(got[0] != 0 and got[1] != 0);
        }
    }
}

test "weave: a row across a stroke is its px put one by one, over its edges none" {
    const t = std.testing;
    var row: Weave = undefined;
    var single: Weave = undefined;
    for ([_]*Weave{ &row, &single }) |weave| weave.begin(.{ 0, 0 }, .{ side + 9, 3 });
    for ([_]i32{ -9, -5, -1, 0, 4, 60, side - 3, side + 2, side + 9 }) |x| {
        for ([_]i32{ -1, 0, 3, 4 }) |y| {
            const colors = std.simd.iota(u8, across) + @as(@Vector(across, u8), @splat(1));
            const is: @Vector(across, bool) = @bitCast(@as(u8, 0b1101_1011));
            row.put_across(x, y, colors, is, true);
            for (0..across) |i| if (is[i]) {
                const at = x - 3 + @as(i32, @intCast(i));
                single.put(to_float(at), to_float(y), color_of(colors[i]), true);
            };
        }
    }
    for (row.px[0..6], single.px[0..6]) |*got, *want| try t.expectEqualSlices(u8, want, got);
}

// what `lay` lays, said px by px
fn lay_plainly(weave: *const Weave, lit: anytype, burning: anytype, rim: Color, floor: f64) void {
    for (0..weave.size[1] + 2) |y| for (0..weave.size[0] + 2) |x| {
        const at = [2]f64{
            to_float(weave.corner[0]) + to_float(x) - 1,
            to_float(weave.corner[1]) + to_float(y) - 1,
        };
        if (at[1] > floor) return;
        const own = weave.px[y][x];
        const fire = if (weave.burns) weave.fire[y][x] else 0;
        const cloths = weave.around(&weave.px, x, y);
        var inked = false;
        var rimmed = false;
        const around_it = weave.around(&weave.fire, x, y);
        const flames = if (weave.burns) around_it else [4]u8{ 0, 0, 0, 0 };
        for (cloths, flames) |cloth, flame| {
            const color = cloth & color_bits;
            inked = inked or (color != 0 and color != @backingInt(Color.ink));
            rimmed = rimmed or (flame != 0 and cloth == 0);
        }
        if (own & glow_bit != 0)
            burning.put(at[0], at[1], color_of(own))
        else if (own != 0)
            lit.put(at[0], at[1], color_of(own))
        else if (inked)
            lit.put(at[0], at[1], .ink)
        else if (fire != 0)
            burning.put(at[0], at[1], color_of(fire))
        else if (rimmed)
            burning.put(at[0], at[1], rim);
    };
}
