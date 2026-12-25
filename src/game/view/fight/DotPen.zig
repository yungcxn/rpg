//! dots on the frame's sorted list for the fx drawn as the mockups drew them (art/form/vampire/ink)

sorted: *Sorted,
key: f32,
// a struck machine's oil: the blood colors swapped, null drawn as given
remap: ?*const [16]palette.Color = null,

const DotPen = @This();

const std = @import("std");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const dither = @import("engine:shader/dither.zig");
const cell = @import("engine:sheet/cell.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const particle_kind = @import("../../fx/particle/kind.zig");

/// blood's colors as a machine bleeds them: black oil, its dark navy, a sky sheen
/// (kb/design/forms.txt: a colour change only)
const oil = blk: {
    var map: [16]palette.Color = undefined;
    for (&map, 0..) |*to, i| to.* = @fromBackingInt(@intCast(i));
    map[@backingInt(palette.Color.red)] = .ink;
    map[@backingInt(palette.Color.wine)] = .navy;
    map[@backingInt(palette.Color.pink)] = .sky;
    break :blk map;
};

// a dead thing's: dry chips where flesh bleeds
const bone = blk: {
    var map: [16]palette.Color = undefined;
    for (&map, 0..) |*to, i| to.* = @fromBackingInt(@intCast(i));
    map[@backingInt(palette.Color.red)] = .sand;
    map[@backingInt(palette.Color.wine)] = .rust;
    map[@backingInt(palette.Color.pink)] = .snow;
    break :blk map;
};

/// blood gone cold: a vein with no wound under it, a sword called with no blood to pay it
pub const cold = blk: {
    var map: [16]palette.Color = undefined;
    for (&map, 0..) |*to, i| to.* = @fromBackingInt(@intCast(i));
    map[@backingInt(palette.Color.red)] = .blue;
    map[@backingInt(palette.Color.wine)] = .navy;
    map[@backingInt(palette.Color.pink)] = .sky;
    break :blk map;
};

/// what a mob bleeds as a pen's color swap, null: as drawn
pub fn remap_of(bleeds: particle_kind.Bleed) ?*const [16]palette.Color {
    return switch (bleeds) {
        .blood => null,
        .oil => &oil,
        .bone => &bone,
    };
}

pub fn bleeding(sorted: *Sorted, key: f32, bleeds: particle_kind.Bleed) DotPen {
    return .{ .sorted = sorted, .key = key, .remap = remap_of(bleeds) };
}

// a point to its px, halves to the even side (as the mockups' canvas rounds)
pub fn half_even(v: f64) f32 {
    const even = if (@abs(v - @trunc(v)) == 0.5) 2 * @round(v / 2) else @round(v);
    return @floatCast(even);
}

pub fn put(self: DotPen, x: f64, y: f64, color: palette.Color) void {
    const shown = if (self.remap) |map| map[@backingInt(color)] else color;
    const sheet_cell = game_fx_particle.shape_cell(.dot, shown, false);
    const origin = game_fx_particle.origin;
    const corner = [2]f32{ half_even(x) - origin[0], half_even(y) - origin[1] };
    self.sorted.add_keyed(cell.sprite(corner[0], corner[1], sheet_cell, 1, 1), self.key);
}

/// the 4x4 dither keeps `share` at a px (as the mockups' canvas keeps it)
pub fn kept(_: DotPen, x: f64, y: f64, share: f64) bool {
    const column: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(x))), 4));
    const row: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(y))), 4));
    return @as(f64, @floatFromInt(dither.bayer4(column, row))) < share * 16;
}

test "a point rounds half to even, as the mockups' canvas does" {
    try std.testing.expectEqual(@as(f32, 2), half_even(2.5));
    try std.testing.expectEqual(@as(f32, 4), half_even(3.5));
    try std.testing.expectEqual(@as(f32, 3), half_even(2.6));
    try std.testing.expectEqual(@as(f32, -2), half_even(-2.5));
}
