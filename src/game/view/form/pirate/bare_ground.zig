//! what is torn out of the ground, in the colors of the ground it lies on: all is drawn as on grass

const palette = @import("palette");
const game_overworld = @import("../../../overworld.zig");
const Layer = @import("../../fight/Layer.zig");

// a fire's light in the color of the sand itself is not seen on it
const shone_bare = blk: {
    var map = palette.bare_ground;
    map[@backingInt(palette.Color.sand)] = .orange;
    break :blk map;
};

/// `pen` for the ground at a place on the field, world px
pub fn on(pen: anytype, at: [2]f64) @TypeOf(pen) {
    return mapped(pen, at, &palette.bare_ground);
}

/// `pen` for the light of a fire on that ground
pub fn shone(pen: anytype, at: [2]f64) @TypeOf(pen) {
    return mapped(pen, at, &shone_bare);
}

fn mapped(pen: anytype, at: [2]f64, sandy: *const [16]palette.Color) @TypeOf(pen) {
    var out = pen;
    out.remap = if (is_bare(at)) sandy else null;
    return out;
}

/// no grass grows at that place on the field, world px
pub fn is_bare(at: [2]f64) bool {
    const tile = game_overworld.tile_index(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) });
    return switch (game_overworld.grids.surface[tile]) {
        .grass => false,
        .path, .sand, .wood => true,
    };
}

/// grass stands there, world px: no water over it
pub fn grows(at: [2]f64) bool {
    return !is_wet(at) and !is_bare(at);
}

pub fn is_wet(at: [2]f64) bool {
    const grids = game_overworld.grids;
    const tile = game_overworld.tile_index(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) });
    return grids.shallow.isSet(tile) or grids.water.isSet(tile);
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
