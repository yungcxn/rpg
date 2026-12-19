//! tests: Ebur: arrows, fan, volley, drawn walk, back step, piercing, perfect release, slowness

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Ebur = @import("Ebur.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const fight_weapon_ebur = @import("../../fight/weapon/ebur.zig");
const test_util = @import("../test_util.zig");
const EntityShots = @import("../../entity/Shots.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");

const t = std.testing;
const tile = engine_shader_layout.tile_px;

fn bow_game(dx: f32, level: u2) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, dx);
    game.mobs.hp[0] = 1000;
    game.solid = @splat(false);
    game.player.weapon = .ebur;
    game.skilltree.set_blade_level(.ebur, level);
    return game;
}

// steps until an arrow flies, at most a second
fn until_shot(game: *Game) !void {
    for (0..60) |_| {
        if (game.shots.n > 0) return;
        game.step(.empty);
    }
    return error.NoArrow;
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

fn taken(game: *const Game) u16 {
    return 1000 - game.mobs.hp[0];
}

fn slowed(game: *const Game) u3 {
    return game.statuses.stacks(.mob(0), .slow);
}

test "ebur: a light looses one arrow that strikes a far mob for the move's damage" {
    var game = bow_game(7 * tile, 1);
    game.step(test_util.press(.attack));
    try until_shot(&game);
    try t.expectEqual(@as(u8, 1), game.shots.n);
    try t.expectEqual(EntityShots.Kind.arrow, game.shots.kind[0]);
    run(&game, 40);
    try t.expectEqual(fight_class.spec(.ebur, .light1).damage, taken(&game));
}

// px an arrow of `move` flies before it is spent, nothing in its way
fn flown(level: u2, move: fight_combat.Move) !f32 {
    var game = bow_game(-4 * tile, level);
    run(&game, 2);
    game.step(test_util.press(if (move == .heavy) .heavy else .attack));
    try until_shot(&game);
    const from = game.shots.pos[0][0];
    var last = from;
    while (game.shots.n > 0) {
        last = game.shots.pos[0][0];
        game.step(.empty);
    }
    return engine_fixed.float_of(last - from);
}

test "ebur: an arrow reaches about its range, a tile further each level" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        const reach = try flown(level, .light1);
        const range = fight_weapon_ebur.range + tile * @as(f32, @floatFromInt(level - 1));
        try t.expect(reach <= range and reach >= range - 2 * EntityShots.arrow_speed);
    }
}

// arrows the move looses at once (a fan after the first two lights)
fn loosed(level: u2, move: fight_combat.Move) !u8 {
    const game = try loose(level, move);
    return game.shots.n;
}

// the game once `move` has loosed its arrows facing right, no mob ahead
fn loose(level: u2, move: fight_combat.Move) !Game {
    var game = bow_game(-4 * tile, level);
    run(&game, 2);
    const key = test_util.press(if (move == .heavy) .heavy else .attack);
    const presses: usize = if (move == .light3) 3 else 1;
    for (0..presses) |_| {
        const player = &game.player;
        while (player.mode == .attack and player.mode_ticks < player.spec().chain_from)
            game.step(.empty);
        game.shots.n = 0;
        game.step(key);
    }
    try until_shot(&game);
    return game;
}

test "ebur: the fan looses 3 arrows and the volley 5; each level two more" {
    for ([_]u2{ 1, 2, 3 }, [_]u8{ 3, 5, 7 }, [_]u8{ 5, 7, 9 }) |level, fan, volley| {
        try t.expectEqual(fan, try loosed(level, .light3));
        try t.expectEqual(volley, try loosed(level, .heavy));
    }
}

test "ebur: a volley's arrows fan evenly across its sweep, the middle one straight ahead" {
    const game = try loose(1, .heavy);
    const count = game.shots.n;
    const ways = game.shots.dir[0..count];
    try t.expectEqual(engine_fixed.Vec{ engine_fixed.one, 0 }, ways[count / 2]);
    for (ways, 0..) |way, k| {
        try t.expectEqual(way[0], ways[count - 1 - k][0]);
        try t.expectEqual(way[1], -ways[count - 1 - k][1]);
        if (k > 0) try t.expect(way[1] > ways[k - 1][1]);
    }
    const spec = fight_class.spec(.ebur, .heavy);
    const edge = engine_fixed.to_float(ways[count - 1]);
    const spread = @as(f32, @floatFromInt(spec.sweep)) / 2 / @as(f32, @floatFromInt(spec.reach));
    try t.expectApproxEqAbs(spread, edge[1] / edge[0], 1.0 / 64.0);
}

test "ebur: the held light keeps the draw, walking slowly facing ahead; let go it looses" {
    var game = bow_game(-4 * tile, 1);
    var held = test_util.press(.attack);
    game.step(held);
    for (0..60) |_| if (game.player.move != .flurry) game.step(held);
    game.shots.n = 0;
    const from = game.player.feet_middle();
    held.insert(.down);
    for (0..60) |_| game.step(held);
    try t.expectEqual(fight_combat.Move.flurry, game.player.move);
    try t.expectEqual(.right, game.player.dir);
    try t.expectEqual(@as(u8, 0), game.shots.n);
    const walked = game.player.feet_middle()[1] - from[1];
    const most = 60 * fight_class.spec(.ebur, .flurry).niche.walk + engine_fixed.one;
    try t.expect(walked > engine_fixed.sub(10) and walked <= most);
    game.step(.empty);
    try t.expectEqual(fight_combat.Move.light2, game.player.move);
    game.shots.n = 0;
    try until_shot(&game);
}

test "ebur: the second heavy steps a tile back as it shoots" {
    var game = bow_game(-4 * tile, 1);
    game.step(test_util.press(.heavy));
    while (game.player.mode_ticks < game.player.spec().chain_from) game.step(.empty);
    game.step(test_util.press(.heavy));
    try t.expectEqual(fight_combat.Move.heavy2, game.player.move);
    const from = engine_fixed.to_float(game.player.feet_middle())[0];
    while (game.player.mode == .attack) game.step(.empty);
    try t.expectApproxEqAbs(from - tile, engine_fixed.to_float(game.player.feet_middle())[0], 2);
}

// the piercing shot let go after `draw` ticks of the held heavy at two mobs in a row
fn pierce(draw: u32, level: u2) Game {
    var game = bow_game(4 * tile, level);
    game.mobs.n = 2;
    game.mobs.pos[1] = game.mobs.pos[0] + engine_fixed.from_floats(.{ 3 * tile, 0 });
    test_util.still(&game, 1);
    game.mobs.hp[1] = 1000;
    const held = test_util.press(.heavy);
    for (0..draw) |_| game.step(held);
    while (game.player.move == .charge) game.step(.empty);
    return game;
}

test "ebur: the piercing shot strikes every mob on its line" {
    var game = pierce(fight_combat.charge_full + Ebur.perfect_ticks + 4, 1);
    try t.expectEqual(fight_combat.Move.charged, game.player.move);
    run(&game, 40);
    const damage = fight_class.spec(.ebur, .charged).damage;
    try t.expectEqual(damage, taken(&game));
    try t.expectEqual(damage, 1000 - game.mobs.hp[1]);
}

test "ebur: let go in the flash at full draw, the piercing shot strikes double and holds" {
    var game = pierce(fight_combat.charge_full + 2, 1);
    try t.expectEqual(fight_combat.Move.charged, game.player.move);
    try t.expect(game.juice.hit_stop > 0);
    run(&game, 60);
    const damage = fight_class.spec(.ebur, .charged).damage;
    try t.expectEqual(Ebur.perfect_damage * damage, taken(&game));
}

test "ebur: slowness: none at level 1, the volley and the piercing shot at 2, every arrow at 3" {
    const cases = [_]struct { level: u2, move: fight_combat.Move, slows: bool }{
        .{ .level = 1, .move = .heavy, .slows = false },
        .{ .level = 1, .move = .charged, .slows = false },
        .{ .level = 2, .move = .light1, .slows = false },
        .{ .level = 2, .move = .heavy, .slows = true },
        .{ .level = 2, .move = .charged, .slows = true },
        .{ .level = 3, .move = .light1, .slows = true },
    };
    for (cases) |case| {
        const kind = Ebur.arrow_of(case.move, case.level - 1);
        try t.expectEqual(case.slows, EntityShots.specs.get(kind).status != null);
    }
    var game = bow_game(3 * tile, 1);
    game.step(test_util.press(.heavy));
    run(&game, 30);
    try t.expect(taken(&game) > 0);
    try t.expectEqual(@as(u3, 0), slowed(&game));
    game.skilltree.set_blade_level(.ebur, 3);
    run(&game, 30);
    game.step(test_util.press(.attack));
    run(&game, 30);
    try t.expectEqual(@as(u3, 1), slowed(&game));
}
