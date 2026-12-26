//! tests: the door comes before him, is dented, pushes, falls on who is there, throws its dents out

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const game_fight_status = @import("../../fight/status.zig");
const fight_form_zombie_door = @import("../../fight/form/zombie/door.zig");
const input_control = @import("../../input/control.zig");
const hurt = @import("../fight/hurt.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const plenty = 1000;

// a foe `px` before him that takes a lot, the door in his hands
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = plenty;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.door, level);
    game.player.zombie.held.set = .door;
    game.step(.empty);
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
    for (0..ticks) |_| game.step(test_util.press(key));
}

fn marks_of(game: *const Game) usize {
    var count: usize = 0;
    for (&game.runs.door.marks) |*mark| count += @intFromBool(mark.at_frame() != null);
    return count;
}

test "he strikes with it over his shoulder: it is before him by the time the fist is out" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 24);
        game.player.zombie.door.stands = 0;
        game.step(test_util.press(.attack));
        waits(&game, fight_form_zombie_door.fist_from);
        try t.expect(game.player.zombie.door.is_up());
        waits(&game, 20);
        try t.expect(game.mobs.hp[0] < plenty);
    }
}

test "heavy: it falls on who stands before him, further off nobody, and leaves its place" {
    for (1..4) |level| {
        var near = facing(@intCast(level), 34);
        press(&near, .heavy, fight_form_zombie_door.drop_at + 4);
        try t.expect(near.mobs.hp[0] < plenty);
        try t.expectEqual(1, marks_of(&near));
        var far = facing(@intCast(level), 90);
        press(&far, .heavy, fight_form_zombie_door.drop_at + 4);
        try t.expectEqual(plenty, far.mobs.hp[0]);
    }
}

test "heavy held: the dents reach who stands beyond it, and are gone" {
    for (1..4) |level| {
        const gain = level - 1;
        var lost: [2]u16 = undefined;
        for (&lost, [_]u8{ 0, fight_form_zombie_door.dents_most[gain] }) |*taken, dents| {
            var game = facing(@intCast(level), 34);
            game.player.zombie.door.dents = dents;
            hold(&game, .heavy, 40);
            const at = game.player.feet_middle() + fixed.from_px(.{ 40, 0 });
            game.mobs.pos[0] += at - game.mobs.feet(0);
            waits(&game, fight_form_zombie_door.leap_at + 12);
            taken.* = plenty - game.mobs.hp[0];
            try t.expectEqual(0, game.player.zombie.door.dents);
        }
        try t.expect(lost[0] > 0 and lost[1] > lost[0]);
    }
}

test "light held: a small foe goes along before the door, let go it is thrown off it" {
    var game = facing(1, 26);
    const him = game.player.pos[0];
    hold(&game, .attack, 100);
    try t.expectEqual(fight_form_zombie_door.pushes, game.player.move);
    try t.expect(game.player.pos[0] > him + 20 * fixed.one);
    const at = game.mobs.pos[0][0];
    try t.expect(at > game.player.pos[0]);
    const before = game.mobs.hp[0];
    for (0..30) |_| game.step(.empty);
    try t.expect(game.mobs.pos[0][0] > at + 8 * fixed.one);
    try t.expect(game.mobs.hp[0] < before);
}

test "a heavy blow from the front lays him under it, he gets up with it before him" {
    var game = facing(2, 300);
    game.player.zombie.door.stands = fight_form_zombie_door.takes;
    const from = game.player.feet_middle() + fixed.from_px(.{ 30, 0 });
    const before = game.vitals.health;
    try t.expect(hurt.by_mob(game.make_scene(), 30, from, .claw));
    try t.expect(before - game.vitals.health > 30);
    try t.expectEqual(fight_form_zombie_door.topples, game.player.move);
    waits(&game, 110);
    try t.expectEqual(.idle, game.player.mode);
    try t.expect(game.player.zombie.door.is_up());
}

test "the second level's ground slows who stands on it, the last one's burns" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = facing(level, 34);
        press(&game, .heavy, fight_form_zombie_door.drop_at + 60);
        const status: game_fight_status.Kind = if (level == 2) .slow else .burn;
        try t.expect(game.statuses.stacks(.mob(0), status) > 0);
    }
}

test "swapped in for a weapon of another level it leaves its own chips and flakes, no blow yet" {
    const particle_kind = @import("../../fx/particle/kind.zig");
    var game = facing(3, 300);
    // his last blow was with the first level's sword
    game.player.gain = 0;
    for (0..60) |_| game.step(.empty);
    const flakes: particle_kind.Id = .ember_flake;
    try t.expect(game.parts.count(flakes) > 0);
}

test "a blow the door kept throws chips off it, once" {
    var game = facing(1, 300);
    game.player.zombie.door.stands = fight_form_zombie_door.takes;
    const from = game.player.feet_middle() + fixed.from_px(.{ 30, 0 });
    const before = game.parts.count(.rust_flake);
    try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
    game.step(.empty);
    const chipped = game.parts.count(.rust_flake);
    try t.expect(chipped >= before + 7);
    game.step(.empty);
    try t.expect(game.parts.count(.rust_flake) <= chipped + 1);
}

test "a small foe that keeps its post is not moved by the door" {
    const foe = @import("foe.zig");
    var game = facing(1, 12);
    const home = fixed.px(game.mobs.pos[0]);
    test_util.arena(&game, &.{home}, &.{.kite});
    test_util.still(&game, 0);
    try t.expect(foe.slips(&game.mobs, 0));
    game.player.zombie.door.stands = fight_form_zombie_door.takes;
    const at = game.mobs.pos[0];
    hold(&game, .attack, 20);
    try t.expectEqual(at, game.mobs.pos[0]);
}
