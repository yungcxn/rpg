//! what is in the air of the wide land's places as it is drawn, a file a place

const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../Game.zig");
const place_air_middle = @import("place_air/middle.zig");

const places = .{
    @import("place_air/sakura.zig"),
    place_air_middle,
    @import("place_air/drowned.zig"),
    @import("place_air/pond.zig"),
    @import("place_air/heath.zig"),
    @import("place_air/coast.zig"),
    @import("place_air/harbour.zig"),
    @import("place_air/falls.zig"),
    @import("place_air/mast.zig"),
    @import("place_air/humming_line.zig"),
    @import("place_air/cablecar.zig"),
};

/// two places may lie in one view
pub const max_sprites = blk: {
    var most: usize = 0;
    for (places) |place| most += place.max_sprites;
    break :blk most;
};
pub const max_ground = blk: {
    var most: usize = 0;
    for (places) |place| {
        if (@hasDecl(place, "max_ground")) most += place.max_ground;
    }
    break :blk most;
};

/// each place asks itself whether the view sees it
pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    inline for (places) |place| place.add(sorted, game, cam, view);
}

/// the shafts of the middle wood, as lights of no radius (`layout.shaft_lean`)
pub fn shafts(out: []layout.Light, game: *const Game, cam: [2]f32, view: [2]f32) usize {
    return place_air_middle.shafts(out, game, cam, view);
}

test {
    inline for (places) |place| _ = place;
}
