//! a shape drawn apart, then laid on the world with an edge round it: a tool, a clod, a figure

const std = @import("std");
const palette = @import("palette");
const dither = @import("engine:shader/dither.zig");

pub const columns = 448;
pub const rows = 192;

// a row's px are stale until it is drawn in
px: [rows][columns]u8 = undefined,
// the columns drawn in each row
spans: [rows]Span,
// its px 0, 0 on the world, and how much of it the view shows
corner: [2]f64,
size: [2]usize,

const Scratch = @This();

const Span = struct {
    from: u16 = columns,
    to: u16 = 0,

    fn empty(span: Span) bool {
        return span.from > span.to;
    }
};

/// set in place: a value of it is 86 KB to copy
pub fn begin(scratch: *Scratch, corner: [2]f64, size: [2]usize) void {
    std.debug.assert(size[0] <= columns and size[1] <= rows);
    scratch.corner = .{ @floor(corner[0]), @floor(corner[1]) };
    scratch.size = size;
    scratch.empty_rows();
}

// the rows of its size, no others are read
fn empty_rows(scratch: *Scratch) void {
    for (scratch.spans[0..scratch.size[1]]) |*span| span.* = .{};
}

pub fn put(scratch: *Scratch, x: f64, y: f64, color: palette.Color) void {
    const column = half_even(x) - scratch.corner[0];
    const row = half_even(y) - scratch.corner[1];
    if (color == .clear or column < 0 or row < 0) return;
    if (column >= to_float(scratch.size[0]) or row >= to_float(scratch.size[1])) return;
    const at: usize = @intFromFloat(row);
    const across: u16 = @intFromFloat(column);
    const span = &scratch.spans[at];
    if (span.empty()) scratch.px[at] = @splat(0);
    span.from = @min(span.from, across);
    span.to = @max(span.to, across);
    scratch.px[at][across] = @backingInt(color);
}

/// whether row `y` holds anything
pub fn drawn(scratch: *const Scratch, y: usize) bool {
    return !scratch.spans[y].empty();
}

pub fn kept(_: *const Scratch, x: f64, y: f64, share: f64) bool {
    const column: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(x))), 4));
    const row: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(y))), 4));
    return @as(f64, @floatFromInt(dither.bayer4(column, row))) < share * 16;
}

/// what it holds onto `pen`, its outline in `edge`, nothing under the world's line `floor`; empty
/// after
pub fn lay(scratch: *Scratch, pen: anytype, edge: palette.Color, floor: f64) void {
    scratch.lay_but(.clear, pen, edge, floor);
}

/// the same, but px of `edgeless` get no outline of their own
pub fn lay_but(
    scratch: *Scratch,
    comptime edgeless: palette.Color,
    pen: anytype,
    edge: palette.Color,
    floor: f64,
) void {
    const w, const h = scratch.size;
    for (0..h) |y| {
        const world_y = scratch.corner[1] + to_float(y);
        if (world_y > floor) break;
        const own_row = scratch.spans[y];
        const over: Span = if (y > 0) scratch.spans[y - 1] else .{};
        const under: Span = if (y + 1 < h) scratch.spans[y + 1] else .{};
        const from = @min(own_row.from -| 1, over.from, under.from);
        const to = @min(w, @max(own_row.to + 2, over.to + 1, under.to + 1));
        for (from..@max(from, to)) |x| {
            const own = if (own_row.empty()) 0 else scratch.px[y][x];
            const near = own == 0 and
                ((!over.empty() and has_edge(edgeless, scratch.px[y - 1][x])) or
                    (!under.empty() and has_edge(edgeless, scratch.px[y + 1][x])) or
                    (!own_row.empty() and
                        ((x > 0 and has_edge(edgeless, scratch.px[y][x - 1])) or
                            (x + 1 < w and has_edge(edgeless, scratch.px[y][x + 1])))));
            if (own == 0 and !near) continue;
            const color = if (near) edge else @as(palette.Color, @fromBackingInt(@intCast(own)));
            pen.put(scratch.corner[0] + to_float(x), world_y, color);
        }
    }
    scratch.empty_rows();
}

inline fn has_edge(comptime edgeless: palette.Color, px: u8) bool {
    return px != 0 and (edgeless == .clear or px != @backingInt(edgeless));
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
