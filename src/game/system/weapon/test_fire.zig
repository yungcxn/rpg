//! tests: the fire scroll: fireballs, the held bomb, the fire circle

const engine_fixed = @import("engine:fixed.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const EntityShots = @import("../../entity/Shots.zig");
const EntityStatus = @import("../../entity/Status.zig");
const Scene = @import("../Scene.zig");
const Game = @import("../../Game.zig");
const entity_mob = @import("../../entity/mob.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const Fire = @import("Fire.zig");
const fight_burn = @import("../fight/burn.zig");
const std = @import("std");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");

const t = std.testing;

// the fire scroll in hand, a mob `dx` px to the right, mana full
fn scroll_at(dx: f32, kind: entity_mob.Kind) Game {
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{kind});
    _ = test_util.mob_target(&game, dx);
    game.mobs.hp[0] = 1000;
    game.player.weapon = .fire;
    game.vitals.mana = @floatFromInt(game.skilltree.vessel);
    return game;
}

fn burn_of(game: *const Game) u3 {
    return game.statuses.stacks(EntityStatus.Carrier.mob(0), .burn);
}

fn count(scene: Scene, kind: EntityShots.Kind) usize {
    var total: usize = 0;
    for (scene.shots.kind[0..scene.shots.n]) |shot_kind| total += @intFromBool(shot_kind == kind);
    return total;
}

test "fire: a tap throws two small fireballs at once; they set what they hit burning" {
    var game = scroll_at(30, .grazer);
    game.step(test_util.press(.attack));
    var most: usize = 0;
    for (0..60) |_| {
        game.step(.empty);
        most = @max(most, count(game.make_scene(), .fire_ball));
    }
    try t.expectEqual(2, most);
    try t.expect(burn_of(&game) >= 1);
    try t.expect(game.mobs.hp[0] < 1000);
}

// the attack key held `held` ticks from its press, then let go, then 120 ticks: what came out
fn attack_held(game: *Game, held: usize) struct { bomb: bool, balls: bool } {
    const hold = test_util.press(.attack);
    var bomb = false;
    var balls = false;
    game.step(hold);
    for (0..held) |_| {
        game.step(hold);
        balls = balls or count(game.make_scene(), .fire_ball) > 0;
    }
    for (0..120) |_| {
        game.step(.empty);
        bomb = bomb or game.sounds.contains(.inferno_throw);
        balls = balls or count(game.make_scene(), .fire_ball) > 0;
    }
    return .{ .bomb = bomb, .balls = balls };
}

test "fire: the bomb pays its own price as it goes; under it the charge never starts" {
    const price = fight_class.spec(.fire, .charged).mana;
    var game = scroll_at(30, .grazer);
    game.vitals.mana = price + 5;
    const full = attack_held(&game, fight_combat.charge_full + 4);
    try t.expect(full.bomb);
    try t.expect(!full.balls);
    try t.expect(game.vitals.mana < price);
    var poor = scroll_at(30, .grazer);
    poor.vitals.mana = price - 5;
    const short = attack_held(&poor, fight_combat.charge_full + 4);
    try t.expect(short.balls and !short.bomb);
}

test "fire: held past a full charge the attack throws the bomb; it bursts, two burn stacks" {
    var game = scroll_at(30, .grazer);
    const out = attack_held(&game, fight_combat.charge_full + 4);
    try t.expect(out.bomb and !out.balls);
    try t.expectEqual(fight_burn.bomb_stacks, burn_of(&game));
    var early = scroll_at(30, .grazer);
    const short = attack_held(&early, 4);
    try t.expect(short.balls and !short.bomb);
    var half = scroll_at(30, .grazer);
    const mid = attack_held(&half, (fight_combat.charge_min + fight_combat.charge_full) / 2);
    try t.expect(mid.balls);
    try t.expect(!mid.bomb);
    try t.expect(!half.runs.fire.on);
}

test "fire: the heavy lights the ring; it draws mana, catches a mob in it, goes out" {
    var game = scroll_at(24, .grazer);
    game.step(test_util.press(.heavy));
    for (0..30) |_| game.step(.empty);
    try t.expect(game.runs.fire.on);
    const before = game.vitals.mana;
    for (0..60) |_| game.step(.empty);
    try t.expect(game.vitals.mana < before);
    try t.expect(burn_of(&game) >= 1 and game.mobs.hp[0] < 1000);
    game.step(test_util.press(.heavy));
    for (0..30) |_| game.step(.empty);
    try t.expect(!game.runs.fire.on);
    game.step(test_util.press(.heavy));
    for (0..30) |_| game.step(.empty);
    game.vitals.mana = 0.01;
    game.step(.empty);
    try t.expect(!game.runs.fire.on);
}

test "fire: the lit ring spares a mob far across the map, its squares in range" {
    var game = scroll_at(4000, .grazer);
    game.step(test_util.press(.heavy));
    for (0..90) |_| game.step(.empty);
    try t.expect(game.runs.fire.on and game.mobs.hp[0] == 1000);
}

test "fire: the ring catches the dummy standing in it, then not again for a while" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.player.weapon = .fire;
    game.vitals.mana = @floatFromInt(game.skilltree.vessel);
    const dummy = engine_fixed.to_float(EntityDummy.feet(overworld.baked.dummy));
    test_util.feet_at(&game, dummy - @Vector(2, f32){ Fire.circle_px, 0 });
    game.runs.fire.on = true;
    game.runs.fire.step(test_util.context(&game), null);
    try t.expectEqual(@as(u32, 1), game.dummy.hits);
    game.runs.fire.step(test_util.context(&game), null);
    try t.expectEqual(@as(u32, 1), game.dummy.hits);
}

test "fire: the bomb's blast spares what stands outside it; a banger never burns" {
    var far = scroll_at(30, .grazer);
    const outside = engine_fixed.Vec{ fight_burn.bomb_radius + engine_fixed.sub(4), 0 };
    fight_burn.blast(far.make_scene(), far.mobs.middle(0) + outside, 4);
    try t.expectEqual(0, burn_of(&far));
    try t.expectEqual(@as(u16, 1000), far.mobs.hp[0]);
    var boiler = scroll_at(30, .banger);
    fight_burn.blast(boiler.make_scene(), boiler.mobs.middle(0), 4);
    try t.expectEqual(0, burn_of(&boiler));
}

test "fire: the bomb flies slow, fast, slow, on a low arc; the balls hop along the ground" {
    const speeds = EntityShots.specs.get(.inferno).speeds;
    try t.expect(speeds[0] < speeds[speeds.len / 2]);
    try t.expect(speeds[speeds.len - 1] < speeds[speeds.len / 2]);
    const top = EntityShots.lob(@intCast(speeds.len / 2), speeds.len);
    try t.expect(top > 8 and top < 14);
    const life = EntityShots.specs.get(.fire_ball).speeds.len;
    try t.expectEqual(@as(f32, 0), EntityShots.hop(EntityShots.hop_ticks, life));
    try t.expect(EntityShots.hop(EntityShots.hop_ticks / 2, life) > 4);
}
