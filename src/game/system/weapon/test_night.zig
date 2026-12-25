//! tests: the werewolf's night is laid, blinds, hides him, closes on who stands in it, is gathered

const std = @import("std");
const recipe = @import("recipe");
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const fight_form_wolf_night = @import("../../fight/form/wolf/night.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// a foe `px` before him that takes a lot
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .wolf;
    game.player.beast.held.set = .night;
    game.player.beast.held.levels.set(.night, 1);
    game.skilltree.set_blade_level(.night, level);
    return game;
}

fn run(game: *Game, key: input_control.Action, ticks: usize) void {
    const at = game.mobs.pos[0];
    game.step(test_util.press(key));
    for (0..ticks) |_| {
        game.mobs.pos[0] = at;
        game.step(.empty);
    }
}

fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    for (0..ticks) |_| game.step(test_util.press(key));
}

fn blots(game: *const Game) usize {
    var count: usize = 0;
    for (&game.runs.night.blots) |*blot| count += @intFromBool(blot.live());
    return count;
}

test "a light lays three blots before him, who stands in them is blind until they are gone" {
    var game = facing(1, 28);
    run(&game, .attack, 30);
    try t.expectEqual(3, blots(&game));
    try t.expect(game.mobs.hp[0] < 1000);
    try t.expect(game.runs.night.blinds.gropes(0) != null);
    try t.expect(game.runs.night.dims(&game.mobs, 0));
    try t.expect(!game.player.beast.dark);
    try t.expectEqual(null, game.runs.night.blinds.hides);
}

test "standing in his night he is dark and every foe has lost him" {
    var game = facing(2, 120);
    run(&game, .attack, 40);
    try t.expectEqual(null, game.runs.night.blinds.gropes(0));
    game.runs.night.blots[0].at = fixed.to_float(game.player.feet_middle());
    game.step(.empty);
    try t.expect(game.player.beast.dark);
    try t.expect(game.runs.night.blinds.gropes(0) != null);
}

test "the tap closes the night over a small one and uses it up; without night: nothing" {
    var game = facing(1, 28);
    run(&game, .heavy, 80);
    try t.expectEqual(0, blots(&game));
    try t.expectEqual(1000, game.mobs.hp[0]);
    run(&game, .attack, 40);
    run(&game, .heavy, 80);
    try t.expectEqual(1, game.mobs.hp[0]);
    try t.expectEqual(0, blots(&game));
}

test "held the night comes to him stage by stage and brings the foe, the throw spends it" {
    var game = facing(3, 90);
    run(&game, .attack, 40);
    for (game.runs.night.blots[0..3]) |*blot| blot.at = fixed.to_float(game.mobs.middle(0));
    const long = fight_form_wolf_night.called_at + fight_form_wolf_night.opens(2) +
        3 * fight_form_wolf_night.stage_ticks + 4;
    hold(&game, .heavy, long);
    try t.expectEqual(fight_form_wolf_night.gathers, game.player.move);
    try t.expectEqual(3, game.player.beast.how.count);
    // before his arms, a small one all the way
    try t.expect(fixed.len(game.mobs.middle(0) - game.player.feet_middle()) < 50 * fixed.one);
    // what it spilled lies a moment
    for (0..90) |_| game.step(.empty);
    try t.expectEqual(0, game.player.beast.how.count);
    try t.expectEqual(0, blots(&game));
}

test "held light he drags the night behind him" {
    var game = facing(1, 200);
    const from = game.player.feet_middle();
    hold(&game, .attack, 60);
    try t.expectEqual(fight_form_wolf_night.drags, game.player.move);
    try t.expect(blots(&game) >= 4);
    try t.expect(@reduce(.Add, @abs(game.player.feet_middle() - from)) > 60 * fixed.one);
}

test "by night a blow is a quarter quicker, no step is" {
    var ticks: [2]usize = undefined;
    for ([_]f32{ 12, 0 }, &ticks) |hour, *count| {
        var game = facing(1, 200);
        game.counters.set_hour(hour);
        game.step(test_util.press(.attack));
        count.* = 0;
        while (game.player.mode == .attack) : (count.* += 1) game.step(.empty);
    }
    try t.expect(ticks[1] * 5 <= ticks[0] * 4 + 5 and ticks[1] < ticks[0]);
}

test "the night is heard: the air, the frost where it lands, the claws stand up and close" {
    var game = facing(1, 28);
    game.step(test_util.press(.attack));
    const light = test_util.heard_over(&game, .empty, 40);
    try t.expectEqual(1, light.get(.wolf_night_swing_1));
    try t.expectEqual(1, light.get(.wolf_night_rakes1_1));
    game.step(test_util.press(.heavy));
    const tap = test_util.heard_over(&game, .empty, 60);
    for ([_]recipe.Id{ .wolf_night_stands_1, .wolf_night_closes_1 }) |id| {
        try t.expectEqual(1, tap.get(id));
    }
}
