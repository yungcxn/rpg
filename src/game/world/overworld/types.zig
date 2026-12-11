//! the world's data types: the baked map and what is placed on it

const std = @import("std");
const engine = @import("engine");
const item_kind = @import("../../items.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const grid = @import("grid.zig");
const Interactable = @import("../../entities/interactables.zig").Interactable;
const Object = @import("../../entities/objects.zig").Object;
const art_ground = @import("../../art/ground.zig");
const art_props = @import("../../art/props.zig");

const w = grid.w;
const h = grid.h;
const Solid = grid.Solid;
const first_solid_in = grid.first_solid_in;
const is_solid_in = grid.is_solid_in;

pub const Placed = struct { stamp: art_ground.Stamp, x: i32, y: i32 };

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
    cells: [w * h][2]u32,
    solid: Solid,
    cover: Solid,
    props: []const engine.frame.Sprite,
    stamps: []const Placed,
    houses: []const PlacedHouse,
    spawn: [2]f32,
    princess: [2]f32,
    interactable_pos: []const [2]f32,
    interactable_kind: []const Interactable,
    interactable_arg: []const u8,
    obj_pos: []const [2]f32,
    obj_kind: []const Object,
    ledge: [w * h]bool,
    shallow: [w * h]bool,
    surface: [w * h]Surface,
    near: [w * h]Near,
    lamps: []const [2]f32,
    buzz: []const [2]f32,
    fireflies: []const [2]f32,
    trees: []const [2]f32,
    tall: [w * h]art_ground.flora.Plant,
    hazards: []const [4]f32,
    dummy: [2]f32,
    mob_homes: []const [2]f32,
    mob_kinds: []const mob_types.Kind,
    water: []const [2]f32,
    puddle_pos: []const [2]f32,
    puddle_fill: []const f32,
    pickup_pos: []const [2]f32,
    pickup_item: []const item_kind.Item,
    heart_piece_pos: []const [2]f32,

    pub fn map_image(self: *const Overworld) engine.frame.Image {
        const flat: [*]const u32 = @ptrCast(&self.cells);
        return .{ .w = w, .h = h, .texels = flat[0 .. w * h * 2] };
    }

    pub fn coarse(self: *const Overworld, stamp: usize) bool {
        for (self.houses) |house| if (house.stamp == stamp) return true;
        return false;
    }

    pub fn first_solid(self: *const Overworld, box: [4]f32) ?[2]i32 {
        return first_solid_in(&self.solid, box);
    }

    pub fn is_solid(self: *const Overworld, tx: i32, ty: i32) bool {
        return is_solid_in(&self.solid, tx, ty);
    }
};
