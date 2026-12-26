//! tests: Red Arms' fire grows on foes, is thrown, stands round him, is fed and bursts

const std = @import("std");
const Game = @import("../../Game.zig");
const alien_arms = @import("../../fight/form/alien/arms.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// a foe `px` before him that takes a lot
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .alien;
    game.skilltree.set_blade_level(.redarms, level);
    return game;
}

// the foe is put back each tick: what is counted is the blow, not where it threw him
fn waits(game: *Game, ticks: usize) void {
    const at = game.mobs.pos[0];
    for (0..ticks) |_| {
        game.mobs.pos[0] = at;
        game.step(.empty);
    }
}

fn press(game: *Game, key: input_control.Action, ticks: usize) void {
    game.step(test_util.press(key));
    waits(game, ticks);
}

fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    const at = game.mobs.pos[0];
    for (0..ticks) |_| {
        game.mobs.pos[0] = at;
        game.step(test_util.press(key));
    }
}

test "a light that lands burns the foe, the fire comes back bigger to the other arm" {
    for (1..4) |level| {
        var game = facing(@intCast(level), alien_arms.reach[level - 1] - 4);
        press(&game, .attack, 50);
        try t.expectEqual(2, game.player.alien.coal.size);
        try t.expect(game.player.alien.coal.second);
        try t.expect(game.statuses.stacks(.mob(0), .burn) > 0);
        try t.expect(game.mobs.hp[0] < 1000);
        var far = facing(@intCast(level), 200);
        press(&far, .attack, 50);
        try t.expectEqual(1, far.player.alien.coal.size);
    }
}

test "the heavy throws the fire: it bursts on whom it meets, his is a coal again" {
    var game = facing(1, 70);
    game.player.alien.coal.size = 3;
    press(&game, .heavy, 60);
    try t.expectEqual(1, game.player.alien.coal.size);
    try t.expectEqual(3, game.statuses.stacks(.mob(0), .burn));
    const bigger = 1000 - game.mobs.hp[0];
    var small = facing(1, 70);
    press(&small, .heavy, 60);
    try t.expectEqual(1, small.statuses.stacks(.mob(0), .burn));
    try t.expect(1000 - small.mobs.hp[0] < bigger);
}

test "light held: a post strikes who comes near, again only after a while; far off none" {
    var game = facing(1, 24);
    hold(&game, .attack, 16 + alien_arms.ring_from + 8);
    try t.expectEqual(alien_arms.ring, game.player.move);
    const once = 1000 - game.mobs.hp[0];
    try t.expect(once > 0);
    // what it burns meanwhile is less than a blow
    hold(&game, .attack, 10);
    try t.expect(1000 - game.mobs.hp[0] < once + alien_arms.post_damage[0]);
    waits(&game, 1);
    try t.expectEqual(alien_arms.ring_ends, game.player.move);
    var far = facing(1, 60);
    hold(&far, .attack, 80);
    try t.expectEqual(1000, far.mobs.hp[0]);
}

test "heavy held takes the fire off a burning foe, let go it bursts, the harder the more it got" {
    var game = facing(2, 40);
    for (0..3) |_| game.statuses.add(.mob(0), .burn, 600, 3);
    hold(&game, .heavy, 18 + 30);
    try t.expectEqual(alien_arms.feeds, game.player.move);
    try t.expectEqual(0, game.statuses.stacks(.mob(0), .burn));
    try t.expectEqual(3, game.runs.redarms.fed.stacks);
    const before = game.mobs.hp[0];
    waits(&game, 40);
    const fed = before - game.mobs.hp[0];
    var plain = facing(2, 40);
    hold(&plain, .heavy, 18 + 30);
    waits(&plain, 40);
    try t.expect(plain.mobs.hp[0] < 1000);
    try t.expect(1000 - plain.mobs.hp[0] < fed);
    try t.expect(!game.runs.redarms.fed.lit);
}

test "a blow taken while he feeds it puts the fire out, nothing bursts" {
    var game = facing(1, 200);
    hold(&game, .heavy, 40);
    try t.expect(game.runs.redarms.fed.lit);
    game.player.set_mode(.idle);
    waits(&game, 2);
    try t.expect(!game.runs.redarms.fed.lit and game.runs.redarms.wave == null);
}
