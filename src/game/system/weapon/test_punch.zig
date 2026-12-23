//! the punch driven through the real game: the ram by stage, its waves, the counter, its window

const std = @import("std");
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const input_control = @import("../../input/control.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const stance = @import("../../art/form/cyborg/punch/stance.zig");
const entity_mob = @import("../../entity/mob.zig");
const Status = @import("../../entity/Status.zig");
const test_util = @import("../test_util.zig");
const t = std.testing;

const Foe = struct { ahead: i32, kind: entity_mob.Kind = .crab };

// him on open ground with the punch at `level`, still foes that far ahead of him
fn start(level: u2, comptime foes: []const Foe) Game {
    var game: Game = Game.init();
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.tools.insert(.overdrive_punch);
    game.skilltree.set_blade_level(.punch, level);
    game.player.arms.held = .punch;
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    game.player.dir = .right;
    var homes: [foes.len][2]i32 = undefined;
    var kinds: [foes.len]entity_mob.Kind = undefined;
    for (foes, &homes, &kinds) |one, *home, *kind| {
        const px = fixed.px(at);
        home.* = .{ px[0] + one.ahead - 8, px[1] - 12 };
        kind.* = one.kind;
    }
    test_util.arena(&game, &homes, &kinds);
    for (0..foes.len) |i| test_util.still(&game, i);
    return game;
}

fn run(game: *Game, action: ?input_control.Action, ticks: usize) void {
    for (0..ticks) |_| {
        for (0..game.mobs.n) |i| if (game.mobs.state[i] == .patrol) test_util.still(game, i);
        game.step(if (action) |own| .initOne(own) else .empty);
    }
}

fn let_go_at(game: *Game, stage: u3) void {
    run(game, .attack, if (stage == 0) 2 else load.at[stage - 1] + 1);
    run(game, null, 1);
}

fn live_waves(game: *const Game) usize {
    var n: usize = 0;
    for (&game.runs.punch.waves) |*wave| n += @intFromBool(wave.live);
    return n;
}

fn breath(game: *const Game, i: usize) u16 {
    return game.statuses.breath.left[@backingInt(Status.Carrier.mob(i))];
}

fn lift(game: *Game, i: usize, ticks: u16) void {
    game.mobs.state[i] = .windup;
    game.mobs.timer[i] = @intCast(ticks);
}

test "punch: a stage hits once more than its number and sends as many waves, more harm each" {
    inline for (.{ .crab, .banger }) |kind| {
        var before: u32 = 0;
        for (0..load.stages + 1) |stage| {
            var game = start(3, &.{.{ .ahead = 24, .kind = kind }});
            game.mobs.hp[0] = 60000;
            let_go_at(&game, @intCast(stage));
            var hits: usize = 0;
            var most: usize = 0;
            var harm: u32 = 0;
            for (0..stance.rows[stage].end * stance.frame_ticks) |_| {
                const old = game.mobs.hp[0];
                run(&game, null, 1);
                const taken = old - game.mobs.hp[0];
                harm += taken;
                hits += @intFromBool(taken > 0);
                most = @max(most, live_waves(&game));
            }
            try t.expectEqual(stage, most);
            try t.expect(hits >= stage + 1 or stage == 0 and hits == 2);
            try t.expect(harm > before);
            before = harm;
        }
    }
}

test "punch: a wave runs on and hits a crab the fist can not reach; a small foe flies far" {
    var game = start(1, &.{ .{ .ahead = 24 }, .{ .ahead = 74 } });
    for (0..2) |i| game.mobs.hp[i] = 60000;
    const stood = game.mobs.middle(0)[0];
    let_go_at(&game, 1);
    run(&game, null, 60);
    try t.expect(game.mobs.hp[1] < 60000);
    try t.expect(game.mobs.middle(0)[0] - stood > fixed.sub(15));
}

test "punch: into a lifted weapon it takes a second a level and the blow never comes, else one" {
    inline for (.{ .crab, .banger }) |kind| for (1..4) |level| {
        var game = start(@intCast(level), &.{.{ .ahead = 24, .kind = kind }});
        game.mobs.hp[0] = 60000;
        const whole = game.vitals.health;
        lift(&game, 0, 18);
        run(&game, .heavy, 1);
        run(&game, null, 15);
        const left = breath(&game, 0);
        try t.expect(left > level * 60 - 6 and left <= level * 60);
        for (0..level * 60 - 6) |_| {
            run(&game, null, 1);
            try t.expect(game.mobs.state[0] != .windup and game.mobs.state[0] != .lunge);
        }
        try t.expectEqual(whole, game.vitals.health);

        var early = start(@intCast(level), &.{.{ .ahead = 24, .kind = kind }});
        early.mobs.hp[0] = 60000;
        run(&early, .heavy, 1);
        run(&early, null, 15);
        try t.expect(breath(&early, 0) > 0 and breath(&early, 0) <= 60);
        try t.expect(early.mobs.hp[0] > game.mobs.hp[0]);
    };
}

test "punch: a press 14 ticks after the claw lifts still wins" {
    var game = start(3, &.{.{ .ahead = 24 }});
    game.mobs.hp[0] = 60000;
    const whole = game.vitals.health;
    lift(&game, 0, 20);
    run(&game, null, 14);
    run(&game, .heavy, 1);
    run(&game, null, 16);
    try t.expect(breath(&game, 0) > 120);
    try t.expectEqual(whole, game.vitals.health);
}

test "punch: the third level's gust takes a breath of who stands behind" {
    for (2..4) |level| {
        var game = start(@intCast(level), &.{ .{ .ahead = 24 }, .{ .ahead = 56 } });
        for (0..2) |i| game.mobs.hp[i] = 60000;
        lift(&game, 0, 18);
        run(&game, .heavy, 1);
        run(&game, null, 15);
        try t.expectEqual(level == 3, breath(&game, 1) > 0);
    }
}

test "under the raised fist he walks on every way, whole, and a tap never shows it" {
    const player_look = @import("../../player/look.zig");
    const arm_band = @import("../../art/form/cyborg/arm_band.zig");
    const ways = [_]input_control.Action{ .right, .left, .up, .down };
    for (ways) |way| {
        var game = start(3, &.{});
        run(&game, .attack, load.shown_from - 1);
        try t.expect(player_look.loading(&game.player) == null);
        run(&game, .attack, 1);
        try t.expectEqual(arm_band.cell, player_look.strip(&game.player).w);
        var frames: std.StaticBitSet(8) = .empty;
        for (0..60) |_| {
            game.step(.initMany(&.{ .attack, way }));
            try t.expect(player_look.loading(&game.player) != null);
            try t.expectEqual(way == .left, player_look.strip(&game.player).flip);
            frames.set(player_look.frame(&game.player));
        }
        try t.expectEqual(@as(usize, 8), frames.count());
    }
}
