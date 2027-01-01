//! tests: his crows bring and fetch at the change and the swap, and nobody waits for it

const std = @import("std");
const Game = @import("../../../Game.zig");
const bearing = @import("../../../player/form/zombie/bearing.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const test_util = @import("../../test_util.zig");

const t = std.testing;
const Set = fight_form_zombie.Set;
const swap = test_util.press(.swap);

// they go round in the order of the set, the sword after the box
fn armed(set: Set) Game {
    var game = Game.init_plain();
    test_util.arena(&game, &.{}, &.{});
    game.player.form = .zombie;
    game.player.zombie.held.set = set;
    game.step(.empty);
    return game;
}

fn press(game: *Game) void {
    game.step(.empty);
    game.step(swap);
}

test "the swap: one is fetched as he had it while the next one comes down, each in its time" {
    var game = armed(.gallows);
    game.step(.empty);
    try t.expect(game.bearers.carried_off() == null and !game.player.zombie.borne);
    press(&game);
    const comes = &game.bearers.comes;
    try t.expectEqual(.candelabra, game.player.zombie.held.set);
    try t.expectEqual(.candelabra, comes.set);
    try t.expectEqual(.gallows, game.bearers.carried_off().?.set);
    try t.expect(comes.holds() and game.player.zombie.borne);
    const stood = game.bearers.carried_off().?.stood;

    var let_go: ?usize = null;
    var down: ?usize = null;
    var gone: ?usize = null;
    for (2..bearing.comes_ticks + bearing.parts_ticks) |tick| {
        game.step(test_util.press(.right));
        if (let_go == null and !comes.holds()) let_go = tick;
        if (down == null and !comes.is_up()) {
            down = tick;
            try t.expectEqual(3, game.juice.shake);
            try t.expect(game.parts.count(.plume) > 0);
        }
        if (game.bearers.carried_off()) |fetched| {
            try t.expectEqual(stood, fetched.stood);
        } else if (gone == null) gone = tick;
    }
    try t.expectEqual(bearing.lets_go_at, let_go);
    try t.expectEqual(bearing.comes_ticks, down);
    try t.expectEqual(bearing.fetched_ticks + 1, gone);
    try t.expect(!game.player.zombie.borne);
    try t.expectEqual(bearing.parts_ticks, comes.since);
}

test "he strikes while it still comes: it stands there on that tick, and the blow is a whole one" {
    for ([_]usize{ 0, 9, 25 }) |ticks| {
        var game = armed(.plough);
        press(&game);
        try t.expectEqual(.casket, game.player.zombie.held.set);
        for (0..ticks) |_| game.step(.empty);
        try t.expect(game.bearers.comes.is_up());
        game.step(test_util.press(.heavy));
        try t.expectEqual(.attack, game.player.mode);
        try t.expect(!game.bearers.comes.is_up() and !game.player.zombie.borne);
        // they let go of it where they were
        try t.expect(game.bearers.comes.since < 12);
    }
}

test "the sword is in him: nobody brings it, what he had is fetched" {
    var game = armed(.casket);
    press(&game);
    try t.expectEqual(.sword, game.player.zombie.held.set);
    try t.expect(!game.bearers.comes.is_up());
    try t.expectEqual(.casket, game.bearers.carried_off().?.set);
    press(&game);
    try t.expectEqual(.door, game.bearers.comes.set);
    try t.expectEqual(.casket, game.bearers.carried_off().?.set);
    // back to it before it is gone: it is not there twice
    game.player.zombie.held.set = .plough;
    game.step(.empty);
    press(&game);
    try t.expectEqual(.casket, game.bearers.comes.set);
    try t.expect(game.bearers.carried_off() == null);
}

test "swapped on at once: of two carried off the one he sees better stays" {
    var game = armed(.door);
    for (0..20) |_| game.step(.empty);
    press(&game);
    press(&game);
    try t.expectEqual(.telly, game.bearers.comes.set);
    try t.expectEqual(.door, game.bearers.carried_off().?.set);
    for (0..30) |_| game.step(.empty);
    press(&game);
    try t.expectEqual(.arm, game.bearers.comes.set);
    try t.expectEqual(.telly, game.bearers.carried_off().?.set);
    // far down already it is taken up again, and goes on from there
    for (0..26) |_| game.step(.empty);
    const up = game.bearers.comes.off().up;
    press(&game);
    try t.expectEqual(.arm, game.bearers.carried_off().?.set);
    try t.expect(@abs(game.bearers.carried_off().?.off().up - up) < 16);
}

test "the change: brought once he is the zombie, fetched as he draws the sword, gone with a death" {
    var game = Game.init_plain();
    test_util.arena(&game, &.{}, &.{});
    _ = game.inventory.add(.thorn_ring, 1);
    game.skilltree.set_blade_level(.gallows, 1);
    game.player.zombie.held.set = .gallows;
    game.step(.empty);
    const morph = test_util.press(.morph);
    game.step(morph);
    while (game.player.mode == .morph) {
        try t.expect(!game.bearers.comes.is_up());
        game.step(.empty);
    }
    try t.expectEqual(.zombie, game.player.form);
    try t.expectEqual(.gallows, game.bearers.comes.set);
    try t.expect(game.bearers.comes.is_up());
    for (0..60) |_| game.step(.empty);
    game.step(morph);
    try t.expectEqual(.morph, game.player.mode);
    try t.expectEqual(.gallows, game.bearers.carried_off().?.set);
    game.bearers.reset(&game.player);
    try t.expect(game.bearers.carried_off() == null);
}

test "the hanged one out on its rope is carried off at its post" {
    var game = armed(.gallows);
    for (0..10) |_| game.step(.empty);
    const gallows = &game.runs.gallows;
    const hung = gallows.corpse.at[gallows.corpse.parts().neck];
    for (&gallows.corpse.at) |*at| at[0] += 120;
    gallows.crawl.doing = .waits;
    game.step(swap);
    const now = gallows.corpse.at[gallows.corpse.parts().neck];
    try t.expect(@abs(now[0] - hung[0]) < 12);
}
