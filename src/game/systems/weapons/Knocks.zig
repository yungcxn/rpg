//! knock slams (kb/design/weapons.txt): a mob a knock hurls into a wall, rock or mob is slammed

const std = @import("std");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entities/Mobs.zig");
const grid = @import("../../world/overworld/grid.zig");
const Game = @import("../../Game.zig");
const hits = @import("../fight/hits.zig");
const mob_turn = @import("../fight/mob_turn.zig");
const Boulderhead = @import("Boulderhead.zig");
const engine = @import("engine");
const mob_types = @import("../../entities/mobs/types.zig");
const player_health = @import("../../player/health.zig");
const game_sound = @import("../audio/sound.zig");

const Knocks = @This();

// px a tick a hurled mob must still fly at for what it meets to slam it
const slam_speed = 1.0;

// the mobs in flight and the hp the slam each one meets takes
flying: Mobs.Set = .empty,
harm: [mob_types.max]u16 = @splat(0),

/// mob i struck from `from` by the player's move `s`: its knock hurls it straight away from
/// the blow, or along Boulderhead's pendulum swing
pub fn struck(game: *Game, i: usize, s: combat.Spec, from: @Vector(2, f32)) void {
    if (s.knock == 0) return;
    hurl(game, i, Boulderhead.knock_way(game, i, from), s.knock, slam_harm(s.damage));
}

/// mob i thrown along the unit `way` at `speed` px a tick; what it meets in flight takes
/// `harm`
pub fn hurl(game: *Game, i: usize, way: @Vector(2, f32), speed: f32, harm: u16) void {
    if (!game.mobs.hurl(i, .{ way[0] * speed, way[1] * speed })) return;
    game.knocks.flying.set(i);
    game.knocks.harm[i] = harm;
}

// a slam takes half the blow's own hp, at least a half heart
pub fn slam_harm(damage: u16) u16 {
    return @max(player_health.half_heart, (damage + 1) / 2);
}

/// before the mobs move: one flying into another mob this tick slams both, one flying
/// into a wall or rock slams itself and bounces off; a slowed or fallen one lands
pub fn step(game: *Game) void {
    const k = &game.knocks;
    const r = &game.mobs;
    var left = k.flying.iterator(.{});
    while (left.next()) |i| {
        const v = r.aim[i];
        if (!in_flight(r, i) or engine.vecmath.len(v) < slam_speed) {
            k.flying.unset(i);
            continue;
        }
        if (into_mob(r, i)) |j| {
            k.flying.unset(i);
            const at = r.middle(i);
            hits.mob_blow(game, j, k.harm[i], at, 0);
            hits.mob_blow(game, i, k.harm[i], r.middle(j), 0);
            mob_turn.bumped(game, i, false);
            game_sound.play_at(game, .mob_clash, at[0]);
        } else if (into_wall(game, i)) |wall| {
            k.flying.unset(i);
            hits.mob_blow(game, i, k.harm[i], wall, 0);
            mob_turn.bumped(game, i, false);
            game_sound.play_at(game, .wall_slam, wall[0]);
        }
    }
}

fn in_flight(r: *const Mobs, i: usize) bool {
    if (!r.alive(i)) return false;
    return switch (r.state[i]) {
        .stagger, .open, .flipped => true,
        else => false,
    };
}

// the first other live mob mob i's body meets on this tick's flight
fn into_mob(r: *const Mobs, i: usize) ?usize {
    const v = r.aim[i];
    const b = r.body_of(i);
    const next = [4]f32{ b[0] + v[0], b[1] + v[1], b[2], b[3] };
    for (0..r.n) |j| {
        if (j == i or !r.alive(j)) continue;
        if (engine.vecmath.overlaps(b, r.body_of(j))) continue;
        if (engine.vecmath.overlaps(next, r.body_of(j))) return j;
    }
    return null;
}

// where mob i's base meets a wall or rock on this tick's flight, on either axis
fn into_wall(game: *const Game, i: usize) ?@Vector(2, f32) {
    const r = &game.mobs;
    const v = r.aim[i];
    const m = r.middle(i);
    inline for (0..2) |axis| {
        if (@abs(v[axis]) >= slam_speed) {
            var b = r.base_of(i);
            b[axis] += v[axis];
            if (grid.Tiles.first_solid_in(&game.solid, b) != null) {
                var at = m;
                at[axis] += std.math.sign(v[axis]) * @as(f32, engine.layout.tile_px) / 2;
                return at;
            }
        }
    }
    return null;
}

const t = std.testing;
const test_util = @import("../test_util.zig");

// mob 0 `dx` px right of the player on open ground, at 2000 hp
fn mob_ahead(g: *Game, dx: f32) void {
    g.solid = @splat(false);
    _ = test_util.mob_target(g, dx);
    g.mobs.hp[0] = 2000;
}

test "knocks: a mob thrown into another: both take the slam, at speed only" {
    for ([_]f32{ 6, 0.5 }, [_]bool{ true, false }) |speed, slams| {
        var g = Game.init_plain();
        mob_ahead(&g, 60);
        g.mobs.n = 2;
        g.mobs.kind[1] = g.mobs.kind[0];
        g.mobs.pos[1] = .{ g.mobs.pos[0][0], g.mobs.pos[0][1] - 20 };
        test_util.still(&g, 1);
        g.mobs.hp[1] = 2000;
        hurl(&g, 0, .{ 0, -1 }, speed, 70);
        for (0..20) |_| g.step(.empty);
        const want: u16 = if (slams) 2000 - 70 else 2000;
        try t.expectEqual(want, g.mobs.hp[0]);
        try t.expectEqual(want, g.mobs.hp[1]);
    }
}

test "knocks: a plain stagger push into a wall never slams" {
    var g = Game.init_plain();
    mob_ahead(&g, 18);
    g.player.weapon = .hedgecutter;
    test_util.wall_by(&g, .{ 1, 0 }, 1);
    g.step(test_util.press(.attack));
    for (0..40) |_| g.step(.empty);
    try t.expectEqual(2000 - combat.spec(.hedgecutter, .light1).damage, g.mobs.hp[0]);
    try t.expectEqual(0, g.knocks.flying.count());
}
