//! the baked map and what is placed on it

const engine_draw = @import("engine:draw.zig");

const engine_shader_layout = @import("engine:shader/layout.zig");
const item = @import("../item.zig");
const entity_mob = @import("../entity/mob.zig");
const world_grid = @import("../world/grid.zig");
const world_ground = @import("../world/ground.zig");
const world_air = @import("../world/air.zig");
const art_ground = @import("../art/ground.zig");
const art_prop = @import("../art/prop.zig");
const entity_interactable = @import("../entity/interactable.zig");
const entity_object = @import("../entity/object.zig");
const art_base_stamp = @import("../art/base/stamp.zig");

pub const Placed = struct { stamp: art_base_stamp.Stamp, x: i32, y: i32 };

pub const PlacedHouse = struct { at: [2]f32, windows: []const art_prop.Window, stamp: u8 };

pub const max_houses = 8;

pub const lamp_height = 41;

pub const Overworld = struct {
    cells: [world_grid.w * world_grid.h][2]u32,
    solid: world_grid.Tiles.Solid,
    cover: world_grid.Tiles.Solid,
    props: []const engine_shader_layout.Sprite,
    stamps: []const Placed,
    houses: []const PlacedHouse,
    // subpixels (engine/fixed.zig): where the player starts
    spawn: [2]i32,
    princess: [2]f32,
    // whole px, as obj_pos and dummy
    interactable_pos: []const [2]i32,
    interactable_kind: []const entity_interactable.Interactable,
    interactable_arg: []const u8,
    obj_pos: []const [2]i32,
    obj_kind: []const entity_object.Object,
    ledge: [world_grid.w * world_grid.h]bool,
    shallow: [world_grid.w * world_grid.h]bool,
    surface: [world_grid.w * world_grid.h]world_ground.Surface,
    near: [world_grid.w * world_grid.h]world_ground.Near,
    lamps: []const [2]f32,
    buzz: []const [2]f32,
    fireflies: []const [2]f32,
    trees: []const [2]f32,
    tall: [world_grid.w * world_grid.h]art_ground.flora.Plant,
    // whole px
    hazards: []const [4]i32,
    dummy: [2]i32,
    // whole px
    mob_homes: []const [2]i32,
    mob_kinds: []const entity_mob.Kind,
    water: []const [2]f32,
    puddle_pos: []const [2]f32,
    puddle_fill: []const f32,
    pickup_pos: []const [2]f32,
    pickup_item: []const item.Id,
    heart_piece_pos: []const [2]f32,
    map_hash: u64,

    pub fn map_image(self: *const Overworld) engine_draw.Image {
        const texels = map_texels(&self.cells);
        return .{ .w = world_grid.w, .h = world_grid.h, .texels = texels, .hash = self.map_hash };
    }

    pub fn map_texels(cells: *const [world_grid.w * world_grid.h][2]u32) []const u32 {
        const flat: [*]const u32 = @ptrCast(cells);
        return flat[0 .. world_grid.w * world_grid.h * 2];
    }

    pub fn coarse(self: *const Overworld, stamp: usize) bool {
        for (self.houses) |house| if (house.stamp == stamp) return true;
        return false;
    }

    pub fn is_solid(self: *const Overworld, tx: i32, ty: i32) bool {
        return world_grid.Tiles.is_solid_in(&self.solid, tx, ty);
    }

    pub fn air_land(self: *const Overworld) world_air.Land {
        return .{
            .trees = self.trees,
            .solid = &self.solid,
            .near = &self.near,
            .meadows = self.fireflies,
        };
    }
};
