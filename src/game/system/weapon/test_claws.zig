//! tests: the werewolf's claws land, stay in, slow, and tear out at the fifth

const std = @import("std");
const recipe = @import("recipe");
const Game = @import("../../Game.zig");
const Status = @import("../../entity/Status.zig");
const fight_form_wolf_claws = @import("../../fight/form/wolf/claws.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// a foe `px` before him that takes a lot and does nothing
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .wolf;
    game.skilltree.set_blade_level(.claws, level);
    return game;
}

// a press and all of its move, the foe held still before him
fn strike(game: *Game, key: input_control.Action) void {
    const at = game.mobs.pos[0];
    game.step(test_util.press(key));
    for (0..80) |_| {
        game.mobs.pos[0] = at;
        if (game.player.mode != .attack) return;
        game.step(.empty);
    }
}

test "a claw stays in at every blow that goes in; the second level slows by one, the third two" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 20);
        strike(&game, .attack);
        try t.expectEqual(1, game.statuses.stacks(Status.Carrier.mob(0), .clawed));
        try t.expectEqual(level - 1, game.statuses.stacks(Status.Carrier.mob(0), .slow));
        try t.expectEqual(1, game.player.beast.how.count);
    }
}

test "the fifth tears all out by itself: one big hit, five claws in the air, back to none" {
    var game = facing(1, 20);
    _ = game.statuses.inflict(0, .clawed, 5, 4);
    strike(&game, .attack);
    const before = game.mobs.hp[0];
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(0, game.statuses.stacks(Status.Carrier.mob(0), .clawed));
    const torn = 1000 - @as(u32, game.mobs.hp[0]);
    try t.expect(torn >= fight_form_wolf_claws.torn_harm[0] and before >= game.mobs.hp[0]);
    var flying: usize = 0;
    for (&game.runs.claws.flung) |*claw| flying += @intFromBool(claw.age < 88);
    try t.expectEqual(5, flying);
}

test "a fall from upright takes a small one to its last sliver from the second level on" {
    for ([_]u2{ 1, 2 }, [_]bool{ false, true }) |level, broken| {
        var game = facing(level, 34);
        game.player.beast.how.count = fight_form_wolf_claws.upright;
        strike(&game, .heavy);
        try t.expect(game.mobs.hp[0] < 1000);
        try t.expectEqual(broken, game.mobs.hp[0] == 1);
        try t.expectEqual(0, game.player.beast.how.count);
    }
}

test "a blow taken costs him a step of his height" {
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.player.beast.how.count = 2;
    game.hurt_player(1, .{ 0, 0 });
    try t.expectEqual(1, game.player.beast.how.count);
}

test "the claws are heard: air before the blow, the hide, then the claw that stays, his rise" {
    var game = facing(1, 20);
    const heard = test_util.heard_over;
    game.step(test_util.press(.attack));
    const whole = heard(&game, .empty, 40);
    for ([_]recipe.Id{ .wolf_claws_swing1_1, .wolf_claws_stays1_1, .wolf_claws_rises1_1 }) |id| {
        try t.expectEqual(1, whole.get(id));
    }
    try t.expectEqual(1, whole.get(.wolf_claws_light1_1) + whole.get(.wolf_claws_light1_1_b));
    try t.expectEqual(0, whole.get(.claw) + whole.get(.rake) + whole.get(.wolf_roar));
    game.step(test_util.press(.heavy));
    try t.expectEqual(1, heard(&game, .empty, 40).get(.wolf_claws_fall2_1));
}
