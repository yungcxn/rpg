//! tests: Bloodslash: what each move hits and costs, its levels, everything that cuts one short

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Status = @import("../../entity/Status.zig");
const Focus = @import("../../fx/Focus.zig");
const fight_form_vampire_bloodslash = @import("../../fight/form/vampire/bloodslash.zig");
const input_control = @import("../../input/control.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const hp = 1000;
const full = fight_form_vampire_bloodslash.full;

// the vampire at set level `level`, a still crab of 1000 hp `dx` px ahead, four stacks
fn armed(level: u2, dx: i32) Game {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.skilltree.set_blade_level(.bloodslash, level);
    game.player.sets.set = .bloodslash;
    game.player.sets.levels = game.skilltree.vampire_sets();
    game.mobs.hp[0] = hp;
    _ = test_util.mob_target(&game, dx);
    game.player.blood.stacks = 4;
    return game;
}

fn tap(game: *Game, action: input_control.Action, ticks: usize) void {
    game.step(test_util.press(action));
    for (0..ticks) |_| game.step(.empty);
}

fn hold(game: *Game, action: input_control.Action, ticks: usize) void {
    for (0..ticks) |_| game.step(test_util.press(action));
}

// the hold's own ticks, whatever a hit stop froze
fn hold_to(game: *Game, action: input_control.Action, ticks: u32) void {
    while (game.player.mode != .attack or game.player.mode_ticks < ticks) {
        game.step(test_util.press(action));
    }
}

fn quiet(game: *const Game) bool {
    const state = &game.runs.bloodslash;
    for (state.shots) |shot| if (shot.state != .none) return false;
    return !state.sword.live and !state.great.live and !state.whirl.live and !state.forge.open;
}

fn wounds(game: *const Game) u3 {
    return game.statuses.stacks(Status.Carrier.mob(0), .wound);
}

test "bloodslash: the taps cut over and back in front of him, a stack a pair, a wound a cut" {
    var game = armed(1, 36);
    try t.expectEqual(combat.Weapon.bloodslash, game.player.fighter());
    tap(&game, .attack, 19);
    try t.expectEqual(@as(u3, 3), game.player.blood.stacks);
    try t.expectEqual(@as(u16, hp - 14), game.mobs.hp[0]);
    tap(&game, .attack, 40);
    try t.expectEqual(@as(u3, 3), game.player.blood.stacks);
    try t.expectEqual(@as(u16, hp - 28), game.mobs.hp[0]);
    try t.expectEqual(@as(u3, 2), wounds(&game));
    for (0..40) |_| game.step(.empty);
    try t.expect(quiet(&game));
}

test "bloodslash: the swings keep to their fixed reach, further by level, never past it" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        const reach = fight_form_vampire_bloodslash.swing_reach[level - 1];
        for ([_]i32{ reach - 6, reach + 40 }) |dx| {
            var game = armed(level, dx);
            tap(&game, .attack, 40);
            try t.expectEqual(dx < reach, game.mobs.hp[0] < hp);
        }
    }
}

test "bloodslash: level 3's backhand runs on into a thrust, a third cut" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = armed(level, 36);
        tap(&game, .attack, 19);
        const once = game.mobs.hp[0];
        tap(&game, .attack, 40);
        const cuts: u3 = if (level == 3) 3 else 2;
        try t.expect(game.mobs.hp[0] < once);
        try t.expectEqual(cuts, wounds(&game));
    }
}

test "bloodslash: an empty shield never costs hp: a dry blade half as deep, no forge, no whirl" {
    var game = armed(1, 36);
    game.player.blood = .{};
    const health_was = game.vitals.health;
    tap(&game, .attack, 40);
    try t.expectEqual(@as(u16, hp - 7), game.mobs.hp[0]);
    try t.expectEqual(health_was, game.vitals.health);
    const left = game.mobs.hp[0];
    for ([_]input_control.Action{ .attack, .heavy }, [_]usize{ 60, 1 }) |action, held| {
        var refused = false;
        game.mobs.pos[0][0] += fixed.from_px(.{ 300, 0 })[0];
        for (0..held) |_| {
            game.step(test_util.press(action));
            refused = refused or game.sounds.contains(.tired);
        }
        try t.expect(refused);
        for (0..60) |_| game.step(.empty);
    }
    try t.expectEqual(health_was, game.vitals.health);
    try t.expectEqual(left, game.mobs.hp[0]);
}

test "bloodslash: the forge let go full costs two stacks and goes through every mob in its lane" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = armed(level, 60);
        hold_to(&game, .attack, full + 4);
        try t.expectEqual(combat.Move.channel, game.player.move);
        try t.expect(game.runs.bloodslash.forge.grow == 1);
        const stacks = game.player.blood.stacks;
        game.step(.empty);
        try t.expectEqual(combat.Move.channeled, game.player.move);
        try t.expectEqual(stacks - 1, game.player.blood.stacks);
        for (0..60) |_| game.step(.empty);
        try t.expectEqual(hp - combat.leveled(50, level - 1), game.mobs.hp[0]);
        for (0..60) |_| game.step(.empty);
        try t.expect(quiet(&game));
    }
}

test "bloodslash: further by level: the great sword reaches past what the first level can" {
    for ([_]u2{ 1, 2, 3 }, [_]i32{ 84, 124, 160 }) |level, reach| {
        for ([_]i32{ reach - 4, reach + 24 }) |dx| {
            var game = armed(level, 60);
            @memset(&game.solid, false);
            game.mobs.pos[0][0] += fixed.from_px(.{ dx - 60, 0 })[0];
            hold_to(&game, .attack, full);
            for (0..60) |_| game.step(.empty);
            try t.expectEqual(dx < reach, game.mobs.hp[0] < hp);
        }
    }
}

test "bloodslash: the forge let go early is the sword's swing out of the circle, no second stack" {
    var game = armed(3, 36);
    hold_to(&game, .attack, full / 2);
    try t.expect(game.runs.bloodslash.forge.open);
    game.step(.empty);
    try t.expectEqual(combat.Move.light1, game.player.move);
    for (0..30) |_| game.step(.empty);
    try t.expectEqual(@as(u3, 3), game.player.blood.stacks);
    try t.expectEqual(hp - combat.leveled(14, 2), game.mobs.hp[0]);
    try t.expect(!game.runs.bloodslash.great.live);
}

test "bloodslash: a wall ends the great sword's flight, nothing behind it is hit" {
    var game = armed(3, 100);
    test_util.wall_by(&game, .{ -1, 0 }, 3);
    hold_to(&game, .attack, full);
    for (0..80) |_| game.step(.empty);
    try t.expectEqual(@as(u16, hp), game.mobs.hp[0]);
    try t.expect(quiet(&game));
}

test "bloodslash: the whirl cuts all round him, once a turn a mob, for a stack" {
    for ([_]@Vector(2, i32){ .{ 28, 0 }, .{ -28, 0 }, .{ 0, 18 }, .{ 0, -18 } }) |way| {
        var game = armed(1, 28);
        game.mobs.pos[0] += fixed.from_px(way - @Vector(2, i32){ 28, 0 });
        tap(&game, .heavy, 110);
        const lost = hp - game.mobs.hp[0];
        const cuts = lost / fight_form_vampire_bloodslash.moves.heavy.damage;
        try t.expect(cuts >= 1 and cuts <= 2);
        try t.expect(quiet(&game));
        try t.expect(game.player.blood.stacks >= 2);
    }
}

test "bloodslash: held the whirl goes on, a stack a second, four seconds at most" {
    var game = armed(3, 40);
    game.mobs.pos[0][0] += fixed.from_px(.{ 400, 0 })[0];
    game.player.blood.stacks = 5;
    const from = game.player.pos;
    var ticks: usize = 0;
    var held = test_util.press(.heavy);
    held.insert(.down);
    while (game.player.mode != .attack or game.player.move != .charged) : (ticks += 1) {
        game.step(held);
        try t.expect(ticks < 300);
    }
    const most = fight_form_vampire_bloodslash.whirl_most;
    try t.expect(ticks >= most and ticks <= most + 20);
    // four paid, one leaked: it ends as the shield is empty
    try t.expectEqual(@as(u3, 0), game.player.blood.stacks);
    try t.expect(@reduce(.And, game.player.pos == from));
}

test "bloodslash: let go full every blade flies out and sticks; level 1's only vanish" {
    for ([_]u2{ 1, 2, 3 }, [_]usize{ 0, 7, 9 }) |level, shot| {
        var game = armed(level, 40);
        game.mobs.pos[0][0] += fixed.from_px(.{ 400, 0 })[0];
        hold_to(&game, .heavy, full + 2);
        game.step(.empty);
        try t.expectEqual(combat.Move.charged, game.player.move);
        var out: usize = 0;
        for (game.runs.bloodslash.shots) |blade| out += @intFromBool(blade.state != .none);
        try t.expectEqual(shot, out);
        try t.expect(!game.runs.bloodslash.whirl.live);
        for (0..60) |_| game.step(.empty);
        try t.expect(quiet(&game));
    }
}

test "bloodslash: a shot blade hits what stands past the orbit" {
    var game = armed(3, 96);
    @memset(&game.solid, false);
    hold_to(&game, .heavy, full + 2);
    try t.expectEqual(@as(u16, hp), game.mobs.hp[0]);
    for (0..60) |_| game.step(.empty);
    try t.expect(game.mobs.hp[0] < hp);
    try t.expect(wounds(&game) > 0);
}

test "bloodslash: a hold let go short goes on as the pressed whirl, never a second start" {
    var game = armed(2, 34);
    hold_to(&game, .heavy, 30);
    const turned = game.runs.bloodslash.whirl.k;
    game.step(.empty);
    try t.expectEqual(combat.Move.heavy, game.player.move);
    try t.expect(game.runs.bloodslash.whirl.k == turned + 1);
    try t.expectEqual(@as(u3, 3), game.player.blood.stacks);
    var ticks: usize = 0;
    while (game.player.mode == .attack) : (ticks += 1) {
        game.step(.empty);
        try t.expect(ticks < 90);
    }
    try t.expect(!game.runs.bloodslash.whirl.live);
}

const Cut = enum { blow, roll, change, respawn, swap, felled };

test "bloodslash: every move cut short leaves nothing hanging" {
    const Case = struct { action: input_control.Action, ticks: usize };
    const cases = [_]Case{
        .{ .action = .attack, .ticks = 6 },        .{ .action = .attack, .ticks = full / 2 },
        .{ .action = .attack, .ticks = full + 8 }, .{ .action = .heavy, .ticks = 30 },
        .{ .action = .heavy, .ticks = full + 20 },
    };
    for (cases) |case| for (std.enums.values(Cut)) |way| {
        var game = armed(3, 40);
        game.skilltree.set_blade_level(.bats, 1);
        hold(&game, case.action, case.ticks);
        switch (way) {
            .blow => game.hurt_player(4, game.player.feet_middle() + fixed.from_px(.{ 9, 0 })),
            .roll => {
                game.step(.empty);
                for (0..30) |_| game.step(test_util.press(.roll));
            },
            .change => game.player.form = .human,
            .respawn => game.respawn(),
            .swap => {
                game.step(.empty);
                game.player.set_mode(.idle);
                game.player.sets.set = .batcall;
            },
            .felled => game.mobs.hp[0] = 1,
        }
        for (0..160) |_| game.step(.empty);
        try t.expect(quiet(&game));
        try t.expect(game.player.mode != .attack);
        try t.expectEqual((Focus{}).clear, game.juice.focus.clear);
    };
}
