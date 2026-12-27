//! tests: Swing, Swing, Fall: when it strikes, whom it pins and throws, a guard it breaks

const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Bridgebreaker = @import("Bridgebreaker.zig");
const fight_weapon_bridgebreaker = @import("../../fight/weapon/bridgebreaker.zig");
const recipe = @import("recipe");
const std = @import("std");
const test_util = @import("../test_util.zig");
const game_overworld = @import("../../overworld.zig");

// a tucked crab facing the player takes Bridgebreaker's heavy: the open ticks as it breaks
fn broken_open_ticks(blade: u2) !struct { u16, bool } {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&game, 22);
    game.mobs.hp[0] = 1000;
    game.mobs.state[0] = .guard;
    game.mobs.face[0] = .{ -fixed.one, 0 };
    game.player.weapon = .bridgebreaker;
    game.skilltree.set_blade_level(.bridgebreaker, blade);
    game.step(test_util.press(.heavy));
    for (0..120) |_| {
        game.step(.empty);
        if (game.mobs.open(0)) return .{ game.mobs.timer[0], game.sounds.contains(.long_collapse) };
    }
    return error.NeverBroke;
}

test "Long collapse: a guard the Bridgebreaker's heavy breaks stays open twice as long" {
    const t = std.testing;
    const plain, const plain_heard = try broken_open_ticks(2);
    const long, const long_heard = try broken_open_ticks(3);
    try t.expect(!plain_heard and long_heard);
    // the mob's own tick runs one off after the hit set it
    try t.expectEqual((plain + 1) * Bridgebreaker.collapse_hold, long + 1);
}

// one grazer before him that takes any blow, the bridge in his hands
fn grazer_ahead(blade: u2, far: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, far);
    game.mobs.hp[0] = 1000;
    game.player.weapon = .bridgebreaker;
    game.skilltree.set_blade_level(.bridgebreaker, blade);
    return game;
}

// the fall alone: pressed until it is the third light
fn falls(game: *Game) !void {
    game.player.move = .light2;
    game.player.mode = .attack;
    game.player.mode_ticks = game.player.spec().chain_from;
    game.step(test_util.press(.attack));
    try std.testing.expectEqual(.light3, game.player.move);
}

test "the fall strikes as it lands, not before, and who lies there is held till it is taken up" {
    const t = std.testing;
    for (1..4) |blade| {
        var game = grazer_ahead(@intCast(blade), 26);
        try falls(&game);
        const film = fight_weapon_bridgebreaker.drawn(.light3, game.player.gain).?;
        const lands = film.tick_of(.lands).?;
        const heaves = film.tick_of(.heaves).?;
        while (game.player.mode_ticks < lands - 1) {
            game.step(.empty);
            try t.expectEqual(1000, game.mobs.hp[0]);
        }
        for (0..4) |_| game.step(.empty);
        try t.expect(game.mobs.hp[0] < 1000);
        const lay = game.mobs.pos[0];
        while (game.player.mode_ticks < heaves - 1) : (game.step(.empty)) {
            try t.expect(game.mobs.reeling(0));
            try t.expectEqual(lay, game.mobs.pos[0]);
        }
    }
}

test "end over end throws ahead who lies under it" {
    const t = std.testing;
    var game = grazer_ahead(1, 26);
    try falls(&game);
    while (game.player.mode_ticks < game.player.spec().chain_from) game.step(.empty);
    const lay = game.mobs.pos[0];
    game.step(test_util.press(.heavy));
    try t.expectEqual(.heavy2, game.player.move);
    for (0..12) |_| game.step(.empty);
    try t.expect(game.mobs.pos[0][0] > lay[0] + fixed.sub(4));
}

test "the truss springs back once more for half, the girder does not" {
    const t = std.testing;
    for ([_]u2{ 1, 2 }) |blade| {
        var game = grazer_ahead(blade, 22);
        game.step(test_util.press(.attack));
        var blows: [4]u16 = undefined;
        var count: usize = 0;
        for (0..60) |_| {
            const before = game.mobs.hp[0];
            game.step(.empty);
            if (game.mobs.hp[0] == before) continue;
            blows[count] = before - game.mobs.hp[0];
            count += 1;
        }
        try t.expectEqual(blade, count);
        if (blade == 2) try t.expectEqual(blows[0] / 2, blows[1]);
    }
}

test "heard: the air before it lands, the ground, the work of taking it up, in that order" {
    const t = std.testing;
    const said = [_]recipe.Id{
        .bridge_falls_1, .bridge_lands_1,     .bridge_grips_1,  .bridge_strains_1, .bridge_sinks_1,
        .bridge_tears_1, .bridge_shoulders_1, .bridge_knocks_1,
    };
    var game = grazer_ahead(1, 200);
    try falls(&game);
    var next: usize = 0;
    for (0..60) |_| {
        while (next < said.len and game.sounds.contains(said[next])) next += 1;
        game.step(.empty);
    }
    try t.expectEqual(said.len, next);
}

test "into a foe its round broke open: a press is the riposte, the key held on goes round again" {
    const t = std.testing;
    for ([_]bool{ true, false }) |pressed| {
        var game = grazer_ahead(1, 22);
        const held = test_util.press(.attack);
        game.step(held);
        while (game.player.mode_ticks < game.player.spec().chain_from) {
            game.step(if (pressed) .empty else held);
        }
        try t.expect(game.mobs.open(0));
        game.step(held);
        game.step(if (pressed) .empty else held);
        const next: combat.Move = if (pressed) .riposte else .light2;
        try t.expectEqual(next, game.player.move);
    }
}
