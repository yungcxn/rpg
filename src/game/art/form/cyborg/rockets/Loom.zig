//! the strands of a rocket's smoke before they are laid: whose each px is, so one cuts the other

const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");

pub const columns = 320;
pub const rows = 192;

// a row is stale until it is drawn in
px: [rows][columns]Px = undefined,
spans: [rows]Span,
// its px 0, 0 on the world
corner: [2]f64,
size: [2]usize,

const Loom = @This();
const Span = struct { from: u16 = columns, to: u16 = 0 };
// a strand from 1 on, 0: none; a px cut away keeps whose it was, `burns`: it just left the nozzle
const Px = packed struct(u8) {
    color: palette.Color = .clear,
    strand: u2 = 0,
    burns: bool = false,
    _: u1 = 0,
};
pub const Way = enum { lies, cuts, gives };

/// set in place: a value of it is 60 KB to copy
pub fn begin(loom: *Loom, corner: [2]f64, size: [2]usize) void {
    loom.corner = .{ @floor(corner[0]), @floor(corner[1]) };
    loom.size = .{ @min(columns, size[0]), @min(rows, size[1]) };
    for (loom.spans[0..loom.size[1]]) |*span| span.* = .{};
}

/// a strand's px at whole x, y of the world: on top it `cuts` a gap into the one it crosses, else
/// it `gives` way to its own. false: nothing was put
pub fn put(
    loom: *Loom,
    x: f64,
    y: f64,
    own: Px,
    how: Way,
) bool {
    const column = x - loom.corner[0];
    const row = y - loom.corner[1];
    // a px of rim left free on all sides
    if (column < 1 or row < 1) return false;
    if (column >= to_float(loom.size[0] - 1) or row >= to_float(loom.size[1] - 1)) return false;
    const i: usize = @intFromFloat(column);
    const j: usize = @intFromFloat(row);
    switch (how) {
        .lies => {},
        .cuts => for ([4][2]usize{
            .{ i - 1, j }, .{ i + 1, j }, .{ i, j - 1 }, .{ i, j + 1 },
        }) |at| {
            const other = loom.whose(at[0], at[1]);
            if (other != 0 and other != own.strand) loom.px[at[1]][at[0]].color = .clear;
        },
        .gives => if (loom.whose(i, j) == own.strand) return false,
    }
    const span = &loom.spans[j];
    if (span.from > span.to) loom.px[j] = @splat(.{});
    span.from = @min(span.from, @as(u16, @intCast(i)));
    span.to = @max(span.to, @as(u16, @intCast(i)));
    loom.px[j][i] = own;
    return true;
}

fn whose(loom: *const Loom, i: usize, j: usize) u2 {
    const span = loom.spans[j];
    return if (span.from > span.to) 0 else loom.px[j][i].strand;
}

/// what has cooled is in the light of the hour
pub fn lay(loom: *const Loom, pen: anytype) void {
    const cold = cyborg_ink.in_light(pen, &.{});
    for (0..loom.size[1]) |j| {
        const span = loom.spans[j];
        if (span.from > span.to) continue;
        const y = loom.corner[1] + to_float(j);
        for (loom.px[j][span.from .. span.to + 1], span.from..) |own, i| {
            if (own.color == .clear) continue;
            (if (own.burns) pen else cold).put(loom.corner[0] + to_float(i), y, own.color);
        }
    }
}

fn to_float(n: usize) f64 {
    return @floatFromInt(n);
}

test "loom: the strand on top cuts a gap into the one it crosses, never into its own" {
    const t = @import("std").testing;
    const Tally = struct {
        sky: usize = 0,
        sand: usize = 0,
        pub fn put(tally: *@This(), _: f64, _: f64, color: palette.Color) void {
            if (color == .sky) tally.sky += 1 else tally.sand += 1;
        }
    };
    var loom: Loom = undefined;
    loom.begin(.{ 100, 50 }, .{ 20, 10 });
    for (102..112) |x| _ = loom.put(to_float(x), 55, .{ .color = .sky, .strand = 1 }, .lies);
    for (52..58) |y| _ = loom.put(107, to_float(y), .{ .color = .sand, .strand = 2 }, .cuts);
    try t.expect(!loom.put(107, 55, .{ .color = .sky, .strand = 2 }, .gives));
    try t.expect(!loom.put(100, 55, .{ .color = .sky, .strand = 1 }, .lies));
    var tally: Tally = .{};
    loom.lay(&tally);
    try t.expectEqual(Tally{ .sky = 7, .sand = 6 }, tally);
}
