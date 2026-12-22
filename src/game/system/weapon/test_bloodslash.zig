//! tests: Bloodslash: what each move hits and costs, its levels, everything that cuts one short

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Status = @import("../../entity/Status.zig");
const Focus = @import("../../fx/Focus.zig");
const fight_form_vampire_bloodslash = @import("../../fight/form/vampire/bloodslash.zig");
const input_control = @import("../../input/control.zig");
const health = @import("../../player/health.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const flying_sword = @import("../../art/form/vampire/flying_sword.zig");
const blades = @import("../../art/form/vampire/blades.zig");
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
    // never opened: no riposte takes a tap
    game.mobs.poise[0] = 100;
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
    return !state.slashes.live and !state.great.live and !state.whirl.live and !state.forge.open;
}

fn wounds(game: *const Game) u3 {
    return game.statuses.stacks(Status.Carrier.mob(0), .wound);
}

// taps `count` times, `every` ticks apart
fn mash(game: *Game, count: usize, every: usize) void {
    for (0..count) |_| tap(game, .attack, every - 1);
}

test "bloodslash: a string of three slashes costs a stack, each cuts once and wounds" {
    var game = armed(1, 30);
    for ([_]u16{ 14, 28, 48 }) |lost| {
        tap(&game, .attack, 19);
        try t.expectEqual(@as(u16, hp) - lost, game.mobs.hp[0]);
    }
    try t.expectEqual(@as(u3, 3), game.player.blood.stacks);
    try t.expectEqual(@as(u3, 3), wounds(&game));
    // level 1 has no storm: the fourth is the first again, a new string
    tap(&game, .attack, 1);
    try t.expectEqual(combat.Move.light1, game.player.move);
    try t.expectEqual(@as(u3, 2), game.player.blood.stacks);
    for (0..60) |_| game.step(.empty);
    try t.expect(quiet(&game));
}

test "bloodslash: the slashes reach what their level's blades do, each way, never past it" {
    for ([_]u2{ 1, 2, 3 }) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        const side: flying_sword.Side = switch (dir) {
            .right, .left => .side,
            .down => .down,
            .up => .up,
        };
        const reach = flying_sword.reaches[level - 1].get(side);
        for ([_]bool{ true, false }) |within| {
            var game = armed(level, 0);
            game.player.dir = dir;
            const body = game.mobs.body_of(0);
            const across: i32 = switch (dir) {
                .right, .left => body[2],
                .down, .up => body[3],
            };
            // its near side just before the tips' end, or past it
            const near = if (within) reach - 3 else reach + 3;
            const far = near + @divTrunc(across + 1, 2);
            const off = game.player.feet_middle() - fixed.middle(body);
            game.mobs.pos[0] += off + fixed.from_px(dir.way() * @as(@Vector(2, i32), @splat(far)));
            tap(&game, .attack, 16);
            try t.expectEqual(within, game.mobs.hp[0] < hp);
        }
    };
}

test "bloodslash: the stick walks him slowly through every slash and the storm, facing kept" {
    var game = armed(3, 30);
    game.mobs.pos[0][0] += fixed.from_px(.{ 300, 0 })[0];
    var moves: std.EnumSet(combat.Move) = .empty;
    for (0..160) |tick| {
        // up and back down: he stays clear of what stands about
        const down = tick / 20 % 2 == 1;
        var input = test_util.press(if (down) .down else .up);
        if (tick % 12 == 0) input.insert(.attack);
        const was = game.player.feet_middle();
        const fought = game.player.mode == .attack;
        const move = game.player.move;
        const dir = game.player.dir;
        game.step(input);
        if (!fought or game.player.mode != .attack or game.player.move != move) continue;
        moves.insert(move);
        const walked = game.player.feet_middle() - was;
        const slow = fixed.sub(0.5);
        try t.expectEqual(@Vector(2, i32){ 0, if (down) slow else -slow }, walked);
        try t.expectEqual(dir, game.player.dir);
    }
    for ([_]combat.Move{ .light1, .light2, .light3, .flurry }) |move| {
        try t.expect(moves.contains(move));
    }
}

// a string and on into the storm, then `taps` more
fn storm(game: *Game, taps: usize) void {
    mash(game, 4, 20);
    mash(game, taps, 8);
}

test "bloodslash: from level 2 the storm breaks after the third slash, on while he taps" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = armed(level, 30);
        game.player.blood.stacks = 5;
        mash(&game, 3, 20);
        const before = game.mobs.hp[0];
        mash(&game, 1, 8);
        try t.expectEqual(level > 1, game.player.move == .flurry);
        if (level == 1) continue;
        for (0..15) |_| {
            test_util.still(&game, 0);
            mash(&game, 1, 8);
            try t.expectEqual(combat.Move.flurry, game.player.move);
        }
        // more a second than the slashes, more at level 3
        try t.expect(before - game.mobs.hp[0] > @as(u16, 70) + 20 * @as(u16, level - 2));
        // no tap for a while: its last cut, then he stands
        var ticks: usize = 0;
        while (game.player.move != .finisher) : (ticks += 1) game.step(.empty);
        try t.expect(ticks <= fight_form_vampire_bloodslash.storm_window);
        for (0..60) |_| game.step(.empty);
        try t.expect(game.player.mode == .idle and quiet(&game));
    }
}

test "bloodslash: the storm drinks a stack a second, runs on dry, half as deep, then breathless" {
    var game = armed(3, 30);
    game.mobs.pos[0][0] += fixed.from_px(.{ 300, 0 })[0];
    game.player.blood.stacks = 2;
    storm(&game, 2);
    try t.expect(!game.runs.bloodslash.slashes.dry);
    try t.expectEqual(@as(u3, 1), game.player.blood.stacks);
    const health_was = game.vitals.health;
    mash(&game, 18, 8);
    try t.expectEqual(combat.Move.flurry, game.player.move);
    try t.expect(game.runs.bloodslash.slashes.dry);
    try t.expectEqual(@as(u3, 0), game.player.blood.stacks);
    try t.expectEqual(health_was, game.vitals.health);
    game.vitals.stamina = 0;
    game.step(.empty);
    game.step(.empty);
    try t.expectEqual(combat.Move.finisher, game.player.move);
}

test "bloodslash: a foe opened by the slashes takes the riposte, and the storm goes on from it" {
    var game = armed(2, 30);
    game.mobs.poise[0] = 2;
    game.player.blood.stacks = 5;
    mash(&game, 3, 20);
    try t.expectEqual(combat.Move.riposte, game.player.move);
    mash(&game, 2, 8);
    try t.expectEqual(combat.Move.flurry, game.player.move);
}

test "bloodslash: a crab caught in the slashes and the storm cannot strike back and end it" {
    var ended: usize = 0;
    for ([_]u2{ 2, 3 }) |level| for ([_]i32{ 18, 26, 32 }) |dx| for (0..10) |start| {
        var game = armed(level, dx);
        game.mobs.poise[0] = game.mobs.row(0).poise;
        game.player.blood.stacks = 5;
        game.vitals.stamina = health.in_parts(100);
        // free to fight from some tick of the string on
        for (0..60) |tick| {
            if (tick == start * 6) game.mobs.timer[0] = 1;
            game.step(if (tick % 20 == 0) test_util.press(.attack) else .empty);
        }
        const health_was = game.vitals.health;
        for (0..200) |tick| {
            game.step(if (tick % 8 == 0) test_util.press(.attack) else .empty);
        }
        ended += @intFromBool(game.vitals.health < health_was);
    };
    try t.expectEqual(@as(usize, 0), ended);
}

test "bloodslash: a roll or the whirl cuts the storm short at once" {
    for ([_]input_control.Action{ .roll, .heavy }) |action| {
        var game = armed(3, 30);
        game.player.blood.stacks = 5;
        storm(&game, 2);
        tap(&game, action, 2);
        try t.expect(game.player.move != .flurry or game.player.mode != .attack);
        for (0..160) |_| game.step(.empty);
        try t.expect(quiet(&game));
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
    const most = fight_form_vampire_bloodslash.whirl_most[2];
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

test "bloodslash: the whirl is wider and longer each level, pressed and held" {
    var was: [2]usize = .{ 0, 0 };
    for ([_]u2{ 1, 2, 3 }) |level| {
        const whirl = blades.whirl_of(level);
        try t.expect(level == 1 or whirl.radius >= blades.whirl_of(level - 1).radius + 8);
        for ([_]bool{ false, true }, &was) |held, *before| {
            var game = armed(level, 40);
            game.mobs.pos[0][0] += fixed.from_px(.{ 400, 0 })[0];
            var ticks: usize = 0;
            for (0..320) |tick| {
                game.player.blood.stacks = 5;
                const key = held or tick == 0;
                const ends = ticks > 0 and !game.runs.bloodslash.whirl.live;
                if (ends) break;
                game.step(if (key) test_util.press(.heavy) else .empty);
                ticks += @intFromBool(game.runs.bloodslash.whirl.live);
            }
            try t.expect(ticks > before.* + 8);
            before.* = ticks;
        }
    }
}

const Cut = enum { blow, roll, change, respawn, swap, felled };

test "bloodslash: every move cut short leaves nothing hanging" {
    const Case = struct { action: input_control.Action, ticks: usize, mash: bool = false };
    const cases = [_]Case{
        .{ .action = .attack, .ticks = 6 },        .{ .action = .attack, .ticks = full / 2 },
        .{ .action = .attack, .ticks = full + 8 }, .{ .action = .heavy, .ticks = 30 },
        .{ .action = .heavy, .ticks = full + 20 }, .{ .action = .attack, .ticks = 0, .mash = true },
    };
    for (cases) |case| for (std.enums.values(Cut)) |way| {
        var game = armed(3, 40);
        game.skilltree.set_blade_level(.bats, 1);
        if (case.mash) storm(&game, 3) else hold(&game, case.action, case.ticks);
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
