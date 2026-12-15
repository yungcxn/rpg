//! the world's data types: the baked map and what is placed on it

const engine_frame = @import("engine:frame.zig");

const engine_shaders_layout = @import("engine:shaders/layout.zig");
const items = @import("../items.zig");
const entities_mobs_types = @import("../entities/mobs/types.zig");
const world_grid = @import("../world/grid.zig");
const world_ground = @import("../world/ground.zig");
const world_air = @import("../world/air.zig");
const art_ground = @import("../art/ground.zig");
const art_props = @import("../art/props.zig");
const entities_interactables = @import("../entities/interactables.zig");
const entities_objects = @import("../entities/objects.zig");
const art_base_stamps = @import("../art/base/stamps.zig");

pub const Placed = struct { stamp: art_base_stamps.Stamp, x: i32, y: i32 };

pub const PlacedHouse = struct { at: [2]f32, windows: []const art_props.Window, stamp: u8 };

pub const max_houses = 8;

pub const lamp_height = 41;

pub const Overworld = struct {
    cells: [world_grid.w * world_grid.h][2]u32,
    solid: world_grid.Tiles.Solid,
    cover: world_grid.Tiles.Solid,
    props: []const engine_shaders_layout.Sprite,
    stamps: []const Placed,
    houses: []const PlacedHouse,
    spawn: [2]f32,
    princess: [2]f32,
    interactable_pos: []const [2]f32,
    interactable_kind: []const entities_interactables.Interactable,
    interactable_arg: []const u8,
    obj_pos: []const [2]f32,
    obj_kind: []const entities_objects.Object,
    ledge: [world_grid.w * world_grid.h]bool,
    shallow: [world_grid.w * world_grid.h]bool,
    surface: [world_grid.w * world_grid.h]world_ground.Surface,
    near: [world_grid.w * world_grid.h]world_ground.Near,
    lamps: []const [2]f32,
    buzz: []const [2]f32,
    fireflies: []const [2]f32,
    trees: []const [2]f32,
    tall: [world_grid.w * world_grid.h]art_ground.flora.Plant,
    hazards: []const [4]f32,
    dummy: [2]f32,
    mob_homes: []const [2]f32,
    mob_kinds: []const entities_mobs_types.Kind,
    water: []const [2]f32,
    puddle_pos: []const [2]f32,
    puddle_fill: []const f32,
    pickup_pos: []const [2]f32,
    pickup_item: []const items.Id,
    heart_piece_pos: []const [2]f32,

    pub fn map_image(self: *const Overworld) engine_frame.Image {
        const flat: [*]const u32 = @ptrCast(&self.cells);
        const texels = flat[0 .. world_grid.w * world_grid.h * 2];
        return .{ .w = world_grid.w, .h = world_grid.h, .texels = texels };
    }

    pub fn coarse(self: *const Overworld, stamp: usize) bool {
        for (self.houses) |house| if (house.stamp == stamp) return true;
        return false;
    }

    pub fn first_solid(self: *const Overworld, box: [4]f32) ?[2]i32 {
        return world_grid.Tiles.first_solid_in(&self.solid, box);
    }

    pub fn is_solid(self: *const Overworld, tx: i32, ty: i32) bool {
        return world_grid.Tiles.is_solid_in(&self.solid, tx, ty);
    }

    pub fn air_land(self: *const Overworld) world_air.Land {
        return .{
            .trees = self.trees,
            .solid = &self.solid,
            .near = &self.near,
            .fireflies = self.fireflies,
        };
    }
};
