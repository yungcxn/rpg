//! what stands of the land in a frame, back to front: placed things, trees and tall plants merged

const std = @import("std");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const game_overworld = @import("../../overworld.zig");
const woods = @import("../../overworld/woods.zig");
const world_flora = @import("../../world/flora.zig");
const world_grid = @import("../../world/grid.zig");
const giant_shade = @import("giant_shade.zig");

pub const One = struct { key: f32, sprite: layout.Sprite };

/// px the highest thing of the land stands over the row it is sorted by
const tallest = 640;
// px behind his feet the giants before him lie as shade: what fights beside him stands on it
const shade_behind = 24;

const Stand = @This();

cam: [2]f32,
view: [2]f32,
wade: world_flora.Wade,
sprites: []const layout.Sprite,
keys: []const i32,
trees: []const woods.Item,
// the row the view ends at, px
bottom: i32,
// the giants that hide him, and the key all of them lie at
shades: []const layout.Sprite,
shades_key: f32,
// the tiles whose tall plant may reach the view, and the next one
first: [2]usize,
end: [2]usize,
at: [2]usize,

/// what was put down by hand and stands from row `top` to `last`, px, as a run of built.standing:
/// that list is by its keys, a wire's lies elsewhere than its lowest px
pub fn keyed(top: f32, last: f32) [2]usize {
    const keys = game_overworld.built.standing_keys;
    return .{
        std.sort.partitionPoint(i32, keys, top, key_above),
        std.sort.partitionPoint(i32, keys, last, key_above),
    };
}

/// what a frame's trees and shades lie in
pub const Room = struct {
    trees: [woods.most_trees]woods.Item,
    shades: [giant_shade.most]layout.Sprite,
};

/// `him`: px, the middle of the player's feet
pub fn over(
    room: *Room,
    wade: world_flora.Wade,
    him: @Vector(2, i32),
    cam: [2]f32,
    view: [2]f32,
) Stand {
    const built = game_overworld.built;
    const top = cam[1] - layout.cast_reach[1];
    const last = cam[1] + view[1] + layout.cast_reach[1] + tallest;
    const placed = keyed(top, last);
    const reach = [2]i32{ layout.cast_reach[0], layout.cast_reach[1] };
    const seen: woods.Rect = .of_view(cam, view, .{ 0, 0 });
    const shades: woods.Rect = .of_view(cam, view, reach);
    var trees = woods.trees(&game_overworld.grids.woods, seen, shades, &room.trees);
    const before_him = giant_shade.take(&trees, him, seen.bottom, &room.shades);
    const first = [2]usize{ tile_in(shades.left, .x), tile_in(shades.top, .y) };
    return .{
        .cam = cam,
        .view = view,
        .wade = wade,
        .sprites = built.standing[placed[0]..placed[1]],
        .keys = built.standing_keys[placed[0]..placed[1]],
        .trees = trees,
        .bottom = seen.bottom,
        .shades = before_him,
        .shades_key = @floatFromInt(him[1] - shade_behind),
        .first = first,
        .end = .{ tile_in(shades.right, .x) + 1, tile_in(shades.bottom, .y) + 1 },
        .at = first,
    };
}

pub fn next(stand: *Stand) ?One {
    stand.skip();
    const thing: f32 = if (stand.keys.len > 0) @floatFromInt(stand.keys[0]) else none;
    const tree: f32 = if (stand.trees.len > 0) @floatFromInt(stand.trees[0].foot) else none;
    const row: f32 = @floatFromInt((stand.at[1] + 1) * layout.tile_px);
    const plant: f32 = if (stand.at[1] < stand.end[1]) row else none;
    const key = @min(thing, @min(tree, plant));
    if (stand.shades.len > 0 and stand.shades_key <= key) {
        defer stand.shades = stand.shades[1..];
        return .{ .key = stand.shades_key, .sprite = stand.shades[0] };
    }
    if (key == none) return null;
    if (key == thing) {
        defer stand.sprites = stand.sprites[1..];
        defer stand.keys = stand.keys[1..];
        return .{ .key = key, .sprite = stand.sprites[0] };
    }
    if (key == tree) {
        defer stand.trees = stand.trees[1..];
        return .{ .key = key, .sprite = giant_shade.standing(stand.trees[0], stand.bottom) };
    }
    const kind = game_overworld.grids.tall[stand.at[1] * world_grid.w + stand.at[0]];
    const drawn = world_flora.stand(kind, @intCast(stand.at[0]), @intCast(stand.at[1]));
    stand.at[0] += 1;
    const leaning = world_flora.shown(drawn, stand.wade) orelse return stand.next();
    return .{ .key = key, .sprite = leaning };
}

const none = std.math.floatMax(f32);

// things that reach neither the view nor its shades, tiles without a tall plant
fn skip(stand: *Stand) void {
    while (stand.sprites.len > 0 and
        !cull.casts_in(stand.sprites[0], stand.cam, stand.view))
    {
        stand.sprites = stand.sprites[1..];
        stand.keys = stand.keys[1..];
    }
    while (stand.at[1] < stand.end[1]) : (stand.at = .{ stand.first[0], stand.at[1] + 1 }) {
        const row = game_overworld.grids.tall[stand.at[1] * world_grid.w ..][0..stand.end[0]];
        while (stand.at[0] < stand.end[0]) : (stand.at[0] += 1) {
            if (row[stand.at[0]] != .none) return;
        }
    }
}

fn key_above(px: f32, key: i32) bool {
    return @as(f32, @floatFromInt(key)) < px;
}

fn tile_in(px: i32, axis: enum { x, y }) usize {
    const most: i32 = if (axis == .x) world_grid.w - 1 else world_grid.h - 1;
    return @intCast(std.math.clamp(@divFloor(px, layout.tile_px), 0, most));
}
