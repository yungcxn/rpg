//! tests: the werewolf's tree takes earth, falls the way it is struck or ridden, is taken up again

const std = @import("std");
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const fight_form_wolf_tree = @import("../../fight/form/wolf/tree.zig");
const WeaponTree = @import("Tree.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// a foe `px` before him that takes a lot
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .wolf;
    game.player.beast.held.set = .tree;
    game.player.beast.held.levels.set(.tree, 1);
    game.skilltree.set_blade_level(.tree, level);
    return game;
}

fn run(game: *Game, key: ?input_control.Action, ticks: usize) void {
    if (key) |pressed| game.step(test_util.press(pressed));
    for (0..ticks) |_| game.step(.empty);
}

fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    for (0..ticks) |_| game.step(test_util.press(key));
}

test "each light puts a lump in the roots, a dash and a blow taken leave them there" {
    var game = facing(2, 300);
    run(&game, .attack, 70);
    try t.expectEqual(1, game.player.beast.how.count);
    run(&game, .attack, 70);
    try t.expectEqual(2, game.player.beast.how.count);
    game.player.beast.drops();
    game.player.beast.struck();
    try t.expectEqual(2, game.player.beast.how.count);
}

test "planted it stands, shoved it falls on who is before it, then lies and is taken up again" {
    var game = facing(1, 45);
    run(&game, .heavy, 60);
    const stood = &game.runs.tree.stood;
    try t.expect(stood.upright());
    try t.expectEqual(.stands, game.player.beast.how.tree);
    game.mobs.pos[0] = stood.at + fixed.from_px(.{ 24, 0 }) - (game.mobs.middle(0) -
        game.mobs.pos[0]);
    const hp = game.mobs.hp[0];
    run(&game, .heavy, 80);
    try t.expectEqual(.lies, stood.state);
    try t.expect(game.mobs.hp[0] < hp);
    try t.expectEqual(.lies, game.player.beast.how.tree);
    run(&game, .attack, 50);
    try t.expectEqual(.none, stood.state);
    try t.expectEqual(.held, game.player.beast.how.tree);
}

test "a loaded tree slings its lumps back over him as it falls" {
    var game = facing(3, 300);
    game.player.beast.how.count = 2;
    run(&game, .heavy, 60);
    try t.expectEqual(2, game.runs.tree.stood.load);
    game.step(test_util.press(.heavy));
    var most: usize = 0;
    var behind: usize = 0;
    for (0..90) |_| {
        game.step(.empty);
        var rocks: usize = 0;
        for (&game.runs.tree.lumps) |*lump| {
            if (!lump.live or lump.kind != .rock) continue;
            rocks += 1;
            if (lump.way[0] < 0) behind += 1;
        }
        most = @max(most, rocks);
    }
    try t.expectEqual(5, most);
    try t.expect(behind > 0);
}

test "held at its foot he climbs, let go he rides it down and is back on his feet" {
    var game = facing(3, 300);
    run(&game, .heavy, 60);
    hold(&game, .heavy, 120);
    try t.expectEqual(fight_form_wolf_tree.climbs, game.player.move);
    try t.expectEqual(3, game.player.beast.how.count);
    run(&game, null, 4);
    try t.expectEqual(fight_form_wolf_tree.rides, game.player.move);
    run(&game, null, 120);
    try t.expectEqual(.lies, game.runs.tree.stood.state);
    try t.expect(game.player.mode != .attack);
}

test "light held rolls the ball on, it takes earth and pushes who is before it" {
    var game = facing(2, 34);
    const from = game.player.feet_middle();
    const stood = game.mobs.middle(0);
    hold(&game, .attack, 110);
    try t.expectEqual(fight_form_wolf_tree.rolls, game.player.move);
    try t.expect(game.player.beast.how.count == 2);
    try t.expect(game.player.feet_middle()[0] - from[0] > 40 * fixed.one);
    try t.expect(game.mobs.middle(0)[0] - stood[0] > 30 * fixed.one);
    try t.expect(game.mobs.hp[0] < 1000);
}

test "far from it he fights with his claws, heavy tears another out; reset it is in his mouth" {
    var game = facing(1, 26);
    run(&game, .heavy, 60);
    game.runs.tree.stood.at += fixed.from_px(.{ -120, 0 });
    run(&game, null, 1);
    try t.expectEqual(.away, game.player.beast.how.tree);
    const hp = game.mobs.hp[0];
    run(&game, .attack, 40);
    try t.expect(game.mobs.hp[0] < hp);
    run(&game, .heavy, 50);
    try t.expectEqual(.held, game.player.beast.how.tree);
}

// he planted it with `load` lumps and strikes it over; mob 0 stands `px` before its foot
fn felled(game: *Game, load: u2, px: i32) void {
    game.player.beast.how.count = load;
    run(game, .heavy, 60);
    const feet = game.mobs.feet(0) - game.mobs.pos[0];
    game.mobs.pos[0] = game.runs.tree.stood.at + fixed.from_px(.{ px, 0 }) - feet;
    test_util.still(game, 0);
    game.step(test_util.press(.heavy));
    for (0..60) |_| {
        if (game.runs.tree.stood.state == .lies) break;
        game.step(.empty);
    }
}

test "with all three lumps its roots take who stands past the crown, hold him, then crush him" {
    var game = facing(3, 300);
    felled(&game, 3, WeaponTree.Stood.lengths[2] + 20);
    try t.expect(game.runs.tree.rooted[0] > 0);
    const held_at = game.mobs.middle(0);
    const hp = game.mobs.hp[0];
    for (0..60) |_| {
        if (game.runs.tree.rooted[0] == 0) break;
        try t.expectEqual(hp, game.mobs.hp[0]);
        const off = fixed.px(game.mobs.middle(0) - held_at);
        try t.expect(@reduce(.Max, @abs(off)) <= 3);
        game.step(.empty);
    }
    try t.expect(game.mobs.hp[0] < hp);

    var lighter = facing(3, 300);
    felled(&lighter, 2, WeaponTree.Stood.lengths[2] + 20);
    try t.expectEqual(0, lighter.runs.tree.rooted[0]);
}

test "a loaded tree crushes a small foe, a big one only lies stunned under it" {
    var game = facing(3, 300);
    felled(&game, 2, 30);
    try t.expect(game.mobs.hp[0] <= 1);

    var tough = facing(3, 300);
    test_util.become(&tough, 0, test_util.big);
    felled(&tough, 2, 30);
    try t.expect(tough.mobs.hp[0] > 800);
    try t.expect(tough.statuses.is_stunned(.mob(0)));
}
