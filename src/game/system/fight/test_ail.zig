//! tests: slow, burn and poison on the player, agility on a mob, over the whole game's ticks

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Status = @import("../../entity/Status.zig");
const game_fight_status = @import("../../fight/status.zig");
const hp = @import("../../fight/hp.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const lasting = 60_000;

fn alone(kind: game_fight_status.Kind, stacks: usize) Game {
    var game = Game.init_plain();
    game.mobs.n = 0;
    test_util.feet_at(&game, test_util.ground_run(&game, .{ .surface = .grass }, 8));
    const max = Status.rules.get(kind).max;
    for (0..stacks) |_| game.statuses.add(.player, kind, lasting, max);
    return game;
}

test "slowed the player walks three quarters of his pace, then half, an even beat" {
    var went: [3]i32 = undefined;
    for (&went, 0..) |*far, stacks| {
        var game = alone(.slow, stacks);
        const from = game.player.pos[0];
        for (0..40) |_| game.step(.initOne(.right));
        far.* = game.player.pos[0] - from;
    }
    try t.expect(went[0] > 0);
    try t.expect(@abs(went[1] * 4 - went[0] * 3) <= fixed.one * 4);
    try t.expect(@abs(went[2] * 2 - went[0]) <= fixed.one * 4);
}

// ticks from the press until he stands free again
fn ticks_of(game: *Game, action: input_control.Action) usize {
    game.step(test_util.press(action));
    var ticks: usize = 1;
    while (game.player.mode == .attack or game.player.mode == .roll) : (ticks += 1) {
        game.step(.empty);
    }
    return ticks;
}

test "slowed the player's cut takes a third longer, his roll as long as ever" {
    var plain = alone(.slow, 0);
    var slowed = alone(.slow, 1);
    const cut = ticks_of(&plain, .attack);
    const slow_cut = ticks_of(&slowed, .attack);
    try t.expect(cut > 10);
    try t.expect(slow_cut * 3 >= cut * 4 - 6 and slow_cut * 3 <= cut * 4 + 6);
    plain = alone(.slow, 0);
    slowed = alone(.slow, 1);
    try t.expectEqual(ticks_of(&plain, .roll), ticks_of(&slowed, .roll));
}

test "a slowed cut lands once and swings once, however many ticks it stands still" {
    var hurt_by: [2]u16 = undefined;
    var swung: [2]u16 = undefined;
    for (&hurt_by, &swung, 0..) |*lost, *swings, stacks| {
        var game = Game.init_plain();
        _ = test_util.mob_target(&game, 20);
        test_util.still(&game, 0);
        game.player.dir = .right;
        for (0..stacks) |_| game.statuses.add(.player, .slow, lasting, 2);
        const before = game.mobs.hp[0];
        swings.* = 0;
        for (0..60) |tick| {
            game.step(if (tick == 0) test_util.press(.attack) else .empty);
            swings.* += @intFromBool(game.player.events.started != null);
        }
        lost.* = before - game.mobs.hp[0];
    }
    try t.expect(hurt_by[0] > 0);
    try t.expectEqual(hurt_by[0], hurt_by[1]);
    try t.expectEqual(swung[0], swung[1]);
}

test "a burn stack costs the player a half heart over its time, with no push or cool down" {
    var game = alone(.burn, 0);
    const ticks = Status.rules.get(.burn).ticks;
    game.statuses.add(.player, .burn, ticks, 3);
    const before = game.vitals.health;
    for (0..ticks + 10) |_| {
        game.step(.empty);
        try t.expectEqual(0, game.vitals.hurt_cool);
    }
    const lost = before - game.vitals.health;
    try t.expect(lost >= hp.half_heart - 1 and lost <= hp.half_heart);
}

test "poison spares the player who stands still and drains him as he walks" {
    var game = alone(.poison, 3);
    const before = game.vitals.health;
    for (0..60) |_| game.step(.empty);
    try t.expectEqual(before, game.vitals.health);
    for (0..60) |_| game.step(.initOne(.right));
    try t.expect(game.vitals.health < before);
}

test "burnt to nothing the player falls and stands again without the burn" {
    var game = alone(.burn, 3);
    game.vitals.health = 1;
    for (0..30) |_| game.step(.empty);
    try t.expectEqual(game.skilltree.max_health, game.vitals.health);
    try t.expectEqual(0, game.statuses.stacks(.player, .burn));
}

test "an agile mob's wind up runs out sooner by its stacks" {
    var ticks: [2]usize = undefined;
    for (&ticks, [_]usize{ 0, 3 }) |*out, stacks| {
        var game = Game.init_plain();
        _ = test_util.mob_target(&game, 24);
        game.mobs.state[0] = .windup;
        game.mobs.timer[0] = 28;
        for (0..stacks) |_| game.statuses.add(.mob(0), .agility, lasting, 3);
        out.* = 0;
        while (game.mobs.state[0] == .windup) : (out.* += 1) game.step(.empty);
    }
    try t.expectEqual(28, ticks[0]);
    try t.expectEqual(16, ticks[1]);
}
