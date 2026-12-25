//! tests: the bone grows sharp and breaks, buried what lies there holds, crushes, throws, draws

const std = @import("std");
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const entity_mob = @import("../../entity/mob.zig");
const fight_form_wolf_bone = @import("../../fight/form/wolf/bone.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .wolf;
    game.player.beast.held.set = .bone;
    game.player.beast.held.levels.set(.bone, 1);
    game.skilltree.set_blade_level(.bone, level);
    return game;
}

fn run(game: *Game, key: ?input_control.Action, ticks: usize) void {
    if (key) |pressed| game.step(test_util.press(pressed));
    for (0..ticks) |_| game.step(.empty);
}

// the foe stands before him again
fn again(game: *Game, px: i32) void {
    test_util.still(game, 0);
    const off = game.mobs.middle(0) - game.mobs.pos[0];
    game.mobs.pos[0] = game.player.feet_middle() + fixed.from_px(.{ px, 0 }) - off;
}

test "a hit chips it, chipped it cuts twice as deep, sharp he runs it through" {
    var game = facing(1, 26);
    again(&game, 24);
    run(&game, .attack, 50);
    const blunt = 1000 - game.mobs.hp[0];
    try t.expect(blunt > 0);
    try t.expectEqual(fight_form_wolf_bone.chipped, game.player.beast.how.count);
    again(&game, 24);
    const before = game.mobs.hp[0];
    run(&game, .attack, 50);
    try t.expectEqual(fight_form_wolf_bone.sharp, game.player.beast.how.count);
    try t.expect(before - game.mobs.hp[0] >= 2 * blunt - 4);
    again(&game, 24);
    run(&game, .attack, 60);
    try t.expectEqual(fight_form_wolf_bone.sharp, game.player.beast.how.count);
}

test "gnawed sharp, a lunge at nobody leaves a stump, the next light turns it round" {
    var game = facing(2, 400);
    for (0..100) |_| game.step(test_util.press(.attack));
    run(&game, null, 40);
    try t.expectEqual(fight_form_wolf_bone.sharp, game.player.beast.how.count);
    run(&game, .attack, 60);
    try t.expectEqual(fight_form_wolf_bone.stump, game.player.beast.how.count);
    run(&game, .attack, 60);
    try t.expectEqual(fight_form_wolf_bone.blunt, game.player.beast.how.count);
}

test "after a bury he stands where he struck, the bone blunt and his again" {
    var game = facing(2, 400);
    game.player.beast.how.count = 1;
    const from = game.player.feet_middle()[0];
    run(&game, .heavy, 130);
    try t.expectEqual(fight_form_wolf_bone.blunt, game.player.beast.how.count);
    try t.expect(@abs(game.player.feet_middle()[0] - from) <= 4 * fixed.one);
}

test "held he pulls at it, let go he heaves it out" {
    var game = facing(3, 400);
    for (0..100) |_| game.step(test_util.press(.heavy));
    try t.expectEqual(fight_form_wolf_bone.pulls, game.player.move);
    run(&game, null, 3);
    try t.expectEqual(fight_form_wolf_bone.heaves, game.player.move);
    run(&game, null, 100);
    try t.expect(game.player.mode != .attack);
}

// foes of `kind` so many px ahead of him on his line, he looks to `dir`, its shield worn hot
fn among(level: u2, dir: SheetStrip.Dir, kind: entity_mob.Kind, offs: []const i32) Game {
    var game = facing(level, 400);
    const him = game.player.feet_middle();
    game.player.dir = dir;
    var homes: [4][2]i32 = undefined;
    var kinds: [4]entity_mob.Kind = undefined;
    for (offs, 0..) |_, i| {
        homes[i] = .{ 10, 10 };
        kinds[i] = kind;
    }
    test_util.arena(&game, homes[0..offs.len], kinds[0..offs.len]);
    for (offs, 0..) |off, i| {
        test_util.still(&game, i);
        game.mobs.hp[i] = 1000;
        const far = dir.way() * @Vector(2, i32){ off, @divTrunc(off * 3, 4) };
        game.mobs.pos[i] += him + fixed.from_px(far) - game.mobs.feet(i);
    }
    return game;
}

fn off_hole(game: *const Game, i: usize) @Vector(2, i32) {
    return fixed.px(game.mobs.feet(i) - game.runs.bone.grave.at);
}

const ways = [_]SheetStrip.Dir{ .right, .left, .down, .up };

test "buried, the hand holds who stands there to every side and crushes it, the next foe is left" {
    for (ways) |dir| for ([_]u2{ 1, 2, 3 }) |level| {
        var game = among(level, dir, .kite, &.{ 30, 90 });
        run(&game, .heavy, 16 + 30);
        try t.expect(game.runs.bone.grave.holds());
        try t.expect(game.runs.bone.held.isSet(0));
        try t.expect(game.runs.bone.height(0, game.tick) > 0);
        const held_at = off_hole(&game, 0);
        run(&game, null, 4);
        try t.expect(@abs(off_hole(&game, 0)[0]) <= @max(11, @abs(held_at[0])));
        try t.expectEqual(1000, game.mobs.hp[0]);
        run(&game, null, 20);
        const harm = fight_form_wolf_bone.shut_harm(1, level - 1);
        try t.expectEqual(1000 - harm, game.mobs.hp[0]);
        try t.expectEqual(1000, game.mobs.hp[1]);
        // the bone out of it, all goes under again
        run(&game, null, 120);
        try t.expectEqual(.none, game.runs.bone.grave.state);
        try t.expect(game.runs.bone.held.count() == 0);
    };
}

test "a chipped bone's grave leaves no small foe more than its shield's sliver, a big one stunned" {
    for ([_]u2{ 1, 2, 3 }) |level| for ([_]entity_mob.Kind{ .kite, .ogre }) |kind| {
        var game = among(level, .right, kind, &.{28});
        game.player.beast.how.count = fight_form_wolf_bone.sharp;
        const from = game.mobs.feet(0);
        run(&game, .heavy, 16 + fight_form_wolf_bone.shut_at(level) + 8);
        try t.expectEqual(level, game.runs.bone.grave.parts);
        if (kind == .kite) {
            try t.expect(game.mobs.hp[0] <= 1 or !game.mobs.alive(0));
            continue;
        }
        const harm = fight_form_wolf_bone.shut_harm(3, level - 1);
        try t.expectEqual(1000 - harm, game.mobs.hp[0]);
        try t.expect(game.statuses.is_stunned(.mob(0)));
        // it is not drawn in: only the blow may have moved it
        try t.expect(fixed.len(game.mobs.feet(0) - from) < 12 * fixed.one);
        try t.expectEqual(0, game.runs.bone.height(0, game.tick));
    };
}

fn heave(game: *Game, ticks: usize) void {
    for (0..100) |_| game.step(test_util.press(.heavy));
    run(game, null, ticks);
}

test "the arm throws at the first level, later all under it goes back into the hole with it" {
    for (ways) |dir| for ([_]u2{ 1, 2, 3 }) |level| {
        var game = among(level, dir, .kite, &.{ 60, 25 + 120 });
        heave(&game, 32 + 6);
        try t.expect(game.runs.bone.grave.arm_out());
        try t.expect(game.mobs.hp[0] < 1000);
        try t.expectEqual(1000, game.mobs.hp[1]);
        const drawn = game.runs.bone.dragged.isSet(0);
        try t.expectEqual(level > 1, drawn);
        const lay = fixed.len(game.mobs.feet(0) - game.runs.bone.grave.at);
        const hole = game.runs.bone.grave.at;
        var nearest = lay;
        var lain: ?@Vector(2, i32) = null;
        for (0..60) |_| {
            game.step(.empty);
            // under the hand it does not stir
            if (level > 1 and game.runs.bone.grave.state == .arm_lies) {
                const now = game.mobs.feet(0);
                if (lain) |was| try t.expect(fixed.len(now - was) <= fixed.one);
                lain = lain orelse now;
            }
            nearest = @min(nearest, fixed.len(game.mobs.feet(0) - hole));
        }
        if (level == 1) {
            try t.expect(fixed.len(game.mobs.feet(0) - hole) > lay);
            try t.expect(game.mobs.hp[0] > 500);
        } else {
            // the fingers had it at the hole's edge
            try t.expect(nearest < 14 * fixed.one);
            try t.expect(game.mobs.hp[0] <= 1);
        }
    };
}

test "a big foe under the arm lies stunned where it was" {
    var game = among(3, .right, .ogre, &.{70});
    heave(&game, 32 + 50);
    try t.expect(game.mobs.hp[0] < 1000 and game.mobs.alive(0));
    try t.expect(game.statuses.is_stunned(.mob(0)));
    try t.expectEqual(0, game.runs.bone.dragged.count());
}

test "he leaves the bone in the ground: they shut without him, he has it again, blunt" {
    var game = among(3, .right, .kite, &.{30});
    game.player.beast.how.count = fight_form_wolf_bone.sharp;
    run(&game, .heavy, 66);
    for (0..20) |_| game.step(test_util.press(.roll));
    try t.expect(game.player.move != .heavy or game.player.mode != .attack);
    try t.expectEqual(fight_form_wolf_bone.blunt, game.player.beast.how.count);
    try t.expect(game.runs.bone.grave.taken);
    run(&game, null, 60);
    try t.expect(game.mobs.hp[0] <= 1);
    run(&game, null, 60);
    try t.expectEqual(.none, game.runs.bone.grave.state);
}

test "a hold broken off before a tug is done closes the grave, no arm comes" {
    var game = among(3, .right, .kite, &.{60});
    for (0..50) |_| game.step(test_util.press(.heavy));
    try t.expectEqual(.tugged, game.runs.bone.grave.state);
    game.player.set_mode(.idle);
    run(&game, null, 60);
    try t.expectEqual(.none, game.runs.bone.grave.state);
    try t.expectEqual(1000, game.mobs.hp[0]);
}
