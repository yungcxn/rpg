//! her hull, bow to the right: 1 a sloop, 2 a brig, 3 a red band and a skull at her bow

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const cloth_px = @import("../../flag/Cloth/cloth_px.zig");
const letters = @import("../letters.zig");
const Color = palette.Color;

/// px from her stern to where her bowsprit begins, by level - 1
pub const lengths = [3]i32{ 72, 100, 128 };
/// gun ports in her side
pub const ports = [3]u8{ 3, 5, 7 };
pub const most_ports = 7;

/// a port's left upper px, from her stern and her waterline
pub fn port(level: u2, index: usize) [2]i32 {
    const first: i32 = switch (level) {
        1 => 12,
        2 => 17,
        else => 22,
    };
    return .{ first + 13 * @as(i32, @intCast(index)), -9 };
}

const left = -2;
const top = -36;
const columns = 160;
const rows = 40;
const Drawn = [rows][columns]Color;
const words = std.math.divCeil(usize, columns, 64) catch unreachable;
// laid 64 px of a row at once: which there are, and their colors
const Sheet = struct { there: [rows][words]u64, px: [rows][words][64]u8 };
const sheets = [3]Sheet{ sheet(1), sheet(2), sheet(3) };

pub fn draw(canvas: anytype, level: u2) void {
    const own = &sheets[level - 1];
    for (&own.there, &own.px, 0..) |*there, *px, y| for (there, px, 0..) |bits, *colors, word| {
        const x = @as(i32, @intCast(word * 64)) + left;
        if (bits != 0) canvas.put_row(x, @as(i32, @intCast(y)) + top, bits, colors);
    };
}

fn sheet(comptime level: u2) Sheet {
    @setEvalBranchQuota(200_000);
    const own = build(level);
    var out: Sheet = .{ .there = @splat(@splat(0)), .px = @splat(@splat(@splat(0))) };
    for (&own, 0..) |*row, y| for (row, 0..) |color, x| {
        if (color == .clear) continue;
        out.there[y][x / 64] |= @as(u64, 1) << @intCast(x % 64);
        out.px[y][x / 64][x % 64] = @backingInt(color);
    };
    return out;
}

fn build(comptime level: u2) Drawn {
    @setEvalBranchQuota(2_000_000);
    const n = lengths[level - 1];
    var own: Drawn = @splat(@splat(.clear));
    var x: i32 = 0;
    while (x < n) : (x += 1) {
        const from = deck(x, n);
        var y = whole(from);
        while (y <= keel(x, n)) : (y += 1) {
            const down = whole(cyborg_ink.float(y) - from);
            set(&own, x, y, plank(x, down));
        }
    }
    var i: i32 = 0;
    while (i < 24) : (i += 1) {
        const y = whole(deck(n - 1, n) - cyborg_ink.float(i) * 0.42);
        set(&own, n - 3 + i, y, .blue);
        set(&own, n - 3 + i, y + 1, .navy);
    }
    if (level == 3) bow(&own, n);
    return inked(&own);
}

fn plank(x: i32, down: i32) Color {
    const seam = @mod(down, 4) == 2 and @mod(x + down * 5, 13) != 0;
    const worn = @mod(x * 5 + down * 3, 23) == 0;
    const wood: Color = if (worn) .blue else .navy;
    return switch (down) {
        0 => .sky,
        1 => .blue,
        2 => .ink,
        else => if (seam) .ink else wood,
    };
}

// it looks: its eyes are red
fn bow(own: *Drawn, n: i32) void {
    var y: i32 = -1;
    while (y <= letters.skull.len) : (y += 1) {
        var x: i32 = -1;
        while (x <= letters.skull[0].len) : (x += 1) {
            const bone = skull_at(x, y);
            const near = [4]u8{
                skull_at(x + 1, y), skull_at(x - 1, y), skull_at(x, y + 1), skull_at(x, y - 1),
            };
            const rim = std.mem.findScalar(u8, &near, 'W') != null;
            const color: Color = switch (bone) {
                'k' => .red,
                '.' => if (rim) .ink else continue,
                else => cloth_px.color_of(bone),
            };
            set(own, n - 3 + x, y - 21, color);
        }
    }
    var x: i32 = 4;
    while (x < n - 10) : (x += 1)
        set(own, x, @mod(@divFloor(x, 7), 2) - 4, if (@mod(x, 7) < 5) .red else .ink);
}

fn skull_at(x: i32, y: i32) u8 {
    if (x < 0 or y < 0 or y >= letters.skull.len or x >= letters.skull[0].len) return '.';
    return letters.skull[@intCast(y)][@intCast(x)];
}

fn deck(x: i32, n: i32) f64 {
    const long = cyborg_ink.float(n);
    const ahead = @max(0, (cyborg_ink.float(x) - long * 0.74) / (long * 0.26));
    const behind = @max(0, (long * 0.17 - cyborg_ink.float(x)) / (long * 0.17));
    return -16 - 7 * ahead * ahead - 7 * std.math.pow(f64, behind, 0.6);
}

fn keel(x: i32, n: i32) i32 {
    const long = cyborg_ink.float(n);
    if (cyborg_ink.float(x) < long * 0.86) return 0;
    const share = (cyborg_ink.float(x) - long * 0.86) / (long * 0.14);
    return -whole(std.math.pow(f64, share, 1.7) * 18);
}

fn set(own: *Drawn, x: i32, y: i32, color: Color) void {
    own[@intCast(y - top)][@intCast(x - left)] = color;
}

fn inked(own: *const Drawn) Drawn {
    var out = own.*;
    for (own, 0..) |*row, y| for (row, 0..) |color, x| {
        if (color != .clear) continue;
        const near = [4]Color{
            if (x > 0) row[x - 1] else .clear,
            if (x + 1 < columns) row[x + 1] else .clear,
            if (y > 0) own[y - 1][x] else .clear,
            if (y + 1 < rows) own[y + 1][x] else .clear,
        };
        for (near) |side| {
            if (side != .clear and side != .ink) out[y][x] = .ink;
        }
    };
    return out;
}

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}
