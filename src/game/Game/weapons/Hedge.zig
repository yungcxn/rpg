//! Hedge wall, the Hedgecutter's level 3 perk: brambles a honing finisher raises across its swing

// kb/design/weapons.txt class perks: the brambles stand 5 s, mobs cannot pass them and snag on them
// for thorn damage once a wall; the player walks through (the agent's pick, 2026-12-09)
const std = @import("std");
const Mobs = @import("../../entities/Mobs.zig");
const half_tile = engine.layout.tile_px / 2;
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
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
const thorn_hp = 1;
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

    pub fn stands(w: Wall) bool {
        return w.age < ticks;
    }

    pub const live = stands;

    pub fn holds(w: Wall) bool {
        return w.age < stubs_from;
    }
};

walls: engine.Pool(Wall, max) = .{},

pub fn holding(h: *const Hedge) bool {
    for (h.walls.items) |w| if (w.holds()) return true;
    return false;
}

/// `solid` with every holding bramble tile set
pub fn fence(h: *const Hedge, solid: *grid.Tiles.Solid) void {
    for (h.walls.items) |w| {
        if (!w.holds()) continue;
        var it = w.up.iterator(.{});
        while (it.next()) |k| solid[tile_index(w.at[k])] = true;
    }
}

/// a honing finisher's blade `box` lays the line across the way the player faces, on the free
/// tiles; a bramble whose tile has a mob on it snags it and rises once it is knocked clear
pub fn raise(game: *Game, box: [4]f32) void {
    const mid = @Vector(2, f32){ box[0] + box[2] / 2, box[1] + box[3] / 2 };
    const center = [2]i32{ engine.grid.tile_of(mid[0]), engine.grid.tile_of(mid[1]) };
    const across: [2]i32 = switch (game.player.dir) {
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
        if (!game.solid[i] and !game.overworld.shallow[i]) wall.waiting.set(k);
    }
    if (wall.waiting.count() == 0) return;
    rise_clear(game, &wall);
    game.hedge.walls.take().* = wall;
}

/// each tick: the walls age, waiting brambles rise on cleared tiles, a mob pressing on a
/// holding bramble snags on it, once a wall
pub fn step(game: *Game) void {
    for (&game.hedge.walls.items) |*w| {
        if (!w.stands()) continue;
        w.age += 1;
        if (w.age == dry_from) wither(game, w);
        if (!w.holds()) continue;
        if (w.age < dry_from) rise_clear(game, w);
        var it = w.up.iterator(.{});
        while (it.next()) |k| _ = mob_on(game, w, grown(tile_box(w.at[k])));
    }
}

fn rise_clear(game: *Game, w: *Wall) void {
    var it = w.waiting.iterator(.{});
    while (it.next()) |k| {
        const b = tile_box(w.at[k]);
        if (mob_on(game, w, b)) continue;
        w.waiting.unset(k);
        w.up.set(k);
        w.rose[k] = w.age;
        game.parts.burst(.clod, .{ b[0] + half_tile, b[1] + 15 }, 1, rise_clods, 1.2, 1.3);
        game_sound.play_at(game, .hedge_rise, b[0] + half_tile);
    }
}

// snags each unsnagged mob whose feet touch `box`; true when one was there
fn mob_on(game: *Game, w: *Wall, box: [4]f32) bool {
    var found = false;
    for (0..game.mobs.n) |i| {
        if (!game.mobs.alive(i) or !engine.vecmath.overlaps(box, game.mobs.base_of(i))) continue;
        found = true;
        if (w.snagged.isSet(i)) continue;
        w.snagged.set(i);
        snag(game, i, .{ box[0] + box[2] / 2, box[1] + box[3] / 2 });
    }
    return found;
}

// the thorns catch it: a scratch of hp, torn bramble bits, a stagger back off the line
fn snag(game: *Game, i: usize, from: @Vector(2, f32)) void {
    const m = game.mobs.middle(i);
    const foot = game.mobs.foot_y(i);
    game.parts.burst(.leaf_rust, .{ m[0], foot }, foot - m[1], snag_bits, 1.1, 1.2);
    game_sound.play_at(game, .thorn_snag, m[0]);
    if (game.mobs.drain(i, thorn_hp)) return hits.wreck(game, i);
    _ = game.mobs.stagger(i, from);
}

// the risen brambles shed dry bits and crackle, heard at the first
fn wither(game: *Game, w: *const Wall) void {
    var it = w.up.iterator(.{});
    while (it.next()) |k| {
        const b = tile_box(w.at[k]);
        game.parts.burst(.leaf_rust, .{ b[0] + half_tile, b[1] + 15 }, 8, wither_bits, 0.5, 0.4);
    }
    const first = w.up.findFirstSet() orelse return;
    game_sound.play_at(game, .hedge_wither, tile_box(w.at[first])[0] + half_tile);
}

/// the cell a bramble of `w` shows at its age; the middle one is mirrored
pub fn cell(w: Wall, k: usize) u32 {
    const since_rose = w.age - w.rose[k];
    const c: u32 = if (since_rose < rise_frame)
        art_props.things.hedge_rise[0]
    else if (since_rose < 2 * rise_frame)
        art_props.things.hedge_rise[1]
    else if (w.age < dry_from)
        art_ground.flora.brambles[0]
    else if (w.age < sag_from)
        art_props.things.hedge_dry
    else if (w.age < stubs_from)
        art_props.things.hedge_sag
    else
        art_props.things.hedge_stubs;
    var out: engine.layout.Cell = @bitCast(c);
    out.flip = k == tiles / 2;
    return @bitCast(out);
}

pub fn tile_box(at: [2]u8) [4]f32 {
    const px: f32 = engine.layout.tile_px;
    return .{ @as(f32, @floatFromInt(at[0])) * px, @as(f32, @floatFromInt(at[1])) * px, px, px };
}

fn grown(b: [4]f32) [4]f32 {
    return .{ b[0] - 1, b[1] - 1, b[2] + 2, b[3] + 2 };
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
const game_sound = @import("../sound.zig");

// Hedgecutter's light chain swung at the dummy, pressed every other tick
fn chain_at_dummy(blade: u2) Game {
    var g = Game.init_plain(&overworld.baked);
    g.mobs.n = 0;
    g.skilltree.set_blade_level(.hedgecutter, blade);
    const d = g.overworld.dummy;
    g.player.place(.{ d[0] - 18, d[1] });
    g.player.dir = .right;
    for (0..240) |k| {
        g.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
        if (g.hedge.holding()) break;
    }
    return g;
}

test "hedge wall: a whole Hedgecutter chain lays brambles across the swing, only with the node" {
    const g = chain_at_dummy(3);
    try t.expect(g.hedge.holding());
    const w = g.hedge.walls.items[oldest_standing(&g.hedge)];
    try t.expectEqual(w.at[0][0], w.at[2][0]);
    try t.expectEqual(w.at[0][1] + 2, w.at[2][1]);
    const laid = w.up.count() + w.waiting.count();
    try t.expect(laid >= 1 and laid <= tiles);
    try t.expect(!chain_at_dummy(2).hedge.holding());
}

fn oldest_standing(h: *const Hedge) usize {
    for (h.walls.items, 0..) |w, k| if (w.stands()) return k;
    unreachable;
}

// one grazer and a wall of one bramble the tile right of its feet
fn grazer_by_wall(g: *Game) void {
    test_util.arena(g, g.overworld.mob_homes[0..1], &.{.grazer});
    g.mobs.hp[0] = 100;
    const b = g.mobs.base_of(0);
    const at = [2]u8{
        @intCast(engine.grid.tile_of(b[0] + b[2]) + 1),
        @intCast(engine.grid.tile_of(b[1] + b[3] / 2)),
    };
    var w: Wall = .{ .age = 2 * rise_frame };
    w.at[1] = at;
    w.up.set(1);
    g.hedge.walls.items[0] = w;
}

test "hedge wall: a mob cannot walk through, it snags once a wall for thorn damage" {
    var g = Game.init_plain(&overworld.baked);
    grazer_by_wall(&g);
    var fenced = g.solid;
    g.hedge.fence(&fenced);
    const wall_x = tile_box(g.hedge.walls.items[0].at[1])[0];
    for (0..40) |_| g.mobs.move(0, .{ 1, 0 }, &fenced);
    const b = g.mobs.base_of(0);
    try t.expect(b[0] + b[2] <= wall_x and b[0] + b[2] > wall_x - 1);
    g.sounds = .empty;
    step(&g);
    try t.expectEqual(@as(u8, 100 - thorn_hp), g.mobs.hp[0]);
    try t.expect(g.sounds.contains(.thorn_snag));
    for (0..20) |_| step(&g);
    try t.expectEqual(@as(u8, 100 - thorn_hp), g.mobs.hp[0]);
}

test "hedge wall: a bramble on a mob waits, snagging it, and rises once the tile is clear" {
    var g = Game.init_plain(&overworld.baked);
    grazer_by_wall(&g);
    const b = g.mobs.base_of(0);
    var w: Wall = .{ .age = 0 };
    w.at[0] = .{ @intCast(engine.grid.tile_of(b[0])), @intCast(engine.grid.tile_of(b[1])) };
    w.waiting.set(0);
    g.hedge.walls.items[0] = w;
    step(&g);
    try t.expect(!g.hedge.walls.items[0].up.isSet(0));
    try t.expectEqual(@as(u8, 100 - thorn_hp), g.mobs.hp[0]);
    g.mobs.pos[0][1] += 3 * engine.layout.tile_px;
    g.sounds = .empty;
    step(&g);
    try t.expect(g.hedge.walls.items[0].up.isSet(0) and g.sounds.contains(.hedge_rise));
    try t.expectEqual(art_props.things.hedge_rise[0], cell(g.hedge.walls.items[0], 0) & ~flip_bit);
}

const flip_bit: u32 = @bitCast(
    engine.layout.Cell{ .tx = 0, .ty = 0, .present = false, .flip = true },
);

test "hedge wall: the player walks through the brambles" {
    var g = Game.init_plain(&overworld.baked);
    g.mobs.n = 0;
    const d = g.overworld.dummy;
    g.player.place(.{ d[0] - 64, d[1] + 24 });
    const f = g.player.feet();
    var w: Wall = .{ .age = 2 * rise_frame };
    w.at[1] = .{
        @intCast(engine.grid.tile_of(f[0] + f[2]) + 1),
        @intCast(engine.grid.tile_of(f[1])),
    };
    w.up.set(1);
    g.hedge.walls.items[0] = w;
    const beyond = tile_box(w.at[1])[0] + engine.layout.tile_px;
    for (0..60) |_| g.step(test_util.press(.right));
    try t.expect(g.player.feet()[0] > beyond);
}

test "hedge wall: the brambles dry, sag, stop holding at the stubs and are gone after 5 s" {
    var g = Game.init_plain(&overworld.baked);
    var w: Wall = .{ .age = 0 };
    w.at[1] = .{ 4, 4 };
    w.up.set(1);
    g.hedge.walls.items[0] = w;
    var heard_dry = false;
    for (0..ticks) |k| {
        g.sounds = .empty;
        step(&g);
        heard_dry = heard_dry or g.sounds.contains(.hedge_wither);
        const age = k + 1;
        try t.expectEqual(age < stubs_from, g.hedge.holding());
        const look = cell(g.hedge.walls.items[0], 1) & ~flip_bit;
        if (age == sag_from) try t.expectEqual(art_props.things.hedge_sag, look);
    }
    try t.expect(heard_dry and !g.hedge.walls.items[0].stands());
}
