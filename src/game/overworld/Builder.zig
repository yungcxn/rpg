//! the overworld under construction: a stamp board of tiles, props and interactables

const std = @import("std");
const game_item = @import("../item.zig");
const entity_mob = @import("../entity/mob.zig");
const mob_kind = @import("../entity/mob/kind.zig");
const world_grid = @import("../world/grid.zig");
const baked = @import("baked.zig");
const interactable = @import("../entity/interactable.zig");
const entity_object = @import("../entity/object.zig");
const Progress = @import("../entity/Progress.zig");
const art_ground = @import("../art/ground.zig");
const prop = @import("../art/prop.zig");
const base_sheet = @import("../art/base/sheet.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const tile_grid = @import("engine:tile/grid.zig");
const Stamp = @import("../art/base/Stamp.zig");

const Builder = @This();

const max_interactables = interactable.max;
const max_objects = entity_object.max;

pub const max_props = 2048;
const max_placed = 32;
const max_mobs = entity_mob.max;
const max_lamps = 16;
const max_buzz = 8;
const hazard_pad = 2;
const max_hazards = 64;

pub const Kind = enum(u8) { grass, path, sand };

kind: [world_grid.h][world_grid.w]Kind = @splat(@splat(.grass)),
over: [world_grid.h][world_grid.w]u32 = @splat(@splat(cell.empty)),
solid: [world_grid.h][world_grid.w]bool = @splat(@splat(false)),
low: [world_grid.h][world_grid.w]bool = @splat(@splat(false)),
props: [max_props]layout.Sprite = undefined,
n_props: usize = 0,
placed: [max_placed]baked.Placed = undefined,
n_placed: usize = 0,
houses: [baked.max_houses]baked.PlacedHouse = undefined,
n_houses: usize = 0,
dummy_at: [2]i32 = .{ 0, 0 },
// whole px
mob_at: [max_mobs][2]i32 = undefined,
mob_kinds: [max_mobs]entity_mob.Kind = undefined,
n_mobs: usize = 0,
obj_pos: [max_objects][2]i32 = undefined,
obj_kind: [max_objects]entity_object.Object = undefined,
n_objs: usize = 0,
ledge: [world_grid.h][world_grid.w]bool = @splat(@splat(false)),
shallow: [world_grid.h][world_grid.w]bool = @splat(@splat(false)),
wood: [world_grid.h][world_grid.w]bool = @splat(@splat(false)),
interactable_pos: [max_interactables][2]i32 = undefined,
interactable_kind: [max_interactables]interactable.Kind = undefined,
interactable_arg: [max_interactables]u8 = undefined,
n_interactables: usize = 0,
lamp: [max_lamps][2]f32 = undefined,
n_lamps: usize = 0,
buzz: [max_buzz][2]f32 = undefined,
n_buzz: usize = 0,
hazard: [max_hazards][4]i32 = undefined,
n_hazards: usize = 0,
pickup_tile: [Progress.max_pickups][2]i32 = undefined,
pickup_item: [Progress.max_pickups]game_item.Id = undefined,
n_pickups: usize = 0,
heart_piece_tile: [Progress.max_heart_pieces][2]i32 = undefined,
n_heart_pieces: usize = 0,
cliff: [world_grid.h][world_grid.w]bool = @splat(@splat(false)),
relic: [world_grid.h][world_grid.w]bool = @splat(@splat(false)),
tall: [world_grid.h][world_grid.w]art_ground.flora.Plant = @splat(@splat(.none)),

/// a broken map: the world tool's run fails with the message, so the build does
pub fn fail(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print("map: " ++ fmt ++ "\n", args);
    std.process.exit(1);
}

fn mark_relic(self: *Builder, x: i32, y: i32) void {
    self.relic[@intCast(y)][@intCast(x)] = true;
}

pub fn in_map(x: i32, y: i32) bool {
    return x >= 0 and y >= 0 and x < world_grid.w and y < world_grid.h;
}

// grass with nothing on it, under it or over it
pub fn bare_grass(self: *const Builder, x: usize, y: usize) bool {
    const open = self.kind[y][x] == .grass and !self.solid[y][x];
    return open and self.over[y][x] == cell.empty;
}

pub fn require_free(self: *Builder, x: i32, y: i32) void {
    if (!in_map(x, y)) return;
    if (!self.bare_grass(@intCast(x), @intCast(y))) fail("tile {d},{d} is taken", .{ x, y });
}

pub fn require_free_box(self: *Builder, x: i32, y: i32, wide: usize, high: usize) void {
    for (0..wide) |i| for (0..high) |j| {
        self.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
    };
}

pub fn set_solid(self: *Builder, x: i32, y: i32) void {
    if (!in_map(x, y)) return;
    self.solid[@intCast(y)][@intCast(x)] = true;
}

pub fn flatten_last(self: *Builder) void {
    const placed = &self.props[self.n_props - 1];
    placed.* = cell.flat(placed.*);
}

pub fn set_low(self: *Builder, x: i32, y: i32) void {
    self.set_solid(x, y);
    self.low[@intCast(y)][@intCast(x)] = true;
}

pub fn area(self: *Builder, x0: i32, y0: i32, x1: i32, y1: i32, kind: Kind) void {
    var y = y0;
    while (y <= y1) : (y += 1) {
        var x = x0;
        while (x <= x1) : (x += 1) {
            self.require_free(x, y);
            self.kind[@intCast(y)][@intCast(x)] = kind;
        }
    }
}

pub fn stamp(self: *Builder, comptime pattern: Stamp, x: i32, y: i32) void {
    for (0..pattern.h) |j| for (0..pattern.w) |i| {
        const tx = pattern.tx + i;
        const ty = pattern.ty + j;
        if (base_sheet.tile_empty(tx, ty)) continue;
        const map_x = x + @as(i32, @intCast(i));
        const map_y = y + @as(i32, @intCast(j));
        self.require_free(map_x, map_y);
        const water = art_ground.pond_water;
        const pond_column = pattern.tx == Stamp.pond.tx and tx == water.tx;
        const pond_water = pond_column and ty >= water.ty_first and ty <= water.ty_last;
        const drawn = cell.at(@intCast(tx), @intCast(ty));
        const sheet_cell = if (pond_water) art_ground.water else drawn;
        self.over[@intCast(map_y)][@intCast(map_x)] = sheet_cell;
        self.set_solid(map_x, map_y);
        self.cliff[@intCast(map_y)][@intCast(map_x)] = pattern.tx != Stamp.pond.tx;
    };
    if (self.n_placed == max_placed) fail("too many stamps", .{});
    self.placed[self.n_placed] = .{ .stamp = pattern, .x = x, .y = y };
    self.n_placed += 1;
}

pub fn prop_at(
    self: *Builder,
    x: i32,
    y: i32,
    sheet_cell: u32,
    tiles_wide: u8,
    tiles_high: u8,
) void {
    if (self.n_props == max_props) fail("too many props", .{});
    self.props[self.n_props] = cell.sprite(
        tile_grid.tile_pos(x),
        tile_grid.tile_pos(y),
        sheet_cell,
        tiles_wide,
        tiles_high,
    );
    self.n_props += 1;
}

pub fn tree(self: *Builder, x: i32, y: i32) void {
    self.require_free_box(x, y, 2, 4);
    self.prop_at(x, y, art_ground.props.tree, 2, 4);
    self.set_solid(x, y + 3);
    self.set_solid(x + 1, y + 3);
}

pub fn flower(self: *Builder, x: i32, y: i32, sheet_cell: u32) void {
    self.require_free(x, y);
    self.require_free(x, y + 1);
    self.prop_at(x, y, sheet_cell, 1, 2);
}

pub fn pickup(self: *Builder, x: i32, y: i32, id: game_item.Id) void {
    if (self.n_pickups == Progress.max_pickups) fail("too many pickups", .{});
    self.require_free(x, y);
    self.pickup_tile[self.n_pickups] = .{ x, y };
    self.pickup_item[self.n_pickups] = id;
    self.n_pickups += 1;
}

pub fn heart_piece(self: *Builder, x: i32, y: i32) void {
    const full = self.n_heart_pieces == Progress.max_heart_pieces;
    if (full) fail("too many heart pieces", .{});
    self.require_free(x, y);
    self.heart_piece_tile[self.n_heart_pieces] = .{ x, y };
    self.n_heart_pieces += 1;
}

fn interactable_at(self: *Builder, x: i32, y: i32, placed: interactable.Placed) void {
    if (self.n_interactables == max_interactables) fail("too many entities_interactables", .{});
    self.interactable_pos[self.n_interactables] = tile_grid.corner_of(.{ x, y });
    self.interactable_kind[self.n_interactables] = placed;
    self.interactable_arg[self.n_interactables] = placed.arg();
    self.n_interactables += 1;
}

pub fn low_interactable(
    self: *Builder,
    x: i32,
    y: i32,
    placed: interactable.Placed,
) void {
    self.require_free(x, y);
    self.set_low(x, y);
    self.interactable_at(x, y, placed);
}

pub fn vending(self: *Builder, x: i32, foot: i32) void {
    self.require_free(x, foot);
    self.set_solid(x, foot);
    self.mark_relic(x, foot);
    self.interactable_at(x, foot - 1, .vending);
}

pub fn lamp_at(self: *Builder, x: i32, foot: i32) void {
    if (self.n_lamps == max_lamps) fail("too many lamps", .{});
    self.require_free(x, foot);
    self.set_low(x, foot);
    self.prop_at(x, foot - 2, prop.things.lamp, 1, 3);
    self.mark_relic(x, foot);
    self.lamp[self.n_lamps] = .{
        tile_grid.tile_pos(x) + 8,
        tile_grid.tile_pos(foot) + layout.tile_px - 1,
    };
    self.n_lamps += 1;
}

pub fn pole_with_cable(self: *Builder, x: i32, foot: i32) void {
    if (self.n_buzz == max_buzz) fail("too many cables", .{});
    self.require_free(x, foot);
    self.set_low(x, foot);
    self.prop_at(x, foot - 3, prop.things.pole, 1, 4);
    self.mark_relic(x, foot);
    self.require_free(x + 1, foot);
    self.prop_at(x + 1, foot, prop.things.cable, 1, 1);
    self.flatten_last();
    self.hazard_tile(x + 1, foot);
    self.buzz[self.n_buzz] =
        .{ tile_grid.tile_pos(x + 1) + 8, tile_grid.tile_pos(foot) + 8 };
    self.n_buzz += 1;
}

pub fn car(self: *Builder, x: i32, y: i32) void {
    self.require_free_box(x, y, 3, 2);
    self.prop_at(x, y, prop.things.car, 3, 2);
    self.mark_relic(x + 1, y + 1);
    for (0..3) |i| self.set_solid(x + @as(i32, @intCast(i)), y + 1);
}

pub fn thorns(self: *Builder, x: i32, y: i32) void {
    self.require_free(x, y);
    self.set_low(x, y);
    self.prop_at(x, y, prop.things.thorns, 1, 1);
    self.hazard_tile(x, y);
}

pub fn mushrooms(self: *Builder, x: i32, y: i32) void {
    self.require_free(x, y);
    self.prop_at(x, y, prop.things.mushrooms, 1, 1);
    self.flatten_last();
}

fn hazard_tile(self: *Builder, x: i32, y: i32) void {
    if (self.n_hazards == max_hazards) fail("too many hazards", .{});
    const pad = hazard_pad;
    self.hazard[self.n_hazards] = .{
        x * layout.tile_px - pad,
        y * layout.tile_px - pad,
        layout.tile_px + 2 * pad,
        layout.tile_px + 2 * pad,
    };
    self.n_hazards += 1;
}

pub fn mob(self: *Builder, kind: entity_mob.Kind, x: i32, y: i32) void {
    if (self.n_mobs == max_mobs) fail("too many mobs", .{});
    const size = mob_kind.table.getPtrConst(kind).size;
    const tiles: usize = @intCast(@divExact(size, layout.tile_px));
    self.require_free_box(x, y, tiles, tiles);
    const tile = layout.tile_px;
    self.mob_at[self.n_mobs] = .{ x * tile, y * tile };
    self.mob_kinds[self.n_mobs] = kind;
    self.n_mobs += 1;
}

pub fn dummy(self: *Builder, x: i32, y: i32) void {
    self.require_free(x, y);
    self.require_free(x, y + 1);
    // room on every side for the shears' run through it to end free
    for ([_][2]i32{ .{ x - 1, y + 1 }, .{ x + 1, y + 1 }, .{ x, y + 2 }, .{ x, y - 1 } }) |spot| {
        const taken = self.solid[@intCast(spot[1])][@intCast(spot[0])];
        if (taken) fail("no room by the dummy at {d},{d}", .{ spot[0], spot[1] });
    }
    self.set_low(x, y + 1);
    self.dummy_at = .{ x, y };
}

pub fn object(self: *Builder, x: i32, y: i32, kind: entity_object.Object) void {
    if (self.n_objs == max_objects) fail("too many entities_objects", .{});
    self.require_free(x, y);
    self.obj_pos[self.n_objs] = tile_grid.corner_of(.{ x, y });
    self.obj_kind[self.n_objs] = kind;
    self.n_objs += 1;
}

pub fn ledge_row(self: *Builder, x0: i32, x1: i32, y: i32) void {
    var x = x0;
    while (x <= x1) : (x += 1) {
        self.require_free(x, y);
        const piece: usize = piece: {
            if (x == x0) break :piece 0;
            if (x == x1) break :piece 2;
            break :piece 1;
        };
        self.over[@intCast(y)][@intCast(x)] = prop.objects.ledge[piece];
        self.set_low(x, y);
        self.ledge[@intCast(y)][@intCast(x)] = true;
    }
}

pub fn puddle(self: *Builder, x: i32, y: i32) void {
    const pattern = Stamp.puddle;
    for (0..pattern.h) |j| for (0..pattern.w) |i| {
        const map_x = x + @as(i32, @intCast(i));
        const map_y = y + @as(i32, @intCast(j));
        self.require_free(map_x, map_y);
        const sheet_cell = cell.at(@intCast(pattern.tx + i), @intCast(pattern.ty + j));
        self.over[@intCast(map_y)][@intCast(map_x)] = cell.shimmering(sheet_cell);
        self.shallow[@intCast(map_y)][@intCast(map_x)] = true;
    };
}

pub fn bridge(self: *Builder, x0: i32, y: i32) void {
    for (0..3) |i| {
        const x = x0 + @as(i32, @intCast(i));
        self.over[@intCast(y)][@intCast(x)] = prop.objects.bridge[i];
        self.solid[@intCast(y)][@intCast(x)] = false;
        self.wood[@intCast(y)][@intCast(x)] = true;
    }
}

pub fn used_2x2(
    self: *Builder,
    x: i32,
    y: i32,
    sheet_cell: u32,
    placed: interactable.Placed,
) void {
    self.require_free_box(x, y, 2, 2);
    self.prop_at(x, y, sheet_cell, 2, 2);
    self.set_solid(x, y + 1);
    self.set_solid(x + 1, y + 1);
    if (placed == .dish) self.mark_relic(x, y + 1);
    self.interactable_at(x, y, placed);
}

pub fn house(
    self: *Builder,
    comptime design: prop.House,
    x: i32,
    y: i32,
    text: interactable.Text,
) void {
    const x0 = x - design.door;
    const y0 = y - (design.stamp.h - 1);
    self.stamp(design.stamp, x0, y0);
    if (self.n_houses == baked.max_houses) fail("too many houses", .{});
    self.houses[self.n_houses] = .{
        .at = .{ tile_grid.tile_pos(x0), tile_grid.tile_pos(y0) },
        .windows = design.windows,
        .stamp = @intCast(self.n_placed - 1),
    };
    self.n_houses += 1;
    for (0..design.stamp.h) |j| for (0..design.stamp.w) |i| {
        const column: usize = @intCast(x0 + @as(i32, @intCast(i)));
        const row: usize = @intCast(y0 + @as(i32, @intCast(j)));
        self.cliff[row][column] = false;
    };
    self.interactable_at(x, y, .{ .door = text });
}

pub fn fence(self: *Builder, x0: i32, x1: i32, y: i32) void {
    var x = x0;
    while (x <= x1) : (x += 1) {
        self.require_free(x, y);
        self.set_low(x, y);
        const piece: usize = piece: {
            if (x == x0) break :piece 0;
            if (x == x1) break :piece 2;
            break :piece 1;
        };
        self.prop_at(x, y, prop.objects.fence[piece], 1, 1);
    }
}

pub fn occupied(self: *const Builder, x: i32, y: i32) bool {
    const here = [2]i32{ x, y };
    for (self.pickup_tile[0..self.n_pickups]) |tile| if (std.meta.eql(tile, here)) return true;
    for (self.heart_piece_tile[0..self.n_heart_pieces]) |tile| {
        if (std.meta.eql(tile, here)) return true;
    }
    const at = tile_grid.corner_of(.{ x, y });
    const count = self.n_interactables;
    for (self.interactable_pos[0..count], self.interactable_kind[0..count]) |pos, kind| {
        const below: i32 = if (kind == .vending) layout.tile_px else 0;
        const on_row = pos[1] + below == at[1] or pos[1] == at[1];
        if (pos[0] == at[0] and on_row) return true;
    }
    for (self.obj_pos[0..self.n_objs]) |pos| if (std.meta.eql(pos, at)) return true;
    return false;
}
