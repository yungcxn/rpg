//! Hedge wall, the Hedgecutter's level 3 perk: brambles a honing finisher raises across its swing

// kb/design/weapons.txt class perks: the brambles stand 5 s, mobs cannot pass them and snag on them
// for thorn damage once a wall; the player walks through (the agent's pick, 2026-12-09)
const std = @import("std");
const Mobs = @import("../../entities/Mobs.zig");
const half_tile = engine.layout.tile_px / 2;
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const FightScene = @import("../fight/Scene.zig");
const hits = @import("../fight/hits.zig");

const Hedge = @This();

pub const max = 4;
pub const tiles = 3;
pub const ticks = 5 * engine.layout.ticks_per_second;
// the look by age: two rise frames, the bramble, then it dries, sags and leaves stubs
const rise_frame = 4;
const dry_from = ticks - 60;
const sag_from = ticks - 24;
// the stubs no longer hold a mob
const stubs_from = ticks - 10;
const thorn_hp = 10;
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
    snagged: Mobs.Set = .empty,

    pub fn stands(self: Wall) bool {
        return self.age < ticks;
    }

    pub const live = stands;

    pub fn holds(self: Wall) bool {
        return self.age < stubs_from;
    }
};

walls: engine.Pool(Wall, max) = .{},

pub fn holding(self: *const Hedge) bool {
    for (self.walls.items) |wall| if (wall.holds()) return true;
    return false;
}

/// `solid` with every holding bramble tile set
pub fn fence(self: *const Hedge, solid: *grid.Tiles.Solid) void {
    for (self.walls.items) |wall| {
        if (!wall.holds()) continue;
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |k| solid[tile_index(wall.at[k])] = true;
    }
}

/// a honing finisher's blade `box` lays the line across the way the player faces, on the free
/// tiles; a bramble whose tile has a mob on it snags it and rises once it is knocked clear
pub fn raise(self: *Hedge, scene: FightScene, box: [4]f32) void {
    const mid = @Vector(2, f32){ box[0] + box[2] / 2, box[1] + box[3] / 2 };
    const center = [2]i32{ engine.grid.tile_of(mid[0]), engine.grid.tile_of(mid[1]) };
    const across: [2]i32 = switch (scene.player.dir) {
        .left, .right => .{ 0, 1 },
        .up, .down => .{ 1, 0 },
    };
    var wall: Wall = .{ .age = 0 };
    for (0..tiles) |k| {
        const side: i32 = @as(i32, @intCast(k)) - 1;
        const tile = [2]i32{ center[0] + across[0] * side, center[1] + across[1] * side };
        const inside = tile[0] >= 0 and tile[1] >= 0 and tile[0] < grid.w and
            tile[1] < grid.h;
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
pub fn step(self: *Hedge, scene: FightScene) void {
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

fn rise_clear(scene: FightScene, wall: *Wall) void {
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
fn mob_on(scene: FightScene, wall: *Wall, box: [4]f32) bool {
    var found = false;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !engine.vecmath.overlaps(box, scene.mobs.base_of(i))) continue;
        found = true;
        if (wall.snagged.isSet(i)) continue;
        wall.snagged.set(i);
        snag(scene, i, .{ box[0] + box[2] / 2, box[1] + box[3] / 2 });
    }
    return found;
}

// the thorns catch it: a scratch of hp, torn bramble bits, a stagger back off the line
fn snag(scene: FightScene, i: usize, from: @Vector(2, f32)) void {
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    scene.parts.burst(.leaf_rust, .{ middle[0], foot }, foot - middle[1], snag_bits, 1.1, 1.2);
    scene.play_at(.thorn_snag, middle[0]);
    if (scene.mobs.drain(i, thorn_hp)) return hits.wreck(scene, i);
    _ = scene.mobs.stagger(i, from);
}

// the risen brambles shed dry bits and crackle, heard at the first
fn wither(scene: FightScene, wall: *const Wall) void {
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
    var out: engine.layout.Cell = @bitCast(look);
    out.flip = k == tiles / 2;
    return @bitCast(out);
}

pub fn tile_box(at: [2]u8) [4]f32 {
    const px: f32 = engine.layout.tile_px;
    return .{ @as(f32, @floatFromInt(at[0])) * px, @as(f32, @floatFromInt(at[1])) * px, px, px };
}

fn grown(box: [4]f32) [4]f32 {
    return .{ box[0] - 1, box[1] - 1, box[2] + 2, box[3] + 2 };
}

fn tile_index(at: [2]u8) usize {
    return @as(usize, at[1]) * grid.w + at[0];
}

const t = std.testing;
const test_util = @import("../test_util.zig");
const art_ground = @import("../../art/ground.zig");
const art_props = @import("../../art/props.zig");
const engine = @import("engine");
const grid = @import("../../world/overworld/grid.zig");

// Hedgecutter's light chain swung at the dummy, pressed every other tick
fn chain_at_dummy(blade: u2) Game {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.skilltree.set_blade_level(.hedgecutter, blade);
    const dummy = overworld.baked.dummy;
    game.player.place(.{ dummy[0] - 18, dummy[1] });
    game.player.dir = .right;
    for (0..240) |k| {
        game.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
        if (game.runs.hedge.holding()) break;
    }
    return game;
}

test "hedge wall: a whole Hedgecutter chain lays brambles across the swing, only with the node" {
    const game = chain_at_dummy(3);
    try t.expect(game.runs.hedge.holding());
    const wall = game.runs.hedge.walls.items[oldest_standing(&game.runs.hedge)];
    try t.expectEqual(wall.at[0][0], wall.at[2][0]);
    try t.expectEqual(wall.at[0][1] + 2, wall.at[2][1]);
    const laid = wall.up.count() + wall.waiting.count();
    try t.expect(laid >= 1 and laid <= tiles);
    try t.expect(!chain_at_dummy(2).runs.hedge.holding());
}

fn oldest_standing(hedge: *const Hedge) usize {
    for (hedge.walls.items, 0..) |wall, k| if (wall.stands()) return k;
    unreachable;
}

// one grazer and a wall of one bramble the tile right of its feet
fn grazer_by_wall(game: *Game) void {
    test_util.arena(game, overworld.baked.mob_homes[0..1], &.{.grazer});
    game.mobs.hp[0] = 1000;
    const base = game.mobs.base_of(0);
    const at = [2]u8{
        @intCast(engine.grid.tile_of(base[0] + base[2]) + 1),
        @intCast(engine.grid.tile_of(base[1] + base[3] / 2)),
    };
    var wall: Wall = .{ .age = 2 * rise_frame };
    wall.at[1] = at;
    wall.up.set(1);
    game.runs.hedge.walls.items[0] = wall;
}

test "hedge wall: a mob cannot walk through, it snags once a wall for thorn damage" {
    var game = Game.init_plain();
    grazer_by_wall(&game);
    var fenced = game.solid;
    game.runs.hedge.fence(&fenced);
    const wall_x = tile_box(game.runs.hedge.walls.items[0].at[1])[0];
    for (0..40) |_| game.mobs.move(0, .{ 1, 0 }, &fenced);
    const base = game.mobs.base_of(0);
    try t.expect(base[0] + base[2] <= wall_x and base[0] + base[2] > wall_x - 1);
    game.sounds = .empty;
    game.runs.hedge.step(game.make_scene());
    try t.expectEqual(@as(u16, 1000 - thorn_hp), game.mobs.hp[0]);
    try t.expect(game.sounds.contains(.thorn_snag));
    for (0..20) |_| game.runs.hedge.step(game.make_scene());
    try t.expectEqual(@as(u16, 1000 - thorn_hp), game.mobs.hp[0]);
}

test "hedge wall: a bramble on a mob waits, snagging it, and rises once the tile is clear" {
    var game = Game.init_plain();
    grazer_by_wall(&game);
    const base = game.mobs.base_of(0);
    var wall: Wall = .{ .age = 0 };
    wall.at[0] = .{
        @intCast(engine.grid.tile_of(base[0])),
        @intCast(engine.grid.tile_of(base[1])),
    };
    wall.waiting.set(0);
    game.runs.hedge.walls.items[0] = wall;
    game.runs.hedge.step(game.make_scene());
    try t.expect(!game.runs.hedge.walls.items[0].up.isSet(0));
    try t.expectEqual(@as(u16, 1000 - thorn_hp), game.mobs.hp[0]);
    game.mobs.pos[0][1] += 3 * engine.layout.tile_px;
    game.sounds = .empty;
    game.runs.hedge.step(game.make_scene());
    try t.expect(game.runs.hedge.walls.items[0].up.isSet(0) and game.sounds.contains(.hedge_rise));
    const look = cell(game.runs.hedge.walls.items[0], 0) & ~flip_bit;
    try t.expectEqual(art_props.things.hedge_rise[0], look);
}

const flip_bit: u32 = @bitCast(
    engine.layout.Cell{ .tx = 0, .ty = 0, .present = false, .flip = true },
);

test "hedge wall: the player walks through the brambles" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    const dummy = overworld.baked.dummy;
    game.player.place(.{ dummy[0] - 64, dummy[1] + 24 });
    const feet = game.player.feet();
    var wall: Wall = .{ .age = 2 * rise_frame };
    wall.at[1] = .{
        @intCast(engine.grid.tile_of(feet[0] + feet[2]) + 1),
        @intCast(engine.grid.tile_of(feet[1])),
    };
    wall.up.set(1);
    game.runs.hedge.walls.items[0] = wall;
    const beyond = tile_box(wall.at[1])[0] + engine.layout.tile_px;
    for (0..60) |_| game.step(test_util.press(.right));
    try t.expect(game.player.feet()[0] > beyond);
}

test "hedge wall: the brambles dry, sag, stop holding at the stubs and are gone after 5 s" {
    var game = Game.init_plain();
    var wall: Wall = .{ .age = 0 };
    wall.at[1] = .{ 4, 4 };
    wall.up.set(1);
    game.runs.hedge.walls.items[0] = wall;
    var heard_dry = false;
    for (0..ticks) |k| {
        game.sounds = .empty;
        game.runs.hedge.step(game.make_scene());
        heard_dry = heard_dry or game.sounds.contains(.hedge_wither);
        const age = k + 1;
        try t.expectEqual(age < stubs_from, game.runs.hedge.holding());
        const look = cell(game.runs.hedge.walls.items[0], 1) & ~flip_bit;
        if (age == sag_from) try t.expectEqual(art_props.things.hedge_sag, look);
    }
    try t.expect(heard_dry and !game.runs.hedge.walls.items[0].stands());
}
