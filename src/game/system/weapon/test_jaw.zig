//! tests: the werewolf's iron jaw winds on what it bites, throws him a notch at a time, bursts

const std = @import("std");
const recipe = @import("recipe");
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const fight_form_wolf_jaw = @import("../../fight/form/wolf/jaw.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// a foe `px` before him that takes a lot
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .wolf;
    game.player.beast.held.set = .jaw;
    game.player.beast.held.levels.set(.jaw, 1);
    game.skilltree.set_blade_level(.jaw, level);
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

fn gone(game: *const Game, from: @Vector(2, i32)) u32 {
    return @reduce(.Add, @abs(game.player.feet_middle() - from));
}

test "a bite that lands winds a notch, one in the air none; a dash leaves it wound" {
    var game = facing(1, 26);
    run(&game, .attack, 44);
    try t.expectEqual(1, game.player.beast.how.count);
    game.player.beast.drops();
    game.player.beast.struck();
    try t.expectEqual(1, game.player.beast.how.count);
    var far = facing(1, 200);
    run(&far, .attack, 44);
    try t.expectEqual(0, far.player.beast.how.count);
}

test "held light throws him a notch at a time through who stands in his way, then he stands" {
    var game = facing(2, 60);
    game.player.beast.how.count = 2;
    const from = game.player.feet_middle();
    const hp = game.mobs.hp[0];
    // a hit stop or two among them
    var ticks: usize = 0;
    while (game.player.move != fight_form_wolf_jaw.stops) : (ticks += 1) {
        try t.expect(ticks < 90);
        hold(&game, .attack, 1);
    }
    try t.expectEqual(0, game.player.beast.how.count);
    try t.expect(gone(&game, from) > 80 * fixed.one);
    try t.expect(game.mobs.hp[0] < hp);
}

test "let go in the air he comes down first; with nothing wound the held key is a plain light" {
    var game = facing(1, 200);
    game.player.beast.how.count = 2;
    hold(&game, .attack, 22);
    try t.expectEqual(fight_form_wolf_jaw.offs, game.player.move);
    for (0..10) |_| game.step(.empty);
    try t.expectEqual(fight_form_wolf_jaw.offs, game.player.move);
    for (0..10) |_| game.step(.empty);
    try t.expectEqual(fight_form_wolf_jaw.stops, game.player.move);
    try t.expectEqual(1, game.player.beast.how.count);
    var none = facing(1, 200);
    hold(&none, .attack, 24);
    try t.expectEqual(.light1, none.player.move);
}

test "the leap spends every notch and breaks a small one from the second level" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 80);
        game.player.beast.how.count = 2;
        run(&game, .heavy, 60);
        try t.expectEqual(0, game.player.beast.how.count);
        try t.expectEqual(level > 1, game.mobs.hp[0] == 1);
        try t.expect(game.mobs.hp[0] < 1000);
    }
}

test "held heavy winds it in the ground to the level's most, let go he leaps with all of it" {
    var game = facing(3, 200);
    hold(&game, .heavy, 90);
    try t.expectEqual(fight_form_wolf_jaw.digs, game.player.move);
    try t.expectEqual(3, game.player.beast.how.count);
    const from = game.player.feet_middle();
    game.step(.empty);
    try t.expectEqual(3, fight_form_wolf_jaw.leapt(game.player.move));
    for (0..74) |_| game.step(.empty);
    try t.expectEqual(0, game.player.beast.how.count);
    try t.expect(gone(&game, from) > 50 * fixed.one);
}

test "the jaw is heard: the air, the bite, the notch, what is let off, the leap and its end" {
    var game = facing(1, 26);
    game.step(test_util.press(.attack));
    const light = test_util.heard_over(&game, .empty, 44);
    for ([_]recipe.Id{ .wolf_jaw_swing_1, .wolf_jaw_bites1_1, .wolf_jaw_winds1_1 }) |id| {
        try t.expectEqual(1, light.get(id));
    }
    game.step(test_util.press(.heavy));
    const leap = test_util.heard_over(&game, .empty, 60);
    try t.expectEqual(1, leap.get(.wolf_jaw_leaps1_1));
    try t.expect(leap.get(.wolf_jaw_snaps1_1) >= 1);
    game.player.beast.how.count = 1;
    game.runs.jaw.notches = 1;
    const off = test_util.heard_over(&game, test_util.press(.attack), 24);
    try t.expectEqual(1, off.get(.wolf_jaw_lets1_1));
}
