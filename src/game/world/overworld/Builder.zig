//! the overworld under construction: a stamp board of tiles, props and interactables

const std = @import("std");
const items = @import("../../items.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const mob_kinds = @import("../../entities/mobs/kinds.zig");
const grid = @import("grid.zig");
const types = @import("types.zig");
const interactables = @import("../../entities/interactables.zig");
const objects = @import("../../entities/objects.zig");
const art_ground = @import("../../art/ground.zig");
const art_props = @import("../../art/props.zig");
const art_sheet = @import("../../art/base/sheet.zig");
const engine = @import("engine");
const stamps = @import("../../art/base/stamps.zig");

const Builder = @This();

const max_interactables = interactables.max;
const max_objects = objects.max;

pub const max_props = 2048;
const max_placed = 32;
const max_mobs = mob_types.max;
const max_lamps = 16;
const max_buzz = 8;
const hazard_pad = 2;
const max_hazards = 64;

pub const Kind = enum(u8) { grass, path, sand };

kind: [grid.h][grid.w]Kind = @splat(@splat(.grass)),
over: [grid.h][grid.w]u32 = @splat(@splat(engine.cell.empty)),
solid: [grid.h][grid.w]bool = @splat(@splat(false)),
low: [grid.h][grid.w]bool = @splat(@splat(false)),
props: [max_props]engine.layout.Sprite = undefined,
n_props: usize = 0,
placed: [max_placed]types.Placed = undefined,
n_placed: usize = 0,
houses: [types.max_houses]types.PlacedHouse = undefined,
n_houses: usize = 0,
dummy_at: [2]i32 = .{ 0, 0 },
mob_at: [max_mobs][2]f32 = undefined,
mob_kind: [max_mobs]mob_types.Kind = undefined,
n_mobs: usize = 0,
obj_pos: [max_objects][2]f32 = undefined,
obj_kind: [max_objects]objects.Object = undefined,
n_objs: usize = 0,
ledge: [grid.h][grid.w]bool = @splat(@splat(false)),
shallow: [grid.h][grid.w]bool = @splat(@splat(false)),
wood: [grid.h][grid.w]bool = @splat(@splat(false)),
interactable_pos: [max_interactables][2]f32 = undefined,
interactable_kind: [max_interactables]interactables.Interactable = undefined,
interactable_arg: [max_interactables]u8 = undefined,
n_interactables: usize = 0,
lamp: [max_lamps][2]f32 = undefined,
n_lamps: usize = 0,
buzz: [max_buzz][2]f32 = undefined,
n_buzz: usize = 0,
hazard: [max_hazards][4]f32 = undefined,
n_hazards: usize = 0,
pickup_tile: [types.max_pickups][2]i32 = undefined,
pickup_item: [types.max_pickups]items.Id = undefined,
n_pickups: usize = 0,
heart_piece_tile: [types.max_heart_pieces][2]i32 = undefined,
n_heart_pieces: usize = 0,
cliff: [grid.h][grid.w]bool = @splat(@splat(false)),
relic: [grid.h][grid.w]bool = @splat(@splat(false)),
tall: [grid.h][grid.w]art_ground.flora.Plant = @splat(@splat(.none)),

/// a broken map: the world tool's run fails with the message, so the build does
pub fn fail(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print("map: " ++ fmt ++ "\n", args);
    std.process.exit(1);
}

pub fn mark_relic(b: *Builder, x: i32, y: i32) void {
    b.relic[@intCast(y)][@intCast(x)] = true;
}

pub fn require_free(b: *Builder, x: i32, y: i32) void {
    if (x < 0 or y < 0 or x >= grid.w or y >= grid.h) return;
    const ux: usize = @intCast(x);
    const uy: usize = @intCast(y);
    if (b.kind[uy][ux] != .grass or b.solid[uy][ux] or b.over[uy][ux] != engine.cell.empty)
        fail("tile {d},{d} is taken", .{ x, y });
}

pub fn set_solid(b: *Builder, x: i32, y: i32) void {
    if (x < 0 or y < 0 or x >= grid.w or y >= grid.h) return;
    b.solid[@intCast(y)][@intCast(x)] = true;
}

pub fn set_low(b: *Builder, x: i32, y: i32) void {
    b.set_solid(x, y);
    b.low[@intCast(y)][@intCast(x)] = true;
}

pub fn area(b: *Builder, x0: i32, y0: i32, x1: i32, y1: i32, k: Kind) void {
    var y = y0;
    while (y <= y1) : (y += 1) {
        var x = x0;
        while (x <= x1) : (x += 1) {
            b.require_free(x, y);
            b.kind[@intCast(y)][@intCast(x)] = k;
        }
    }
}

pub fn stamp(b: *Builder, comptime s: stamps.Stamp, x: i32, y: i32) void {
    for (0..s.h) |j| for (0..s.w) |i| {
        const tx = s.tx + i;
        const ty = s.ty + j;
        if (art_sheet.tile_empty(tx, ty)) continue;
        const mx = x + @as(i32, @intCast(i));
        const my = y + @as(i32, @intCast(j));
        b.require_free(mx, my);
        const pond_water = s.tx == stamps.pond.tx and tx == art_ground.pond_water.tx and
            ty >= art_ground.pond_water.ty_first and ty <= art_ground.pond_water.ty_last;
        const c = if (pond_water) art_ground.water else engine.cell.at(@intCast(tx), @intCast(ty));
        b.over[@intCast(my)][@intCast(mx)] = c;
        b.set_solid(mx, my);
        b.cliff[@intCast(my)][@intCast(mx)] = s.tx != stamps.pond.tx;
    };
    if (b.n_placed == max_placed) fail("too many stamps", .{});
    b.placed[b.n_placed] = .{ .stamp = s, .x = x, .y = y };
    b.n_placed += 1;
}

pub fn prop(b: *Builder, x: i32, y: i32, c: u32, sw: u8, sh: u8) void {
    if (b.n_props == max_props) fail("too many props", .{});
    b.props[b.n_props] = engine.cell.sprite(
        engine.grid.tile_pos(x),
        engine.grid.tile_pos(y),
        c,
        sw,
        sh,
    );
    b.n_props += 1;
}

pub fn tree(b: *Builder, x: i32, y: i32) void {
    for (0..2) |i| for (0..4) |j| {
        b.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
    };
    b.prop(x, y, art_ground.props.tree, 2, 4);
    b.set_solid(x, y + 3);
    b.set_solid(x + 1, y + 3);
}

pub fn flower(b: *Builder, x: i32, y: i32, cell: u32) void {
    b.require_free(x, y);
    b.require_free(x, y + 1);
    b.prop(x, y, cell, 1, 2);
}

pub fn pickup(b: *Builder, x: i32, y: i32, it: items.Id) void {
    if (b.n_pickups == types.max_pickups) fail("too many pickups", .{});
    b.require_free(x, y);
    b.pickup_tile[b.n_pickups] = .{ x, y };
    b.pickup_item[b.n_pickups] = it;
    b.n_pickups += 1;
}

pub fn heart_piece(b: *Builder, x: i32, y: i32) void {
    if (b.n_heart_pieces == types.max_heart_pieces) fail("too many heart pieces", .{});
    b.require_free(x, y);
    b.heart_piece_tile[b.n_heart_pieces] = .{ x, y };
    b.n_heart_pieces += 1;
}

pub fn interactable(b: *Builder, x: i32, y: i32, placed: interactables.Placed) void {
    if (b.n_interactables == max_interactables) fail("too many interactables", .{});
    b.interactable_pos[b.n_interactables] = .{ engine.grid.tile_pos(x), engine.grid.tile_pos(y) };
    b.interactable_kind[b.n_interactables] = placed;
    b.interactable_arg[b.n_interactables] = placed.arg();
    b.n_interactables += 1;
}

pub fn low_interactable(b: *Builder, x: i32, y: i32, placed: interactables.Placed) void {
    b.require_free(x, y);
    b.set_low(x, y);
    b.interactable(x, y, placed);
}

pub fn vending(b: *Builder, x: i32, foot: i32) void {
    b.require_free(x, foot);
    b.set_solid(x, foot);
    b.mark_relic(x, foot);
    b.interactable(x, foot - 1, .vending);
}

pub fn lamp_at(b: *Builder, x: i32, foot: i32) void {
    if (b.n_lamps == max_lamps) fail("too many lamps", .{});
    b.require_free(x, foot);
    b.set_low(x, foot);
    b.prop(x, foot - 2, art_props.things.lamp, 1, 3);
    b.mark_relic(x, foot);
    b.lamp[b.n_lamps] = .{
        engine.grid.tile_pos(x) + 8,
        engine.grid.tile_pos(foot) + engine.layout.tile_px - 1,
    };
    b.n_lamps += 1;
}

pub fn pole_with_cable(b: *Builder, x: i32, foot: i32) void {
    if (b.n_buzz == max_buzz) fail("too many cables", .{});
    b.require_free(x, foot);
    b.set_low(x, foot);
    b.prop(x, foot - 3, art_props.things.pole, 1, 4);
    b.mark_relic(x, foot);
    b.require_free(x + 1, foot);
    b.prop(x + 1, foot, art_props.things.cable, 1, 1);
    b.props[b.n_props - 1] = engine.cell.flat(b.props[b.n_props - 1]);
    b.hazard_tile(x + 1, foot);
    b.buzz[b.n_buzz] = .{ engine.grid.tile_pos(x + 1) + 8, engine.grid.tile_pos(foot) + 8 };
    b.n_buzz += 1;
}

pub fn car(b: *Builder, x: i32, y: i32) void {
    for (0..3) |i| for (0..2) |j| {
        b.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
    };
    b.prop(x, y, art_props.things.car, 3, 2);
    b.mark_relic(x + 1, y + 1);
    for (0..3) |i| b.set_solid(x + @as(i32, @intCast(i)), y + 1);
}

pub fn thorns(b: *Builder, x: i32, y: i32) void {
    b.require_free(x, y);
    b.set_low(x, y);
    b.prop(x, y, art_props.things.thorns, 1, 1);
    b.hazard_tile(x, y);
}

pub fn mushrooms(b: *Builder, x: i32, y: i32) void {
    b.require_free(x, y);
    b.prop(x, y, art_props.things.mushrooms, 1, 1);
    b.props[b.n_props - 1] = engine.cell.flat(b.props[b.n_props - 1]);
}

pub fn hazard_tile(b: *Builder, x: i32, y: i32) void {
    if (b.n_hazards == max_hazards) fail("too many hazards", .{});
    const p = hazard_pad;
    b.hazard[b.n_hazards] = .{
        engine.grid.tile_pos(x) - p,
        engine.grid.tile_pos(y) - p,
        engine.layout.tile_px + 2 * p,
        engine.layout.tile_px + 2 * p,
    };
    b.n_hazards += 1;
}

pub fn mob(b: *Builder, kind: mob_types.Kind, x: i32, y: i32) void {
    if (b.n_mobs == max_mobs) fail("too many mobs", .{});
    const tiles: usize = @intFromFloat(mob_kinds.table.get(kind).size / engine.layout.tile_px);
    for (0..tiles) |j| for (0..tiles) |i| {
        b.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
    };
    b.mob_at[b.n_mobs] = .{ engine.grid.tile_pos(x), engine.grid.tile_pos(y) };
    b.mob_kind[b.n_mobs] = kind;
    b.n_mobs += 1;
}

pub fn dummy(b: *Builder, x: i32, y: i32) void {
    b.require_free(x, y);
    b.require_free(x, y + 1);
    // room on every side for the shears' run through it to end free
    for ([_][2]i32{ .{ x - 1, y + 1 }, .{ x + 1, y + 1 }, .{ x, y + 2 }, .{ x, y - 1 } }) |t| {
        const taken = b.solid[@intCast(t[1])][@intCast(t[0])];
        if (taken) fail("no room by the dummy at {d},{d}", .{ t[0], t[1] });
    }
    b.set_low(x, y + 1);
    b.dummy_at = .{ x, y };
}

pub fn object(b: *Builder, x: i32, y: i32, kind: objects.Object) void {
    if (b.n_objs == max_objects) fail("too many objects", .{});
    b.require_free(x, y);
    b.obj_pos[b.n_objs] = .{ engine.grid.tile_pos(x), engine.grid.tile_pos(y) };
    b.obj_kind[b.n_objs] = kind;
    b.n_objs += 1;
}

pub fn ledge_row(b: *Builder, x0: i32, x1: i32, y: i32) void {
    var x = x0;
    while (x <= x1) : (x += 1) {
        b.require_free(x, y);
        const piece: usize = piece: {
            if (x == x0) break :piece 0;
            if (x == x1) break :piece 2;
            break :piece 1;
        };
        b.over[@intCast(y)][@intCast(x)] = art_props.objects.ledge[piece];
        b.set_low(x, y);
        b.ledge[@intCast(y)][@intCast(x)] = true;
    }
}

pub fn puddle(b: *Builder, x: i32, y: i32) void {
    const s = stamps.puddle;
    for (0..s.h) |j| for (0..s.w) |i| {
        const mx = x + @as(i32, @intCast(i));
        const my = y + @as(i32, @intCast(j));
        b.require_free(mx, my);
        const c = engine.cell.at(@intCast(s.tx + i), @intCast(s.ty + j));
        b.over[@intCast(my)][@intCast(mx)] = engine.cell.shimmering(c);
        b.shallow[@intCast(my)][@intCast(mx)] = true;
    };
}

pub fn bridge(b: *Builder, x0: i32, y: i32) void {
    for (0..3) |i| {
        const x = x0 + @as(i32, @intCast(i));
        b.over[@intCast(y)][@intCast(x)] = art_props.objects.bridge[i];
        b.solid[@intCast(y)][@intCast(x)] = false;
        b.wood[@intCast(y)][@intCast(x)] = true;
    }
}

pub fn used_2x2(b: *Builder, x: i32, y: i32, c: u32, placed: interactables.Placed) void {
    for (0..2) |i| for (0..2) |j| {
        b.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
    };
    b.prop(x, y, c, 2, 2);
    b.set_solid(x, y + 1);
    b.set_solid(x + 1, y + 1);
    if (placed == .dish) b.mark_relic(x, y + 1);
    b.interactable(x, y, placed);
}

pub fn house(
    b: *Builder,
    comptime s: art_props.House,
    x: i32,
    y: i32,
    text: interactables.Text,
) void {
    const x0 = x - s.door;
    const y0 = y - (s.stamp.h - 1);
    b.stamp(s.stamp, x0, y0);
    if (b.n_houses == types.max_houses) fail("too many houses", .{});
    b.houses[b.n_houses] = .{
        .at = .{ engine.grid.tile_pos(x0), engine.grid.tile_pos(y0) },
        .windows = s.windows,
        .stamp = @intCast(b.n_placed - 1),
    };
    b.n_houses += 1;
    for (0..s.stamp.h) |j| for (0..s.stamp.w) |i| {
        const mx: usize = @intCast(x0 + @as(i32, @intCast(i)));
        const my: usize = @intCast(y0 + @as(i32, @intCast(j)));
        b.cliff[my][mx] = false;
    };
    b.interactable(x, y, .{ .door = text });
}

pub fn fence(b: *Builder, x0: i32, x1: i32, y: i32) void {
    var x = x0;
    while (x <= x1) : (x += 1) {
        b.require_free(x, y);
        b.set_low(x, y);
        const piece: usize = piece: {
            if (x == x0) break :piece 0;
            if (x == x1) break :piece 2;
            break :piece 1;
        };
        b.prop(x, y, art_props.objects.fence[piece], 1, 1);
    }
}

pub fn occupied(b: *const Builder, x: i32, y: i32) bool {
    for (b.pickup_tile[0..b.n_pickups]) |t| if (t[0] == x and t[1] == y) return true;
    for (b.heart_piece_tile[0..b.n_heart_pieces]) |t| if (t[0] == x and t[1] == y) return true;
    const n = b.n_interactables;
    for (b.interactable_pos[0..n], b.interactable_kind[0..n]) |p, k| {
        const below: f32 = if (k == .vending) engine.layout.tile_px else 0;
        const foot = p[1] + below;
        if (p[0] == engine.grid.tile_pos(x) and (foot == engine.grid.tile_pos(y) or p[1] ==
            engine.grid.tile_pos(y))) return true;
    }
    for (b.obj_pos[0..b.n_objs]) |p| {
        if (p[0] == engine.grid.tile_pos(x) and p[1] == engine.grid.tile_pos(y)) return true;
    }
    return false;
}
