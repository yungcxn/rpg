//! a shape drawn apart, then laid on the world with an edge round it: a tool, a clod, a figure

const std = @import("std");
const palette = @import("palette");
const dither = @import("engine:shader/dither.zig");

pub const columns = 448;
pub const rows = 192;

// a row's px are stale until it is drawn in
px: [rows][columns]u8 = undefined,
drawn: [rows]bool,
// its px 0, 0 on the world, and how much of it the view shows
corner: [2]f64,
size: [2]usize,

const Scratch = @This();

/// set in place: a value of it is 86 KB to copy
pub fn begin(scratch: *Scratch, corner: [2]f64, size: [2]usize) void {
    std.debug.assert(size[0] <= columns and size[1] <= rows);
    scratch.corner = .{ @floor(corner[0]), @floor(corner[1]) };
    scratch.size = size;
    scratch.drawn = @splat(false);
}

pub fn put(scratch: *Scratch, x: f64, y: f64, color: palette.Color) void {
    const column = half_even(x) - scratch.corner[0];
    const row = half_even(y) - scratch.corner[1];
    if (color == .clear or column < 0 or row < 0) return;
    if (column >= to_float(scratch.size[0]) or row >= to_float(scratch.size[1])) return;
    const at: usize = @intFromFloat(row);
    if (!scratch.drawn[at]) scratch.px[at] = @splat(0);
    scratch.drawn[at] = true;
    scratch.px[at][@intFromFloat(column)] = @backingInt(color);
}

pub fn kept(_: *const Scratch, x: f64, y: f64, share: f64) bool {
    const column: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(x))), 4));
    const row: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(y))), 4));
    return @as(f64, @floatFromInt(dither.bayer4(column, row))) < share * 16;
}

/// what it holds onto `pen`, its outline in `edge`, nothing under the world's line `floor`; empty
/// after
pub fn lay(scratch: *Scratch, pen: anytype, edge: palette.Color, floor: f64) void {
    const w, const h = scratch.size;
    for (0..h) |y| {
        const world_y = scratch.corner[1] + to_float(y);
        const above = y > 0 and scratch.drawn[y - 1];
        const below = y + 1 < h and scratch.drawn[y + 1];
        if (world_y > floor) break;
        if (!scratch.drawn[y] and !above and !below) continue;
        for (0..w) |x| {
            const own = if (scratch.drawn[y]) scratch.px[y][x] else 0;
            const near = own == 0 and
                ((above and scratch.px[y - 1][x] != 0) or
                    (below and scratch.px[y + 1][x] != 0) or
                    (scratch.drawn[y] and
                        ((x > 0 and scratch.px[y][x - 1] != 0) or
                            (x + 1 < w and scratch.px[y][x + 1] != 0))));
            if (own == 0 and !near) continue;
            const color = if (near) edge else @as(palette.Color, @fromBackingInt(@intCast(own)));
            pen.put(scratch.corner[0] + to_float(x), world_y, color);
        }
    }
    scratch.drawn = @splat(false);
}

fn to_float(n: usize) f64 {
    return @floatFromInt(n);
}

// as every pen rounds: a half to the even px
fn half_even(value: f64) f64 {
    const down = @floor(value);
    if (value - down != 0.5) return @round(value);
    return if (@mod(down, 2) == 0) down else down + 1;
}

test "scratch: a px gets its edge, none under the floor or off the view, then it is empty" {
    const t = std.testing;
    const Tally = struct {
        ink: usize = 0,
        snow: usize = 0,
        low: f64 = 0,
        pub fn put(tally: *@This(), _: f64, y: f64, color: palette.Color) void {
            if (color == .snow) tally.snow += 1 else tally.ink += 1;
            tally.low = @max(tally.low, y);
        }
    };
    var scratch: Scratch = undefined;
    scratch.begin(.{ 100, 50 }, .{ 20, 10 });
    scratch.put(105.5, 54, .snow);
    scratch.put(99, 54, .snow);
    scratch.put(105, 60, .snow);
    var free: Tally = .{};
    scratch.lay(&free, .ink, 500);
    try t.expectEqual(Tally{ .ink = 4, .snow = 1, .low = 55 }, free);
    var none: Tally = .{};
    scratch.lay(&none, .ink, 500);
    try t.expectEqual(Tally{}, none);
    scratch.put(105.5, 54, .snow);
    var cut: Tally = .{};
    scratch.lay(&cut, .ink, 54);
    try t.expectEqual(Tally{ .ink = 3, .snow = 1, .low = 54 }, cut);
}
