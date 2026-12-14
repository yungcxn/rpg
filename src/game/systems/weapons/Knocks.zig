//! knock slams (kb/design/weapons.txt): a mob a knock hurls into a wall, rock or mob is slammed

const std = @import("std");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entities/Mobs.zig");
const grid = @import("../../world/overworld/grid.zig");
const Game = @import("../../Game.zig");
const FightScene = @import("../fight/Scene.zig");
const hits = @import("../fight/hits.zig");
const mob_turn = @import("../fight/mob_turn.zig");
const Boulderhead = @import("Boulderhead.zig");
const engine = @import("engine");
const mob_types = @import("../../entities/mobs/types.zig");
const fight_hp = @import("../../fight/hp.zig");

const Knocks = @This();

// px a tick a hurled mob must still fly at for what it meets to slam it
const slam_speed = 1.0;

// the mobs in flight and the hp the slam each one meets takes
flying: Mobs.Set = .empty,
harm: [mob_types.max]u16 = @splat(0),

/// mob i struck from `from` by the player's move `s`: its knock hurls it straight away from
/// the blow, or along Boulderhead's pendulum swing
pub fn struck(
    self: *Knocks,
    scene: FightScene,
    i: usize,
    spec: combat.Spec,
    from: @Vector(2, f32),
) void {
    if (spec.knock == 0) return;
    self.hurl(scene, i, Boulderhead.knock_way(scene, i, from), spec.knock, slam_harm(spec.damage));
}

/// mob i thrown along the unit `way` at `speed` px a tick; what it meets in flight takes
/// `harm`
pub fn hurl(
    self: *Knocks,
    scene: FightScene,
    i: usize,
    way: @Vector(2, f32),
    speed: f32,
    harm: u16,
) void {
    if (!scene.mobs.hurl(i, .{ way[0] * speed, way[1] * speed })) return;
    self.flying.set(i);
    self.harm[i] = harm;
}

// a slam takes half the blow's own hp, at least a half heart
pub fn slam_harm(damage: u16) u16 {
    return @max(fight_hp.half_heart, (damage + 1) / 2);
}

/// before the mobs move: one flying into another mob this tick slams both, one flying
/// into a wall or rock slams itself and bounces off; a slowed or fallen one lands
pub fn step(self: *Knocks, scene: FightScene) void {
    const mobs = scene.mobs;
    var left = self.flying.iterator(.{});
    while (left.next()) |i| {
        const velocity = mobs.aim[i];
        if (!in_flight(mobs, i) or engine.vecmath.len(velocity) < slam_speed) {
            self.flying.unset(i);
            continue;
        }
        if (into_mob(mobs, i)) |j| {
            self.flying.unset(i);
            const at = mobs.middle(i);
            hits.mob_blow(scene, j, self.harm[i], at, 0);
            hits.mob_blow(scene, i, self.harm[i], mobs.middle(j), 0);
            mob_turn.bumped(scene, i, false);
            scene.play_at(.mob_clash, at[0]);
        } else if (into_wall(scene, i)) |wall| {
            self.flying.unset(i);
            hits.mob_blow(scene, i, self.harm[i], wall, 0);
            mob_turn.bumped(scene, i, false);
            scene.play_at(.wall_slam, wall[0]);
        }
    }
}

fn in_flight(mobs: *const Mobs, i: usize) bool {
    if (!mobs.alive(i)) return false;
    return switch (mobs.state[i]) {
        .stagger, .open, .flipped => true,
        else => false,
    };
}

// the first other live mob mob i's body meets on this tick's flight
fn into_mob(mobs: *const Mobs, i: usize) ?usize {
    const velocity = mobs.aim[i];
    const body = mobs.body_of(i);
    const next = [4]f32{ body[0] + velocity[0], body[1] + velocity[1], body[2], body[3] };
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        if (engine.vecmath.overlaps(body, mobs.body_of(j))) continue;
        if (engine.vecmath.overlaps(next, mobs.body_of(j))) return j;
    }
    return null;
}

// where mob i's base meets a wall or rock on this tick's flight, on either axis
fn into_wall(scene: FightScene, i: usize) ?@Vector(2, f32) {
    const mobs = scene.mobs;
    const velocity = mobs.aim[i];
    const middle = mobs.middle(i);
    inline for (0..2) |axis| {
        if (@abs(velocity[axis]) >= slam_speed) {
            var base = mobs.base_of(i);
            base[axis] += velocity[axis];
            if (grid.Tiles.first_solid_in(scene.solid, base) != null) {
                var at = middle;
                at[axis] += std.math.sign(velocity[axis]) * @as(f32, engine.layout.tile_px) / 2;
                return at;
            }
        }
    }
    return null;
}

const t = std.testing;
const test_util = @import("../test_util.zig");

// mob 0 `dx` px right of the player on open ground, at 2000 hp
fn mob_ahead(game: *Game, dx: f32) void {
    game.solid = @splat(false);
    _ = test_util.mob_target(game, dx);
    game.mobs.hp[0] = 2000;
}

test "knocks: a mob thrown into another: both take the slam, at speed only" {
    for ([_]f32{ 6, 0.5 }, [_]bool{ true, false }) |speed, slams| {
        var game = Game.init_plain();
        mob_ahead(&game, 60);
        game.mobs.n = 2;
        game.mobs.kind[1] = game.mobs.kind[0];
        game.mobs.pos[1] = .{ game.mobs.pos[0][0], game.mobs.pos[0][1] - 20 };
        test_util.still(&game, 1);
        game.mobs.hp[1] = 2000;
        game.runs.knocks.hurl(game.make_scene(), 0, .{ 0, -1 }, speed, 70);
        for (0..20) |_| game.step(.empty);
        const want: u16 = if (slams) 2000 - 70 else 2000;
        try t.expectEqual(want, game.mobs.hp[0]);
        try t.expectEqual(want, game.mobs.hp[1]);
    }
}

test "knocks: a plain stagger push into a wall never slams" {
    var game = Game.init_plain();
    mob_ahead(&game, 18);
    game.player.weapon = .hedgecutter;
    test_util.wall_by(&game, .{ 1, 0 }, 1);
    game.step(test_util.press(.attack));
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(2000 - combat.spec(.hedgecutter, .light1).damage, game.mobs.hp[0]);
    try t.expectEqual(0, game.runs.knocks.flying.count());
}
