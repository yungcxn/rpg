//! the moon sword's own: the mist its swings leave, the crescent its level 3 heavies shoot

const std = @import("std");
const fight_shots = @import("../fight/shots.zig");
const FxJuice = @import("../../fx/Juice.zig");
const Game = @import("../../Game.zig");
const FightScene = @import("../fight/Scene.zig");
const Shots = @import("../../entities/Shots.zig");
const Status = @import("../../entities/Status.zig");
const combat = @import("../../fight/combat.zig");
const particles = @import("../fx/particles.zig");

/// as a blow of the moon first comes out: its mist or its crescent, and its slam; every tick
/// each crescent in flight sheds its wake
pub fn step(scene: FightScene, blade: ?[4]f32) void {
    shed_wakes(scene);
    if (scene.player.fighter() != .moon or scene.blade_was_out) return;
    const box = blade orelse return;
    leave_mist(scene, box);
    slam(scene, box);
}

/// a level 3 heavy shoots the crescent from the middle of its reach (the user 2026-12-13: the
/// tip too far, the feet in the body), its mist trailing as its wake;
/// any other swing leaves a cloud of mist ahead of its reach, drifting the way it faced (level 1
/// a thin one)
pub fn leave_mist(scene: FightScene, reach: [4]f32) void {
    const dir = scene.player.dir.ahead();
    if (shoots_crescent(scene)) {
        // the reach is a ground box: a level crescent keeps its own height over the feet
        const level_y = scene.player.feet_middle()[1] - Shots.specs.get(.moon).up;
        const from: @Vector(2, f32) = .{
            reach[0] + reach[2] / 2,
            if (dir[1] == 0) level_y else reach[1] + reach[3] / 2,
        };
        const damage = combat.leveled(
            scene.player.spec().damage,
            scene.skilltree.blade_gain(.moon),
        );
        fight_shots.shoot(scene, .moon, .player, from, dir, damage);
        return;
    }

    const kind: Shots.Kind = if (scene.skilltree.blade_gain(.moon) == 0) .mist_thin else .mist;
    const up = Shots.specs.get(kind).up;
    const at = @Vector(2, f32){
        reach[0] + reach[2] / 2 + dir[0] * mist_out,
        reach[1] + reach[3] / 2 - up + dir[1] * mist_out,
    };
    scene.shots.spawn(kind, .player, at, dir, 0);
}

// the late heavy (a chain's finisher) shoots no crescent: not combat.is_heavy
fn shoots_crescent(scene: FightScene) bool {
    const heavy = switch (scene.player.move) {
        .heavy, .heavy2, .charged => true,
        else => false,
    };
    return heavy and scene.skilltree.blade_gain(.moon) >= 2;
}

// a crescent drops a wake cloud on its own path every few ticks, wholly behind its middle; the
// bodies it struck are struck for its wake too, so the wake slows only what the crescent missed
fn shed_wakes(scene: FightScene) void {
    const shots = scene.shots;
    const before = shots.n;
    for (0..before) |i| {
        if (shots.kind[i] != .moon or shots.age[i] % wake_every != 0) continue;
        const dir = shots.dir[i];
        const half_wake: @Vector(2, f32) = @splat(Shots.specs.get(.wake).along / 2);
        const at = shots.pos[i] - dir * half_wake;
        const struck = shots.struck[i];
        shots.spawn(.wake, .player, at, dir, 0);
        shots.struck[shots.n - 1] = struck;
    }
}

/// the cleave lands: the stone bites the ground ahead, clods fly, the screen jolts
pub fn slam(scene: FightScene, reach: [4]f32) void {
    if (scene.player.spec().motion != .cleave) return;
    const dir = scene.player.dir.ahead();
    const at = @Vector(2, f32){ reach[0] + reach[2] / 2, reach[1] + reach[3] / 2 };
    particles.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        at,
        std.math.atan2(dir[1], dir[0]),
        std.math.pi,
        6,
    );
    scene.parts.burst(.clod, at, 1, 6, 1.4, 1.4);
    scene.play_at(.slam, at[0]);
    const charged = scene.player.move == .charged;
    const jolt: u8 = if (charged) FxJuice.leap_shake_charged else FxJuice.leap_shake;
    scene.juice.shake = @max(scene.juice.shake, jolt);
}

// a swing's mist sits this far past the middle of its reach (q and a 2026-12-13: further out)
const mist_out = 6;
// ticks between two wake clouds of a flying crescent
const wake_every = 8;

const t = std.testing;
const test_util = @import("../test_util.zig");
const engine = @import("engine");

fn swing(game: *Game) void {
    game.step(test_util.press(.attack));
    for (0..90) |_| game.step(.empty);
}

fn slowed(game: *const Game) u3 {
    return game.statuses.stacks(Status.Carrier.mob(0), .slow);
}

test "moon: a level 1 swing leaves thin mist: one stack, once a swing, however long it hangs" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 22);
    game.player.weapon = .moon;
    game.step(test_util.press(.attack));
    var most: u3 = 0;
    var clouds: usize = 0;
    for (0..60) |_| {
        game.step(.empty);
        most = @max(most, slowed(&game));
        clouds += count(&game, .mist_thin);
    }
    try t.expect(clouds > 0);
    try t.expectEqual(@as(u3, 1), most);
}

test "moon: from level 2 the mist stacks twice, a swing each" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 22);
    game.player.weapon = .moon;
    game.skilltree.set_blade_level(.moon, 2);
    game.mobs.hp[0] = 1000;
    swing(&game);
    try t.expectEqual(@as(u3, 1), slowed(&game));
    swing(&game);
    try t.expectEqual(@as(u3, 2), slowed(&game));
}

test "moon: at level 3 the heavy shoots the crescent, a light does not" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 60);
    game.player.weapon = .moon;
    game.skilltree.set_blade_level(.moon, 3);
    var crescents: usize = 0;
    game.step(test_util.press(.attack));
    for (0..90) |_| {
        game.step(.empty);
        crescents += count(&game, .moon);
    }
    try t.expectEqual(@as(usize, 0), crescents);
    const hp = game.mobs.hp[0];
    game.step(test_util.press(.heavy));
    for (0..90) |_| {
        game.step(.empty);
        crescents += count(&game, .moon);
    }
    try t.expect(crescents > 0);
    try t.expect(game.mobs.hp[0] < hp);
    try t.expect(slowed(&game) > 0);
}

test "moon: the mist harms nothing, drifts forward slowing down and fades out" {
    var game = Game.init_plain();
    const mob_at = test_util.mob_target(&game, 22);
    const hp = game.mobs.hp[0];
    game.shots.spawn(.mist, .player, .{ mob_at[0] - 20, mob_at[1] }, .{ 1, 0 }, 9);
    const life = Shots.specs.get(.mist).speeds.len;
    var x = game.shots.pos[0][0];
    var step_before: f32 = std.math.inf(f32);
    for (0..life / 2) |_| {
        fight_shots.step(game.make_scene());
        const moved = game.shots.pos[0][0] - x;
        try t.expect(moved > 0 and moved <= step_before);
        step_before = moved;
        x = game.shots.pos[0][0];
    }
    for (0..life) |_| fight_shots.step(game.make_scene());
    try t.expectEqual(hp, game.mobs.hp[0]);
    try t.expectEqual(@as(u3, 2), Status.max_of(game.mobs.kind[0], .slow, 2));
    try t.expectEqual(@as(u3, 1), slowed(&game));
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

fn count(game: *const Game, kind: Shots.Kind) usize {
    var total: usize = 0;
    for (game.shots.kind[0..game.shots.n]) |shot_kind| total += @intFromBool(shot_kind == kind);
    return total;
}

test "moon: the crescent heavy leaves no swing mist; its wake slows only what it missed" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 100);
    game.solid = @splat(false);
    game.progress.gone = .full;
    game.mobs.hp[0] = 1000;
    game.player.weapon = .moon;
    game.skilltree.set_blade_level(.moon, 3);
    game.step(test_util.press(.heavy));
    var wakes: usize = 0;
    var most: u3 = 0;
    for (0..150) |_| {
        game.step(.empty);
        try t.expectEqual(@as(usize, 0), count(&game, .mist) + count(&game, .mist_thin));
        wakes = @max(wakes, count(&game, .wake));
        most = @max(most, slowed(&game));
    }
    try t.expect(wakes >= 4);
    try t.expectEqual(@as(u3, 1), most);
}

test "moon: a mob stepping into a crescent's wake is slowed" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 60);
    const home = game.mobs.pos[0];
    game.mobs.pos[0] = .{ home[0], home[1] + 200 };
    game.player.weapon = .moon;
    game.skilltree.set_blade_level(.moon, 3);
    game.step(test_util.press(.heavy));
    for (0..90) |_| game.step(.empty);
    try t.expect(count(&game, .wake) > 0);
    try t.expectEqual(@as(u3, 0), slowed(&game));

    game.mobs.pos[0] = home;
    game.step(.empty);
    try t.expectEqual(@as(u3, 1), slowed(&game));
}

test "moon: the crescent leaves from the middle of the swing, past the body, every facing" {
    for ([_]engine.Strip.Dir{ .right, .left, .down, .up }) |facing| {
        var game = Game.init_plain();
        game.solid = @splat(false);
        game.progress.gone = .full;
        game.mobs.n = 0;
        game.player.weapon = .moon;
        game.skilltree.set_blade_level(.moon, 3);
        game.player.dir = facing;
        game.step(test_util.press(.heavy));
        while (count(&game, .moon) == 0) game.step(.empty);
        // the body stands 16 px wide and 32 tall over the feet; the crescent's middle leaves it
        // (going up it leaves from behind the head), and stays within the swing's reach
        const out = game.shots.pos[0] - game.player.feet_middle();
        const past: f32 = switch (facing) {
            .right => out[0] - 8,
            .left => -out[0] - 8,
            .down => out[1],
            .up => -out[1] - 16,
        };
        try t.expect(past > 8 and past < 22);
    }
}
