//! the umbrella in the real game: stabs through a row, taut and slack cloth, drops, the great one

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const Guard = @import("../../fight/Guard.zig");
const hurt = @import("../fight/hurt.zig");
const fight_form_cyborg_umbrella = @import("../../fight/form/cyborg/umbrella.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const Umbrella = @import("Umbrella.zig");
const system_weapon = @import("../weapon.zig");
const arm_sound = @import("arm_sound.zig");
const recipe = @import("recipe");

const opens = fight_form_cyborg_umbrella.opens;
const shoots = fight_form_cyborg_umbrella.shoots;
const great = fight_form_cyborg_umbrella.great;
const dirs = std.enums.values(SheetStrip.Dir);
const levels = [_]u2{ 1, 2, 3 };

fn armed(level: u2, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.arms.set(.umbrella, level);
    game.player.form = .cyborg;
    game.player.arms.held = .umbrella;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

fn wait(game: *Game, down: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| game.step(down);
}

// a blow from `ahead` px before him, minus behind; true: it hurt him
fn struck(game: *Game, kind: Guard.Kind, ahead: i32) bool {
    game.vitals.hurt_cool = 0;
    const way = game.player.dir.way() * @as(@Vector(2, i32), @splat(ahead * fixed.one));
    const from = game.player.feet_middle() + way;
    return hurt.by_mob(game.make_scene(), 5, from, kind);
}

const heavy = test_util.press(.heavy);

test "umbrella: each stab goes through as many foes as its level has, nearest first" {
    const lights = [_]combat.Move{ .light1, .light2, .light3, .light4 };
    const through = [3][4]usize{ .{ 1, 1, 1, 1 }, .{ 1, 2, 1, 2 }, .{ 1, 2, 1, 3 } };
    for (levels, through) |level, most| for (lights, most) |move, many| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 3, .{ .{ 78, 0 }, .{ 26, 0 }, .{ 50, 0 } });
        game.player.set_mode(.attack);
        game.player.follow(move);
        wait(&game, .empty, 60);
        var hits: usize = 0;
        for (game.runs.umbrella.marks) |mark| {
            hits += @intFromBool(mark.live and (mark.kind == .hit or mark.kind == .last));
        }
        try t.expectEqual(many, hits);
        // the last one hurls: whom it struck may slam the next
        if (move != .light4) for ([_]usize{ 1, 2, 0 }, 0..) |i, order| {
            try t.expectEqual(order < many, game.mobs.hp[i] < 10_000);
        };
    };
}

test "umbrella: with no foe before the point the light goes on into none" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 80, 0 }});
    game.player.set_mode(.attack);
    game.player.follow(.light4);
    wait(&game, .empty, 60);
    try t.expectEqual(@as(u16, 10_000), game.mobs.hp[0]);
}

test "umbrella: taut it keeps claw, shot and blast as drops up to the level's most, no push" {
    for (levels, Umbrella.holds) |level, most| for (dirs) |dir| {
        var game = armed(level, dir);
        const at = game.player.pos;
        const stamina = game.vitals.stamina;
        var drops: u8 = 0;
        for ([_]Guard.Kind{ .claw, .blast, .shot, .shot, .claw }, 0..) |kind, k| {
            game.step(heavy);
            try t.expectEqual(k == 0, game.player.mode_ticks == 0);
            try t.expect(!struck(&game, kind, 12));
            game.step(heavy);
            drops = @min(most, drops + @as(u8, if (kind == .blast) 2 else 1));
            try t.expectEqual(drops, game.runs.umbrella.drops);
        }
        try t.expectEqual(at, game.player.pos);
        try t.expectEqual(stamina, game.vitals.stamina);
        try t.expectEqual(.braced, game.player.arms.stance);
    };
}

test "umbrella: slack it only stops a blow, for stamina and a step back; spent it stops none" {
    for (dirs) |dir| {
        var game = armed(2, dir);
        wait(&game, heavy, Umbrella.taut_ticks + 1);
        const stamina = game.vitals.stamina;
        const at = game.player.pos;
        try t.expect(!struck(&game, .claw, 12));
        wait(&game, heavy, 3);
        try t.expect(game.vitals.stamina < stamina);
        try t.expectEqual(@as(u8, 0), game.runs.umbrella.drops);
        try t.expectEqual(.heels, game.player.arms.stance);
        const went = (game.player.pos - at) * dir.way();
        try t.expect(@reduce(.Add, went) < 0);
        try t.expectEqual(opens, game.player.move);
        game.vitals.stamina = 0;
        game.step(heavy);
        try t.expect(struck(&game, .claw, 12));
        game.step(heavy);
        try t.expect(game.player.mode != .attack and game.player.arms.stance == .none);
    }
}

test "umbrella: a blow in the back passes even the taut cloth and washes the drops off" {
    var game = armed(3, .right);
    game.step(heavy);
    try t.expect(!struck(&game, .blast, 12));
    game.step(heavy);
    try t.expectEqual(@as(u8, 2), game.runs.umbrella.drops);
    try t.expect(struck(&game, .claw, -12));
    game.step(heavy);
    try t.expectEqual(@as(u8, 0), game.runs.umbrella.drops);
}

test "umbrella: light as he holds is a twirl once it was slack for a while, never a stab" {
    var game = armed(2, .right);
    var both = heavy;
    both.insert(.attack);
    wait(&game, heavy, Umbrella.taut_ticks + 6);
    wait(&game, both, 2);
    try t.expectEqual(@as(u8, 0), game.runs.umbrella.taut);
    wait(&game, heavy, Umbrella.slack_ticks);
    try t.expectEqual(@as(u8, 0), game.runs.umbrella.taut);
    game.step(both);
    try t.expectEqual(Umbrella.taut_ticks, game.runs.umbrella.taut);
    try t.expect(game.runs.umbrella.twirled and !struck(&game, .claw, 12));
    wait(&game, heavy, 4);
    try t.expectEqual(@as(u8, 1), game.runs.umbrella.drops);
    try t.expectEqual(opens, game.player.move);
}

test "umbrella: however he mashes, the cloth is taut a third of the time at most" {
    const span = 600;
    for (2..40) |every| for ([_]usize{ 1, every / 2, every - 1 }) |down| {
        for ([_]bool{ false, true }) |light| {
            var game = armed(3, .right);
            var taut: usize = 0;
            for (0..span) |tick| {
                var keys: input_control.Actions = .empty;
                if (light) keys.insert(.heavy);
                if (tick % every < down) keys.insert(if (light) .attack else .heavy);
                game.step(keys);
                taut += @intFromBool(game.player.arms.guard.answer == .catches);
            }
            try t.expect(taut * 3 <= span + 3 * Umbrella.taut_ticks);
        }
    };
}

// opened, `n` blows kept
fn filled(level: u2, dir: SheetStrip.Dir, n: usize) Game {
    var game = armed(level, dir);
    game.step(heavy);
    for (0..n) |_| {
        std.debug.assert(!struck(&game, .claw, 12));
        game.step(heavy);
    }
    std.debug.assert(game.runs.umbrella.drops == n);
    return game;
}

test "umbrella: let go it stays taut to its end, then the drops go one by one" {
    for (levels, [_]usize{ 1, 3, 4 }) |level, n| for (dirs) |dir| {
        var game = filled(level, dir, n);
        test_wheel.placed(&game, .banger, 1, .{.{ 70, 0 }});
        game.step(.empty);
        try t.expectEqual(shoots, game.player.move);
        try t.expectEqual(.catches, game.player.arms.guard.answer);
        var left = n;
        for (0..120) |_| {
            const before = game.runs.umbrella.drops;
            game.step(.empty);
            const now = game.runs.umbrella.drops;
            try t.expect(before - now <= 1);
            left -= before - now;
        }
        try t.expectEqual(@as(usize, 0), left);
        const harm = (13 + @as(u16, level)) * @as(u16, @intCast(n));
        try t.expectEqual(10_000 - harm, game.mobs.hp[0]);
        try t.expect(game.player.mode != .attack);
    };
}

test "umbrella: the stick turns him as it claps shut, he shoots the one behind him" {
    var game = filled(1, .right, 1);
    test_wheel.placed(&game, .banger, 1, .{.{ -60, 0 }});
    wait(&game, test_util.press(.left), 40);
    try t.expectEqual(.left, game.player.dir);
    wait(&game, .empty, 40);
    try t.expectEqual(@as(u16, 10_000 - 14), game.mobs.hp[0]);
}

test "umbrella: five drops melt into the great one: through the small, open in the big" {
    for (dirs) |dir| {
        var game = filled(3, dir, 5);
        test_wheel.placed(&game, .crab, 1, .{.{ 40, 0 }});
        wait(&game, .empty, 20);
        try t.expectEqual(great, game.player.move);
        wait(&game, .empty, 80);
        try t.expectEqual(@as(u8, 0), game.runs.umbrella.drops);
        try t.expect(game.mobs.hp[0] <= 10_000 - 16);
        try t.expectEqual(.none, game.runs.umbrella.flight.great.phase);
        var big = filled(3, dir, 5);
        test_wheel.placed(&big, .banger, 1, .{.{ 80, 0 }});
        wait(&big, .empty, 120);
        try t.expectEqual(@as(u16, 10_000 - 46), big.mobs.hp[0]);
    }
}

test "umbrella: a foe closer than its tip is struck too, by a drop and by the great one" {
    for ([_]usize{ 1, 5 }) |n| {
        var game = filled(3, .right, n);
        test_wheel.placed(&game, .banger, 1, .{.{ 14, 0 }});
        wait(&game, .empty, 100);
        try t.expect(game.mobs.hp[0] < 10_000);
    }
}

test "umbrella: put away or hurt with drops on it nothing of them is left, no stance either" {
    var game = filled(3, .right, 3);
    game.player.set_mode(.idle);
    game.player.arms.held = .staff;
    game.step(.empty);
    try t.expectEqual(@as(u8, 0), game.runs.umbrella.drops);
    try t.expectEqual(.none, game.player.arms.stance);
}

test "umbrella: a reset ends what it holds and all that flies, the next opening is a fresh one" {
    for ([_]usize{ 3, 5 }) |n| {
        var game = filled(3, .right, n);
        wait(&game, .empty, 34);
        const state = &game.runs.umbrella;
        try t.expect(state.flight.drops[0].live or state.flight.great.phase != .none);
        system_weapon.reset(game.make_scene(), &game.runs);
        try t.expect(!state.awake and state.drops == 0 and state.taut == 0);
        for (&state.flight.drops) |*drop| try t.expect(!drop.live);
        try t.expectEqual(.none, state.flight.great.phase);
        for (&state.marks) |*mark| try t.expect(!mark.live);
        try t.expectEqual(.none, game.player.arms.stance);
        game.player.set_mode(.idle);
        wait(&game, heavy, 2);
        try t.expect(state.taut > 0 and state.drops == 0);
    }
}

const Heard = std.EnumSet(recipe.Id);

fn ours(sound: recipe.Id) bool {
    return std.mem.startsWith(u8, @tagName(sound), "cyborg_umbrella_");
}

fn listens(game: *Game, keys: input_control.Actions, set: *Heard) !void {
    game.step(keys);
    for (game.sounds.slice()) |entry| if (ours(entry.sound)) {
        try t.expect(entry.gain <= arm_sound.set_gain);
        set.insert(entry.sound);
    };
    for (game.sounds.held) |want| {
        if (want.gain == 0) continue;
        const sound: recipe.Id = @fromBackingInt(want.loop);
        if (ours(sound)) set.insert(sound);
    }
}

const Play = struct {
    // px ahead of him
    foes: []const i32 = &.{},
    big: bool = false,
    // the four stabs, else the cloth
    stabs: bool = false,
    // blows on the taut cloth, one more on the slack one, light as he holds
    kept: usize = 0,
    blocked: bool = false,
    twirls: bool = false,
};
const plays = [_]Play{
    .{ .stabs = true, .foes = &.{26} },
    .{ .stabs = true, .foes = &.{ 26, 50, 74 } },
    .{ .foes = &.{70}, .kept = 1, .blocked = true },
    .{ .foes = &.{70}, .big = true, .kept = 3, .twirls = true },
    .{ .foes = &.{70}, .big = true, .kept = 4 },
    .{ .foes = &.{ 40, 90 }, .kept = 5 },
    .{ .foes = &.{90}, .big = true, .kept = 5 },
};

fn placed(game: *Game, play: Play) void {
    const kind: @TypeOf(game.mobs.kind[0]) = if (play.big) .banger else .crab;
    const at = play.foes;
    switch (at.len) {
        1 => test_wheel.placed(game, kind, 1, .{.{ at[0], 0 }}),
        2 => test_wheel.placed(game, kind, 2, .{ .{ at[0], 0 }, .{ at[1], 0 } }),
        else => test_wheel.placed(game, kind, 3, .{ .{ at[0], 0 }, .{ at[1], 0 }, .{ at[2], 0 } }),
    }
}

fn plays_out(level: u2, play: Play, set: *Heard) !void {
    if (play.stabs) for ([_]combat.Move{ .light1, .light2, .light3, .light4 }) |move| {
        var game = armed(level, .right);
        placed(&game, play);
        game.player.set_mode(.attack);
        game.player.follow(move);
        for (0..60) |_| try listens(&game, .empty, set);
    };
    if (play.stabs) return;
    var game = armed(level, .right);
    placed(&game, play);
    try listens(&game, heavy, set);
    for (0..play.kept) |_| {
        _ = struck(&game, .claw, 12);
        try listens(&game, heavy, set);
    }
    for (0..50) |tick| {
        if (play.blocked and tick == 20) _ = struck(&game, .claw, 12);
        var keys = heavy;
        if (play.twirls and tick == 40) keys.insert(.attack);
        try listens(&game, keys, set);
    }
    for (0..160) |_| try listens(&game, .empty, set);
}

// a cloth of one drop fills with every blow and shoots only one, the light goes through a second
// foe from level 2 on, only the third melts and blooms; the great blow stands in for a second take
const never = [_]recipe.Id{
    .cyborg_umbrella_caught_great_1, .cyborg_umbrella_last_1,       .cyborg_umbrella_hit3_1,
    .cyborg_umbrella_hit3_1_b,       .cyborg_umbrella_melt_1,       .cyborg_umbrella_melt_2,
    .cyborg_umbrella_shot_great_1,   .cyborg_umbrella_shot_great_2, .cyborg_umbrella_flower_1,
    .cyborg_umbrella_flower_2,       .cyborg_umbrella_hit2_1_b,     .cyborg_umbrella_hit3_2_b,
};

test "umbrella: every sound is heard, a level only its own, never over the arm's gain" {
    var all: Heard = .empty;
    for (levels) |level| {
        var heard: Heard = .empty;
        for (plays) |play| try plays_out(level, play, &heard);
        var each = heard.iterator();
        while (each.next()) |sound| {
            const own = std.mem.trimEnd(u8, @tagName(sound), "_b");
            const digit = own[own.len - 1];
            if (std.ascii.isDigit(digit)) try t.expectEqual('0' + @as(u8, level), digit);
        }
        all.setUnion(heard);
    }
    var missing: usize = 0;
    for (std.enums.values(recipe.Id)) |sound| {
        if (!ours(sound)) continue;
        const silent = std.mem.findScalar(recipe.Id, &never, sound) != null;
        if (all.contains(sound) != silent) continue;
        std.debug.print("M {s}: {t}\n", .{ if (silent) "heard now" else "never heard", sound });
        missing += 1;
    }
    try t.expectEqual(0, missing);
}
