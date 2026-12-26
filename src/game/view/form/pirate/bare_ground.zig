//! what is torn out of the ground, in the colors of the ground it lies on: all is drawn as on grass

const palette = @import("palette");
const game_overworld = @import("../../../overworld.zig");
const Layer = @import("../../fight/Layer.zig");

const bare = blk: {
    var map: [16]palette.Color = undefined;
    for (&map, 0..) |*shown, i| shown.* = @fromBackingInt(@as(u4, i));
    map[@backingInt(palette.Color.lime)] = .sand;
    map[@backingInt(palette.Color.green)] = .orange;
    break :blk map;
};

// a fire's light in the color of the sand itself is not seen on it
const shone_bare = blk: {
    var map = bare;
    map[@backingInt(palette.Color.sand)] = .orange;
    break :blk map;
};

/// `pen` for the ground at a place on the field, world px
pub fn on(pen: anytype, at: [2]f64) @TypeOf(pen) {
    return mapped(pen, at, &bare);
}

/// `pen` for the light of a fire on that ground
pub fn shone(pen: anytype, at: [2]f64) @TypeOf(pen) {
    return mapped(pen, at, &shone_bare);
}

fn mapped(pen: anytype, at: [2]f64, sandy: *const [16]palette.Color) @TypeOf(pen) {
    const tile = game_overworld.tile_index(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) });
    var out = pen;
    out.remap = switch (game_overworld.grids.surface[tile]) {
        .grass => null,
        .path, .sand, .wood => sandy,
    };
    return out;
}

test "earth: torn grass is green on grass alone, all other colors stay" {
    const t = @import("std").testing;
    const world_ground = @import("../../../world/ground.zig");
    const surfaces = &game_overworld.grids.surface;
    var layer: Layer = undefined;
    for ([_]world_ground.Surface{ .grass, .sand }, [_]palette.Color{ .green, .orange }) |
        surface,
        shown,
    | {
        const tile = for (surfaces, 0..) |one, i| {
            if (one == surface) break i;
        } else return error.NoSuchGround;
        const corner = game_overworld.tile_corner(tile);
        const pen = on(layer.pen(), .{ corner[0] + 3, corner[1] + 3 });
        const lit = shone(layer.pen(), .{ corner[0] + 3, corner[1] + 3 });
        try t.expectEqual(surface == .sand, lit.remap != null);
        if (lit.remap) |map| try t.expectEqual(.orange, map[@backingInt(palette.Color.sand)]);
        const map = pen.remap orelse {
            try t.expectEqual(world_ground.Surface.grass, surface);
            continue;
        };
        try t.expectEqual(shown, map[@backingInt(palette.Color.green)]);
        try t.expectEqual(palette.Color.wine, map[@backingInt(palette.Color.wine)]);
    }
}
