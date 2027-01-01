//! tests: Mantis' holes strike twice, draw and throw; his leap hides him, the blow out of it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const fight_form_alien_mantis = @import("../../fight/form/alien/mantis.zig");
const input_control = @import("../../input/control.zig");
const Mantis = @import("Mantis.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// a foe `px` before him that takes a lot
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .alien;
    game.skilltree.set_blade_level(.mantis, level);
    game.player.alien.held.set = .mantis;
    return game;
}

// the foe is put back each tick: what is counted is the blow, not where it threw him
fn waits(game: *Game, ticks: usize) void {
    keeps(game, .empty, ticks);
}

fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    keeps(game, test_util.press(key), ticks);
}

fn keeps(game: *Game, input: @TypeOf(test_util.press(.attack)), ticks: usize) void {
    const at = game.mobs.pos[0];
    for (0..ticks) |_| {
        game.mobs.pos[0] = at;
        game.step(input);
    }
}

fn open(game: *const Game) usize {
    var n: usize = 0;
    for (&game.runs.mantis.holes.all) |*hole| n += @intFromBool(hole.open());
    return n;
}

fn lost(game: *const Game) u16 {
    return 1000 - game.mobs.hp[0];
}

test "mantis: a light strikes, and once more as its hole shuts; at the third level crosswise too" {
    for (1..4) |level| {
        var game = facing(@intCast(level), fight_form_alien_mantis.reach[level - 1] - 6);
        hold(&game, .attack, 1);
        waits(&game, fight_form_alien_mantis.lands(.first, level - 1) + 6);
        const first = lost(&game);
        try t.expect(first > 0);
        try t.expectEqual(1, open(&game));
        waits(&game, Mantis.Holes.waits + 8);
        const second = lost(&game);
        try t.expectEqual(first + fight_form_alien_mantis.harm.hole[level - 1], second);
        waits(&game, 30);
        const more: u16 = if (level == 3) fight_form_alien_mantis.harm.crosswise else 0;
        try t.expectEqual(second + more, lost(&game));
        try t.expectEqual(0, open(&game));
    }
}

test "mantis: light held lays three holes on his way back, let go they shut one after another" {
    var game = facing(2, 200);
    const from = game.player.pos[0];
    hold(&game, .attack, fight_form_alien_mantis.lands(.first, 1) + 90);
    try t.expectEqual(fight_form_alien_mantis.lays, game.player.move);
    try t.expectEqual(3, open(&game));
    try t.expect(from - game.player.pos[0] > 30 * fixed.one);
    waits(&game, 3 * Mantis.Holes.waits);
    try t.expectEqual(0, open(&game));
    hold(&game, .attack, fight_form_alien_mantis.lands(.first, 1) + 90);
    waits(&game, 12);
    try t.expectEqual(2, open(&game));
}

test "mantis: the heavy's hole draws a foe from afar and shuts on it" {
    var game = facing(1, 58);
    const before = fixed.px(game.mobs.feet(0) - game.player.feet_middle())[0];
    hold(&game, .heavy, 1);
    for (0..fight_form_alien_mantis.great_at(0) + 36) |_| game.step(.empty);
    const after = fixed.px(game.mobs.feet(0) - game.player.feet_middle())[0];
    try t.expect(after < before - 10);
    for (0..12) |_| game.step(.empty);
    try t.expect(lost(&game) >= fight_form_alien_mantis.harm.great[0]);
}

test "mantis: heavy held out of the held light keeps its holes; let go, the last strikes hardest" {
    var game = facing(2, 200);
    hold(&game, .attack, fight_form_alien_mantis.lands(.first, 1) + 90);
    var both = test_util.press(.attack);
    both.insert(.heavy);
    game.step(both);
    try t.expectEqual(fight_form_alien_mantis.draws, game.player.move);
    hold(&game, .heavy, 120);
    try t.expectEqual(3, open(&game));
    waits(&game, 1);
    try t.expectEqual(fight_form_alien_mantis.claps, game.player.move);
    waits(&game, fight_form_alien_mantis.lands(.claps, 1) + 1);
    var last: u16 = 0;
    var firsts: usize = 0;
    for (&game.runs.mantis.holes.all) |*hole| if (hole.live) {
        if (hole.next == null) last = hole.harm else firsts += 1;
    };
    try t.expectEqual(2, firsts);
    const harm = fight_form_alien_mantis.harm;
    try t.expectEqual(harm.last[1] + 2 * harm.last_more, last);
    waits(&game, 80);
    try t.expectEqual(0, open(&game));
}

test "mantis: his leap hides him, foes go to where he was; walking he stays hidden, a run ends it" {
    var game = facing(1, 60);
    const from = game.player.feet_middle();
    game.step(test_util.press(.roll));
    waits(&game, 40);
    try t.expect(game.player.alien.mantis.unseen);
    try t.expectEqual(from, game.runs.mantis.blinds.hides.?);
    try t.expect(game.runs.mantis.blinds.gropes(0) != null);
    keeps(&game, test_util.press(.left), 30);
    try t.expect(game.player.alien.mantis.unseen);
    var run = test_util.press(.left);
    run.insert(.run);
    keeps(&game, run, 3);
    try t.expect(!game.player.alien.mantis.unseen);
    try t.expectEqual(null, game.runs.mantis.blinds.gropes(0));
}

test "mantis: the blow out of hiding has all in its way, it claps once, then he is seen" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 34);
        game.player.alien.mantis.unseen = true;
        game.player.alien.mantis.veil = fight_form_alien_mantis.veil_ticks;
        hold(&game, .attack, 1);
        try t.expectEqual(fight_form_alien_mantis.strikes, game.player.move);
        const claps = Mantis.Cut.from[level - 1] + Mantis.Cut.claps_at(@intCast(level));
        waits(&game, claps - 3);
        try t.expect(game.runs.mantis.cut_line.held.isSet(0));
        try t.expectEqual(0, lost(&game));
        try t.expect(!game.player.alien.mantis.unseen);
        waits(&game, 6);
        try t.expectEqual(fight_form_alien_mantis.harm.cut[level - 1], lost(&game));
    }
}

test "mantis: from the second level his leap leaves a slit that takes what the cut throws" {
    var game = facing(2, 120);
    game.step(test_util.press(.roll));
    waits(&game, 30);
    try t.expect(game.runs.mantis.slit != null);
    game.mobs.pos[0] += game.player.feet_middle() - game.mobs.feet(0) + fixed.from_px(.{ 30, 0 });
    hold(&game, .attack, 1);
    for (0..Mantis.Cut.from[1] + Mantis.Cut.claps_at(2) + 4) |_| game.step(.empty);
    try t.expectEqual(null, game.runs.mantis.slit);
    var rift = false;
    for (&game.runs.mantis.holes.all) |*hole| rift = rift or (hole.live and hole.kind == .rift);
    try t.expect(rift);
    for (0..30) |_| game.step(.empty);
    const harm = fight_form_alien_mantis.harm;
    try t.expect(lost(&game) >= harm.cut[1] + harm.rift);
}

test "mantis: at the third level his shape stands in the first hole, the others run into it" {
    var game = facing(3, 200);
    hold(&game, .attack, fight_form_alien_mantis.lands(.first, 2) + 60);
    game.step(.empty);
    for (0..24) |_| game.step(.empty);
    for (&game.runs.mantis.holes.all) |*hole| if (hole.live) {
        hole.closes = 200;
    };
    game.step(test_util.press(.roll));
    waits(&game, 24);
    var shapes: usize = 0;
    for (&game.runs.mantis.holes.all) |*hole| {
        if (hole.live and hole.shape != null) shapes += 1;
    }
    try t.expectEqual(1, shapes);
    try t.expectEqual(1, open(&game));
}

test "mantis: the swap key changes his weapon and his body, what hid him is gone" {
    var game = facing(2, 200);
    game.player.alien.mantis.unseen = true;
    game.step(test_util.press(.swap));
    game.step(.empty);
    try t.expect(game.player.fighter() != .mantis);
    try t.expect(!game.player.alien.mantis.unseen);
    while (game.player.fighter() != .mantis) {
        game.step(test_util.press(.swap));
        game.step(.empty);
    }
}
