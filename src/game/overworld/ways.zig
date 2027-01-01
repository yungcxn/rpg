//! the ways over what stops him: the main road up a step, the bridges over the water

const std = @import("std");
const cliff = @import("cliff.zig");
const lay = @import("lay.zig");
const Source = @import("Source.zig");
const layout = @import("engine:shader/layout.zig");

const WaysCut = @import("ways/Cut.zig");
const bridge = @import("ways/bridge.zig");

pub const Placed = struct {
    // drawn on the ground, in this order: he walks over them
    flats: std.ArrayList(layout.Sprite) = .empty,
    // sorted by the row of their feet
    standing: std.ArrayList(layout.Sprite) = .empty,
    // river he may walk over all the same: a bridge's way reaches over it
    open: std.ArrayList([2]u16) = .empty,
};

/// between cliff.mark and lay.grounds: beside a road up no wall stands, its slopes do
pub fn mark(source: *const Source, shown: *lay.Shown) !void {
    var cuts: WaysCut.Iterator = .{ .source = source };
    while (try cuts.next()) |cut| cut.mark(source, shown);
}

/// after cliff.build
pub fn build(gpa: std.mem.Allocator, land: cliff.Land, out: *Placed) !void {
    var cuts: WaysCut.Iterator = .{ .source = land.source };
    while (try cuts.next()) |cut| try cut.build(gpa, land);
    try bridge.build(gpa, land, .{
        .flats = &out.flats,
        .standing = &out.standing,
        .open = &out.open,
    });
    std.mem.sort(layout.Sprite, out.standing.items, {}, foot_higher);
}

fn foot_higher(_: void, a: layout.Sprite, b: layout.Sprite) bool {
    return foot(a) < foot(b);
}

/// the row it stands on, px
pub fn foot(sprite: layout.Sprite) f32 {
    const size: layout.Size = @bitCast(sprite.size);
    const rows = @as(i32, size.h) * layout.tile_px - size.feet_up;
    return sprite.y + @as(f32, @floatFromInt(rows));
}

test {
    _ = WaysCut;
    _ = bridge;
}
