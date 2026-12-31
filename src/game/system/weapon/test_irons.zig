//! tests: the irons come past him, get hot as he runs, fly to the chain's end, strike once a throw

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const fight_form_zombie_irons = @import("../../fight/form/zombie/irons.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const plenty = 1000;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = plenty;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.irons, level);
    game.player.zombie.held.set = .irons;
    waits(&game, .empty, 4);
    return game;
}

fn waits(game: *Game, input: Input, ticks: usize) void {
    for (0..ticks) |_| {
        // he lives through whatever they do meanwhile
        game.vitals.health = 200;
        game.step(input);
    }
}

fn ahead_of(game: *const Game) f64 {
    const him = @import("Irons.zig").him_of(&game.player);
    const load = &game.runs.irons.hung.load;
    return (load.at[0] - him.feet[0]) * him.way[0] + (load.seen_y() - him.feet[1]) * him.way[1];
}

test "irons: light brings them past him through who stands there, light again back" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 34);
        try t.expect(ahead_of(&game) < -15);
        game.step(test_util.press(.attack));
        waits(&game, .empty, 40);
        try t.expect(game.mobs.hp[0] < plenty);
        try t.expect(ahead_of(&game) > 10);
        try t.expect(game.runs.irons.heat() == 1);
        game.step(test_util.press(.attack));
        try t.expectEqual(fight_form_zombie_irons.jerks_back, game.player.move);
        waits(&game, .empty, 40);
        try t.expect(ahead_of(&game) < -10);
        try t.expectEqual(2, game.runs.irons.heat());
    }
}

test "irons: he runs with them, they get hot; he stops, they do not" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 200);
        const from = game.player.feet_middle();
        game.step(test_util.press(.attack));
        waits(&game, Input.initOne(.attack), 90);
        try t.expectEqual(fight_form_zombie_irons.hauls, game.player.move);
        try t.expectEqual(3, game.runs.irons.heat());
        try t.expect(fixed.len(game.player.feet_middle() - from) > fixed.sub(90));
        try t.expect(ahead_of(&game) < -10);
        waits(&game, .empty, 24);
        try t.expect(ahead_of(&game) > 20);
        const lies = game.player.move == fight_form_zombie_irons.taken;
        try t.expectEqual(level == 3, lies);
    }
}

test "irons: heavy spends all their heat at the chain's end, hot it is worth more" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var taken: [2]u32 = undefined;
        for (&taken, [_]f64{ 0, 3 }) |*harm, heat| {
            var game = facing(level, 44);
            game.runs.irons.hung.load.heat = heat;
            game.step(test_util.press(.heavy));
            waits(&game, .empty, 60);
            harm.* = plenty - game.mobs.hp[0];
            try t.expectEqual(0, game.runs.irons.heat());
        }
        try t.expect(taken[0] > 0 and taken[1] > taken[0] + 15);
    }
}

test "irons: heavy held goes round him faster and faster, let go it flies where he looks" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 200);
        game.step(test_util.press(.heavy));
        const held = Input.initOne(.heavy);
        waits(&game, held, 30);
        try t.expectEqual(fight_form_zombie_irons.whirls, game.player.move);
        const slow = game.runs.irons.hung.load.speed();
        waits(&game, held, 80);
        try t.expect(game.runs.irons.hung.load.speed() > slow);
        try t.expect(game.runs.irons.halves > 2);
        waits(&game, .empty, 20);
        try t.expect(ahead_of(&game) > 25);
        try t.expectEqual(level == 3, game.player.move == fight_form_zombie_irons.taken);
        waits(&game, .empty, 200);
        try t.expectEqual(.idle, game.player.mode);
    }
}

test "irons: nothing hangs on him with another weapon, back in hand they lie beside him" {
    var game = facing(2, 200);
    game.player.zombie.held.set = .sword;
    waits(&game, .empty, 3);
    try t.expect(!game.runs.irons.hung.laid);
    game.player.zombie.held.set = .irons;
    waits(&game, .empty, 3);
    try t.expect(game.runs.irons.hung.laid);
    try t.expect(@abs(ahead_of(&game)) < 55);
}

/// a wall two tiles before him
pub fn walled(game: *Game) void {
    const game_overworld = @import("../../overworld.zig");
    const at = fixed.px(game.player.feet_middle());
    const way = game.player.dir.way();
    for (0..5) |n| {
        const across = @as(i32, @intCast(n)) * 16 - 32;
        const wall = at + way * @as(@Vector(2, i32), @splat(32)) +
            @Vector(2, i32){ way[1], way[0] } * @as(@Vector(2, i32), @splat(across));
        game.solid.set(game_overworld.tile_index(wall));
    }
}

test "irons: a wall stops them, turned with they go on over it" {
    var game = facing(2, 200);
    walled(&game);
    game.step(test_util.press(.attack));
    for (0..60) |_| {
        waits(&game, .empty, 1);
        try t.expect(ahead_of(&game) < 34);
    }

    var turns = facing(2, 200);
    walled(&turns);
    turns.step(test_util.press(.heavy));
    waits(&turns, Input.initOne(.heavy), 110);
    try t.expect(turns.runs.irons.halves > 2);
}

test "irons: a pass of the whirl strikes who stands there once" {
    var game = facing(2, 40);
    game.step(test_util.press(.heavy));
    waits(&game, Input.initOne(.heavy), 14);
    var blows: usize = 0;
    for (0..110) |_| {
        const before = game.mobs.hp[0];
        waits(&game, Input.initOne(.heavy), 1);
        blows += @intFromBool(game.mobs.hp[0] < before);
        // it is stood back where the next pass comes by
        const spot = game.player.feet_middle() + @Vector(2, i32){ fixed.sub(38), 0 };
        game.mobs.pos[0] += spot - game.mobs.feet(0);
    }
    const halves: usize = game.runs.irons.halves;
    try t.expect(blows > 0 and blows <= halves / 2 + 1);
}
