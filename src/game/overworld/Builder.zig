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
const Source = @import("Source.zig");
const cliff = @import("cliff.zig");
const lay = @import("lay.zig");
const things = @import("things.zig");
const Drops = @import("Fall/Drops.zig");
const woods = @import("woods.zig");

const Builder = @This();

const max_interactables = interactable.max;
const max_objects = entity_object.max;

const max_props = 2048;
const max_placed = 32;
const max_mobs = entity_mob.max;
const max_lamps = 16;
const max_buzz = 8;
const hazard_pad = 2;
const max_hazards = 64;

const Marks = [world_grid.h][world_grid.w]bool;

source: *const Source,
/// two a tile, as the renderer takes them
cells: lay.Cells = @splat(@splat(@splat(cell.empty))),
solid: Marks = @splat(@splat(false)),
/// solid and taller than he is
cover: Marks = @splat(@splat(false)),
/// built up over the shore: no tide climbs it
raised: Marks = @splat(@splat(false)),
// something lies on it, and nothing else may
taken: Marks = @splat(@splat(false)),
seeds: woods.Grid = @splat(@splat(.{})),
flats: std.ArrayList(layout.Sprite) = .empty,
standing: std.ArrayList(Stand) = .empty,
// the bridges' and falls', in the order they lie on each other
decks: []const layout.Sprite = &.{},
rising: []const things.Rising = &.{},
sprays: []const Drops = &.{},
moving: things.Moving = undefined,
rims: cliff.Rims = .{ .west = &.{}, .east = &.{} },
props: [max_props]layout.Sprite = undefined,
n_props: usize = 0,
placed: [max_placed]baked.Placed = undefined,
n_placed: usize = 0,
dummy_at: [2]i32 = .{ 0, 0 },
// whole px
mob_at: [max_mobs][2]i32 = undefined,
mob_kinds: [max_mobs]entity_mob.Kind = undefined,
n_mobs: usize = 0,
obj_pos: [max_objects][2]i32 = undefined,
obj_kind: [max_objects]entity_object.Id = undefined,
obj_look: [max_objects]entity_object.Statue = @splat(.{}),
n_objs: usize = 0,
ledge: Marks = @splat(@splat(false)),
shallow: Marks = @splat(@splat(false)),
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
rocky: Marks = @splat(@splat(false)),
relic: Marks = @splat(@splat(false)),
tall: [world_grid.h][world_grid.w]art_ground.flora.Plant = @splat(@splat(.none)),

/// what stands, by the row of its foot
pub const Stand = struct { key: i32, sprite: layout.Sprite };

pub fn stand(self: *Builder, gpa: std.mem.Allocator, one: layout.Sprite, key: i32) !void {
    try self.standing.append(gpa, .{ .key = key, .sprite = one });
}

/// a broken map: the world tool's run fails with the message, so the build does
pub fn fail(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print("map: " ++ fmt ++ "\n", args);
    std.process.exit(1);
}

fn mark_relic(self: *Builder, x: i32, y: i32) void {
    self.relic[@intCast(y)][@intCast(x)] = true;
}

fn in_map(x: i32, y: i32) bool {
    return x >= 0 and y >= 0 and x < world_grid.w and y < world_grid.h;
}

// open ground off the roads with nothing on it
pub fn is_bare(self: *const Builder, x: usize, y: usize) bool {
    return self.is_open(x, y) and self.source.kind[y][x] != .road;
}

fn is_open(self: *const Builder, x: usize, y: usize) bool {
    if (self.solid[y][x] or self.taken[y][x] or self.tall[y][x] != .none) return false;
    return switch (self.source.kind[y][x]) {
        .grass, .lawn, .heather, .moss, .road, .sand, .flat, .ebb, .field, .petals, .floor => true,
        .none, .creek, .stones, .bog, .bridge, .sea, .river, .pool, .fall => false,
        .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine, .wood_shore => false,
        .giant_drowned, .giant_red, .giant_sakura, .trunk, .tree, .wall, .stairs => false,
        .hollow, .log, .wood_night => false,
    };
}

pub fn require_free(self: *Builder, x: i32, y: i32) void {
    if (!in_map(x, y)) return;
    if (!self.is_bare(@intCast(x), @intCast(y))) self.fail_at(x, y);
}

/// the same where a road may run
pub fn require_open(self: *Builder, x: i32, y: i32) void {
    if (!self.is_open(@intCast(x), @intCast(y))) self.fail_at(x, y);
}

fn fail_at(self: *const Builder, x: i32, y: i32) noreturn {
    const kind = self.source.kind[@intCast(y)][@intCast(x)];
    fail("tile {d},{d} is taken: {t}", .{ x, y, kind });
}

fn require_free_box(self: *Builder, x: i32, y: i32, wide: usize, high: usize) void {
    for (0..wide) |i| for (0..high) |j| {
        self.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
    };
}

fn set_solid(self: *Builder, x: i32, y: i32) void {
    if (!in_map(x, y)) return;
    self.solid[@intCast(y)][@intCast(x)] = true;
    self.cover[@intCast(y)][@intCast(x)] = true;
}

pub fn flatten_last(self: *Builder) void {
    const placed = &self.props[self.n_props - 1];
    placed.* = cell.flat(placed.*);
}

pub fn set_low(self: *Builder, x: i32, y: i32) void {
    self.set_solid(x, y);
    self.cover[@intCast(y)][@intCast(x)] = false;
}

// lies over a tile's ground, and nothing else may
fn lay_over(self: *Builder, x: i32, y: i32, sheet_cell: u32) void {
    self.cells[@intCast(y)][@intCast(x)][1] = sheet_cell;
    self.taken[@intCast(y)][@intCast(x)] = true;
}

pub fn stamp(self: *Builder, comptime pattern: Stamp, x: i32, y: i32) void {
    for (0..pattern.h) |j| for (0..pattern.w) |i| {
        const tx = pattern.tx + i;
        const ty = pattern.ty + j;
        if (base_sheet.tile_empty(tx, ty)) continue;
        const map_x = x + @as(i32, @intCast(i));
        const map_y = y + @as(i32, @intCast(j));
        self.require_free(map_x, map_y);
        self.lay_over(map_x, map_y, cell.at(@intCast(tx), @intCast(ty)));
        self.set_solid(map_x, map_y);
        self.rocky[@intCast(map_y)][@intCast(map_x)] = true;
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

pub fn flower(self: *Builder, x: i32, y: i32, sheet_cell: u32) void {
    self.require_free(x, y);
    self.require_free(x, y + 1);
    self.prop_at(x, y, sheet_cell, 1, 2);
}

pub fn pickup(self: *Builder, x: i32, y: i32, id: game_item.Id) void {
    if (self.n_pickups == Progress.max_pickups) fail("too many pickups", .{});
    self.require_open(x, y);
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

/// a gargoyle and the statues he hides in, tiles off the one between them all
pub fn gargoyle(self: *Builder, x: i32, y: i32, set: []const Stands) void {
    self.mob(.gargoyle, x, y);
    for (set) |one| {
        const at = [2]i32{ x + one.off[0], y + one.off[1] };
        // he runs round it, his wings reach over the tiles beside it
        for ([_]i32{ -1, 1 }) |side| {
            self.require_free(at[0] + side, at[1]);
            self.require_free(at[0], at[1] + side);
        }
        self.obj_look[self.n_objs] = one.look;
        self.object(at[0], at[1], .statue);
    }
}

const Stands = struct { off: [2]i32, look: entity_object.Statue = .{} };

pub fn object(self: *Builder, x: i32, y: i32, kind: entity_object.Id) void {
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
        self.lay_over(x, y, prop.objects.ledge[piece]);
        self.set_low(x, y);
        self.ledge[@intCast(y)][@intCast(x)] = true;
    }
}

pub fn puddle(self: *Builder, x: i32, y: i32) void {
    const pattern = Stamp.puddle;
    for (0..pattern.h) |j| for (0..pattern.w) |i| {
        const map_x = x + @as(i32, @intCast(i));
        const map_y = y + @as(i32, @intCast(j));
        self.require_open(map_x, map_y);
        const sheet_cell = cell.at(@intCast(pattern.tx + i), @intCast(pattern.ty + j));
        self.lay_over(map_x, map_y, cell.shimmering(sheet_cell));
        self.shallow[@intCast(map_y)][@intCast(map_x)] = true;
    };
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
