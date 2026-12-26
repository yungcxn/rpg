//! the baked map: its tile grids and the lists of what is placed on it

const std = @import("std");
const blob = @import("blob");
const layout = @import("engine:shader/layout.zig");
const game_item = @import("../item.zig");
const entity_mob = @import("../entity/mob.zig");
const world_grid = @import("../world/grid.zig");
const world_ground = @import("../world/ground.zig");
const art_ground = @import("../art/ground.zig");
const interactable = @import("../entity/interactable.zig");
const entity_object = @import("../entity/object.zig");
const things = @import("things.zig");
const Drops = @import("Fall/Drops.zig");
const woods = @import("woods.zig");
const shore = @import("shore.zig");
const Stamp = @import("../art/base/Stamp.zig");

pub const Placed = struct { stamp: Stamp, x: i32, y: i32 };

pub const lamp_height = 41;

const tiles = world_grid.w * world_grid.h;

/// a value a tile, linked as an object of its own: embedded, the full map's 14 MB would cost every
/// compile 1.4 s
pub const Grids = extern struct {
    cells: [tiles][2]u32,
    /// each tile's corners under the tide (layout.Floor), and the tile's own height
    floor: [tiles]u32,
    high: [tiles]u8,
    solid: world_grid.Tiles.Solid,
    cover: world_grid.Tiles.Solid,
    ledge: world_grid.Tiles.Solid,
    shallow: world_grid.Tiles.Solid,
    water: world_grid.Tiles.Solid,
    surface: [tiles]world_ground.Surface,
    near: [tiles]world_ground.Near,
    tall: [tiles]art_ground.flora.Plant,
    woods: woods.Grid,
    /// where a whole tree stands: its crown rustles, sheds leaves and drips
    crowns: world_grid.Tiles.Solid,
    tidal: shore.Tidal,

    /// the layout in the name: an object of another layout fails the link
    pub const symbol = std.fmt.comptimePrint("overworld_grids_{x}", .{blob.stamp(Grids)});

    /// two a tile, the ground and what lies over it
    pub fn texels(self: *const Grids) *const [tiles * 2]u32 {
        return @ptrCast(&self.cells);
    }

    pub fn is_solid(self: *const Grids, tx: i32, ty: i32) bool {
        return world_grid.Tiles.is_solid_in(&self.solid, tx, ty);
    }
};

pub const Built = struct { lists: Overworld, grids: *const Grids };

/// what is placed, as lists read at comptime
pub const Overworld = struct {
    // by bottom; the standing ones apart: a frame draws each kind in its own pass
    flats: []const layout.Sprite,
    // the bridges' and falls', in the order they lie on each other
    decks: []const layout.Sprite,
    standing: []const layout.Sprite,
    // the row each of `standing` stands on, px, which it is sorted by
    standing_keys: []const i32,
    rising: []const things.Rising,
    sprays: []const Drops,
    moving: things.Moving,
    // the cliffs' sides that throw the sun's shade, by the side they look to
    rims_west: []const layout.Sprite,
    rims_east: []const layout.Sprite,
    stamps: []const Placed,
    // whole px, the tile corners below as well: where the player starts
    spawn: [2]i32,
    princess: [2]i32,
    interactable_pos: []const [2]i32,
    interactable_kind: []const interactable.Kind,
    interactable_arg: []const u8,
    obj_pos: []const [2]i32,
    obj_kind: []const entity_object.Id,
    // how each stands that is a statue
    obj_look: []const entity_object.Statue,
    lamps: []const [2]f32,
    buzz: []const [2]f32,
    // whole px
    hazards: []const [4]i32,
    dummy: [2]i32,
    // whole px
    mob_homes: []const [2]i32,
    mob_kinds: []const entity_mob.Kind,
    puddle_pos: []const [2]f32,
    puddle_fill: []const f32,
    pickup_pos: []const [2]i32,
    pickup_item: []const game_item.Id,
    heart_piece_pos: []const [2]i32,
    map_hash: u64,
    floor_hash: u64,
};
