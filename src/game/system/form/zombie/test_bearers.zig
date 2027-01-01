//! tests: his crows bring and fetch at the change and the swap, and nobody waits for it

const std = @import("std");
const Game = @import("../../../Game.zig");
const bearing = @import("../../../player/form/zombie/bearing.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const test_heard = @import("../../weapon/test_heard.zig");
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

const Log = test_heard.Log("bearers");

// the tick after the press each word is said on, a swap has no click
fn said_on(log: *Log, game: *Game, ticks: usize, on: []const usize) !void {
    const before = log.n;
    for (0..ticks) |tick| {
        const n = log.n;
        try log.run(game, if (tick == 0) swap else .empty, 1);
        try t.expect(!game.sounds.contains(.switch_item));
        if (log.n == n) continue;
        try t.expectEqual(n + 1, log.n);
        try t.expectEqual(on[n - before], tick);
    }
    try t.expectEqual(on.len, log.n - before);
}

test "heard: he knocks to fetch, one calls and two answer, they laugh as they let go, a thud" {
    var game = armed(.gallows);
    game.skilltree.set_blade_level(.gallows, 2);
    game.skilltree.set_blade_level(.candelabra, 3);
    var log: Log = .{};
    const lets_go = bearing.lets_go_at - 1;
    const lands = bearing.comes_ticks - 1;
    try said_on(&log, &game, 60, &.{ 0, 5, lets_go, lands });
    try log.is(&.{ "grab", "come", "free", "land" });
    // each as heavy as the thing it is said of
    var each = log.set.iterator();
    while (each.next()) |sound| {
        const name = @tagName(sound);
        const level: u8 = if (std.mem.startsWith(u8, name, "bearers_grab")) '2' else '3';
        try t.expect(std.mem.findScalar(u8, name, level) != null);
    }
}

test "heard: with nothing to fetch they call at once, with nothing to bring he only knocks" {
    var game = armed(.casket);
    var log: Log = .{};
    try said_on(&log, &game, 60, &.{0});
    try said_on(&log, &game, 60, &.{ 1, bearing.lets_go_at - 1, bearing.comes_ticks - 1 });
    try log.is(&.{ "grab", "come", "free", "land" });
}

test "heard: pressed on, what was not said yet is never said" {
    var game = armed(.door);
    var log: Log = .{};
    try said_on(&log, &game, 4, &.{0});
    try said_on(&log, &game, 10, &.{ 0, 5 });
    try said_on(&log, &game, 60, &.{ 0, 5, bearing.lets_go_at - 1, bearing.comes_ticks - 1 });
    try t.expectEqual(1, log.count("land"));
}

test "heard: struck as it still comes only the thud is heard, on that tick" {
    for ([_]usize{ 3, 12, 26 }) |ticks| {
        var game = armed(.plough);
        var log: Log = .{};
        try log.run(&game, swap, 1);
        try log.run(&game, .empty, ticks);
        const before = log.n;
        try log.run(&game, test_util.press(.heavy), 1);
        try log.run(&game, .empty, 40);
        try t.expectEqual(before + 1, log.n);
        try t.expectEqualStrings("land", log.said[before]);
    }
}
