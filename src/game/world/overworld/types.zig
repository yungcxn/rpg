//! the world's data types: the baked map and what is placed on it

const std = @import("std");
const engine = @import("engine");
const items = @import("../../items.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const grid = @import("grid.zig");
const art_ground = @import("../../art/ground.zig");
const art_props = @import("../../art/props.zig");
const interactables = @import("../../entities/interactables.zig");
const objects = @import("../../entities/objects.zig");
const stamps = @import("../../art/base/stamps.zig");

pub const Placed = struct { stamp: stamps.Stamp, x: i32, y: i32 };

pub const PlacedHouse = struct { at: [2]f32, windows: []const art_props.Window, stamp: u8 };

pub const max_houses = 8;

pub const max_pickups = 32;
pub const max_heart_pieces = 8;

pub const lamp_height = 41;

pub const Surface = enum(u8) { grass, path, sand, wood };

pub const Place = enum(u8) { forest, water, cliff, relic };

pub const places = std.enums.values(Place).len;

pub const Near = [places]u8;

pub const far = 255;

pub const Overworld = struct {
    cells: [grid.w * grid.h][2]u32,
    solid: grid.Tiles.Solid,
    cover: grid.Tiles.Solid,
    props: []const engine.layout.Sprite,
    stamps: []const Placed,
    houses: []const PlacedHouse,
    spawn: [2]f32,
    princess: [2]f32,
    interactable_pos: []const [2]f32,
    interactable_kind: []const interactables.Interactable,
    interactable_arg: []const u8,
    obj_pos: []const [2]f32,
    obj_kind: []const objects.Object,
    ledge: [grid.w * grid.h]bool,
    shallow: [grid.w * grid.h]bool,
    surface: [grid.w * grid.h]Surface,
    near: [grid.w * grid.h]Near,
    lamps: []const [2]f32,
    buzz: []const [2]f32,
    fireflies: []const [2]f32,
    trees: []const [2]f32,
    tall: [grid.w * grid.h]art_ground.flora.Plant,
    hazards: []const [4]f32,
    dummy: [2]f32,
    mob_homes: []const [2]f32,
    mob_kinds: []const mob_types.Kind,
    water: []const [2]f32,
    puddle_pos: []const [2]f32,
    puddle_fill: []const f32,
    pickup_pos: []const [2]f32,
    pickup_item: []const items.Id,
    heart_piece_pos: []const [2]f32,

    pub fn map_image(self: *const Overworld) engine.frame.Image {
        const flat: [*]const u32 = @ptrCast(&self.cells);
        return .{ .w = grid.w, .h = grid.h, .texels = flat[0 .. grid.w * grid.h * 2] };
    }

    pub fn coarse(self: *const Overworld, stamp: usize) bool {
        for (self.houses) |house| if (house.stamp == stamp) return true;
        return false;
    }

    pub fn first_solid(self: *const Overworld, box: [4]f32) ?[2]i32 {
        return grid.Tiles.first_solid_in(&self.solid, box);
    }

    pub fn is_solid(self: *const Overworld, tx: i32, ty: i32) bool {
        return grid.Tiles.is_solid_in(&self.solid, tx, ty);
    }
};
