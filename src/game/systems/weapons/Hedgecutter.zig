//! Hedgecutter in play: Hedge wall, its level 3 perk, brambles a honing finisher raises

// kb/design/weapons.txt class perks: the brambles stand 5 s, mobs cannot pass them and snag on them
// for thorn damage once a wall; the player walks through (the agent's pick, 2026-12-09)
const std = @import("std");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const half_tile = engine_shaders_layout.tile_px / 2;
const overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const fight_hits = @import("../fight/hits.zig");
const art_ground = @import("../../art/ground.zig");
const art_props = @import("../../art/props.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_tiles_grid = @import("engine:tiles/grid.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const world_grid = @import("../../world/grid.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const Hedgecutter = @This();

pub const max = 4;
pub const tiles = 3;
pub const ticks = 5 * engine_shaders_layout.ticks_per_second;
// the look by age: two rise frames, the bramble, then it dries, sags and leaves stubs
pub const rise_frame = 4;
const dry_from = ticks - 60;
pub const sag_from = ticks - 24;
// the stubs no longer hold a mob
pub const stubs_from = ticks - 10;
pub const thorn_hp = 10;
const rise_clods = 4;
const snag_bits = 6;
const wither_bits = 3;

pub const Wall = struct {
    at: [tiles][2]u8 = @splat(.{ 0, 0 }),
    // the brambles risen, and those whose tile still has a mob on it
    up: std.StaticBitSet(tiles) = .empty,
    waiting: std.StaticBitSet(tiles) = .empty,
    // the wall's age as each bramble rose
    rose: [tiles]u16 = @splat(0),
    age: u16 = ticks,
    snagged: EntitiesMobs.Set = .empty,

    pub fn stands(self: Wall) bool {
        return self.age < ticks;
    }

    pub const live = stands;

    pub fn holds(self: Wall) bool {
        return self.age < stubs_from;
    }
};

walls: @import("engine:data/Pool.zig").Pool(Wall, max) = .{},

pub fn blade(_: *Hedgecutter, _: Context, box: ?[4]f32) ?[4]f32 {
    return box;
}
pub fn bite(_: *Hedgecutter, _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn cut(_: *Hedgecutter, _: Context, _: Blow) void {}
pub fn step(_: *Hedgecutter, _: Context, _: ?[4]f32) void {}
pub fn reset(_: *Hedgecutter, _: Context) void {}

/// the swing's first blow landed: with the level 3 node a honing finisher raises the wall
pub fn landed(self: *Hedgecutter, context: Context, box: [4]f32) void {
    const scene = context.scene;
    if (scene.edge.honed and scene.skilltree.has_class_art(.hedgecutter)) self.raise(scene, box);
}

pub fn holding(self: *const Hedgecutter) bool {
    for (self.walls.items) |wall| if (wall.holds()) return true;
    return false;
}

/// `solid` with every holding bramble tile set
pub fn fence(self: *const Hedgecutter, solid: *world_grid.Tiles.Solid) void {
    for (self.walls.items) |wall| {
        if (!wall.holds()) continue;
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |k| solid[tile_index(wall.at[k])] = true;
    }
}

/// `solid` as the mobs meet it: while a wall holds, a copy in `out` with its brambles set
pub fn fenced(
    self: *const Hedgecutter,
    solid: *const world_grid.Tiles.Solid,
    out: *world_grid.Tiles.Solid,
) *const world_grid.Tiles.Solid {
    if (!self.holding()) return solid;
    out.* = solid.*;
    self.fence(out);
    return out;
}

/// a honing finisher's blade `box` lays the line across the way the player faces, on the free
/// tiles; a bramble whose tile has a mob on it snags it and rises once it is knocked clear
pub fn raise(self: *Hedgecutter, scene: Scene, box: [4]f32) void {
    const mid = @Vector(2, f32){ box[0] + box[2] / 2, box[1] + box[3] / 2 };
    const center = [2]i32{ engine_tiles_grid.tile_of(mid[0]), engine_tiles_grid.tile_of(mid[1]) };
    const across: [2]i32 = switch (scene.player.dir) {
        .left, .right => .{ 0, 1 },
        .up, .down => .{ 1, 0 },
    };
    var wall: Wall = .{ .age = 0 };
    for (0..tiles) |k| {
        const side: i32 = @as(i32, @intCast(k)) - 1;
        const tile = [2]i32{ center[0] + across[0] * side, center[1] + across[1] * side };
        const inside = tile[0] >= 0 and tile[1] >= 0 and tile[0] < world_grid.w and
            tile[1] < world_grid.h;
        if (!inside) continue;
        const at = [2]u8{ @intCast(tile[0]), @intCast(tile[1]) };
        wall.at[k] = at;
        const i = tile_index(at);
        if (!scene.solid[i] and !overworld.baked.shallow[i]) wall.waiting.set(k);
    }
    if (wall.waiting.count() == 0) return;
    rise_clear(scene, &wall);
    self.walls.take().* = wall;
}

/// each tick: the walls age, waiting brambles rise on cleared tiles, a mob pressing on a
/// holding bramble snags on it, once a wall
pub fn after_mobs(self: *Hedgecutter, context: Context) void {
    const scene = context.scene;
    for (&self.walls.items) |*wall| {
        if (!wall.stands()) continue;
        wall.age += 1;
        if (wall.age == dry_from) wither(scene, wall);
        if (!wall.holds()) continue;
        if (wall.age < dry_from) rise_clear(scene, wall);
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |k| _ = mob_on(scene, wall, grown(tile_box(wall.at[k])));
    }
}

fn rise_clear(scene: Scene, wall: *Wall) void {
    var waiting = wall.waiting.iterator(.{});
    while (waiting.next()) |k| {
        const box = tile_box(wall.at[k]);
        if (mob_on(scene, wall, box)) continue;
        wall.waiting.unset(k);
        wall.up.set(k);
        wall.rose[k] = wall.age;
        scene.parts.burst(.clod, .{ box[0] + half_tile, box[1] + 15 }, 1, rise_clods, 1.2, 1.3);
        scene.play_at(.hedge_rise, box[0] + half_tile);
    }
}

// snags each unsnagged mob whose feet touch `box`; true when one was there
fn mob_on(scene: Scene, wall: *Wall, box: [4]f32) bool {
    var found = false;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !engine_vecmath.overlaps(box, scene.mobs.base_of(i))) continue;
        found = true;
        if (wall.snagged.isSet(i)) continue;
        wall.snagged.set(i);
        snag(scene, i, .{ box[0] + box[2] / 2, box[1] + box[3] / 2 });
    }
    return found;
}

// the thorns catch it: a scratch of hp, torn bramble bits, a stagger back off the line
fn snag(scene: Scene, i: usize, from: @Vector(2, f32)) void {
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    scene.parts.burst(.leaf_rust, .{ middle[0], foot }, foot - middle[1], snag_bits, 1.1, 1.2);
    scene.play_at(.thorn_snag, middle[0]);
    if (scene.mobs.drain(i, thorn_hp)) return fight_hits.wreck(scene, i);
    _ = scene.mobs.stagger(i, from);
}

// the risen brambles shed dry bits and crackle, heard at the first
fn wither(scene: Scene, wall: *const Wall) void {
    var up_tiles = wall.up.iterator(.{});
    while (up_tiles.next()) |k| {
        const box = tile_box(wall.at[k]);
        const foot = [2]f32{ box[0] + half_tile, box[1] + 15 };
        scene.parts.burst(.leaf_rust, foot, 8, wither_bits, 0.5, 0.4);
    }
    const first = wall.up.findFirstSet() orelse return;
    scene.play_at(.hedge_wither, tile_box(wall.at[first])[0] + half_tile);
}

/// the cell a bramble of `w` shows at its age; the middle one is mirrored
pub fn cell(wall: Wall, k: usize) u32 {
    const since_rose = wall.age - wall.rose[k];
    const look: u32 = look: {
        if (since_rose < rise_frame) break :look art_props.things.hedge_rise[0];
        if (since_rose < 2 * rise_frame) break :look art_props.things.hedge_rise[1];
        if (wall.age < dry_from) break :look art_ground.flora.brambles[0];
        if (wall.age < sag_from) break :look art_props.things.hedge_dry;
        if (wall.age < stubs_from) break :look art_props.things.hedge_sag;
        break :look art_props.things.hedge_stubs;
    };
    var out: engine_shaders_layout.Cell = @bitCast(look);
    out.flip = k == tiles / 2;
    return @bitCast(out);
}

pub fn tile_box(at: [2]u8) [4]f32 {
    const px: f32 = engine_shaders_layout.tile_px;
    return .{ @as(f32, @floatFromInt(at[0])) * px, @as(f32, @floatFromInt(at[1])) * px, px, px };
}

fn grown(box: [4]f32) [4]f32 {
    return .{ box[0] - 1, box[1] - 1, box[2] + 2, box[3] + 2 };
}

fn tile_index(at: [2]u8) usize {
    return @as(usize, at[1]) * world_grid.w + at[0];
}
