//! tests: the werewolf's howl: blows draw breath in, the howl lets it all out

const std = @import("std");
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const fight_form_wolf_howl = @import("../../fight/form/wolf/howl.zig");
const entity_mob = @import("../../entity/mob.zig");
const Status = @import("../../entity/Status.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");
const ambience_call = @import("../../world/ambience/call.zig");
const call_id = @import("../../world/ambience/call_id.zig");

const t = std.testing;

// a foe `px` before him that takes a lot
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .wolf;
    game.player.beast.held.set = .howl;
    game.player.beast.held.levels.set(.howl, 1);
    game.skilltree.set_blade_level(.howl, level);
    // his level is his from the first step on
    game.step(.empty);
    return game;
}

fn run(game: *Game, key: ?input_control.Action, ticks: usize) void {
    if (key) |pressed| game.step(test_util.press(pressed));
    for (0..ticks) |_| game.step(.empty);
}

fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    for (0..ticks) |_| game.step(test_util.press(key));
}

// mob 0 with its feet `px` before his
fn stand(game: *Game, px: i32) void {
    const foot = @Vector(2, i32){ game.mobs.middle(0)[0], game.mobs.foot_y(0) };
    game.mobs.pos[0] += game.player.feet_middle() + fixed.from_px(.{ px, 0 }) - foot;
    test_util.still(game, 0);
}

fn fears(game: *const Game) usize {
    return game.statuses.stacks(.mob(0), .fearshock);
}

fn along(game: *const Game) i32 {
    return fixed.px(game.mobs.middle(0) - game.player.feet_middle())[0];
}

test "each blow that lands is a breath up to his level's most, one that misses is none" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 26);
        const most = fight_form_wolf_howl.most[level - 1];
        for (1..5) |nth| {
            stand(&game, 26);
            const rides = game.player.beast.how.count == 3 and level == 3;
            run(&game, .attack, 60);
            const wanted = if (rides) 0 else @min(nth, most);
            try t.expectEqual(wanted, game.player.beast.how.count);
        }
        game.player.beast.how.count = 1;
        stand(&game, 200);
        run(&game, .attack, 60);
        try t.expectEqual(1, game.player.beast.how.count);
        game.player.beast.drops();
        game.player.beast.struck();
        try t.expectEqual(1, game.player.beast.how.count);
    }
}

test "the howl lets out all breaths: the more, the further it comes and the longer they fear" {
    var reached: i32 = 0;
    for ([_]u2{ 0, 1, 2, 3 }) |breaths| {
        var game = facing(2, 30);
        game.player.beast.how.count = breaths;
        run(&game, .heavy, 50);
        try t.expectEqual(0, game.player.beast.how.count);
        try t.expectEqual(breaths, fears(&game));
        try t.expect(game.mobs.hp[0] < 1000);
        var far: i32 = 30;
        while (far < 200) : (far += 6) {
            game = facing(2, 30);
            game.player.beast.how.count = breaths;
            stand(&game, far);
            run(&game, .heavy, 60);
            if (game.mobs.hp[0] == 1000) break;
        }
        try t.expect(far > reached + 6);
        reached = far;
    }
}

test "who fears stands frozen till the last stack is gone, then goes on" {
    var game = facing(2, 30);
    game.player.beast.how.count = 2;
    run(&game, .heavy, 90);
    const holder = Status.Carrier.mob(0);
    try t.expect(game.statuses.is_stiff(holder));
    const state = game.mobs.timer[0];
    const at = game.mobs.pos[0];
    run(&game, null, 5);
    try t.expectEqual(at, game.mobs.pos[0]);
    try t.expectEqual(state, game.mobs.timer[0]);
    run(&game, null, 140);
    try t.expect(!game.statuses.is_stiff(holder));
    try t.expectEqual(0, fears(&game));
}

test "a small foe flies off two breaths, a big one only gives ground" {
    for ([_]entity_mob.Kind{ .grazer, .ogre }) |kind| {
        var game = facing(2, 30);
        const foot = game.mobs.middle(0);
        test_util.arena(&game, &.{fixed.px(foot)}, &.{kind});
        game.mobs.hp[0] = 1000;
        stand(&game, 40);
        const small = game.mobs.row(0).heft == .small;
        game.player.beast.how.count = 3;
        const from = game.mobs.middle(0)[0];
        var up: f32 = 0;
        run(&game, .heavy, 0);
        for (0..80) |_| {
            game.step(.empty);
            up = @max(up, game.runs.howl.lifts.height(0, game.tick));
        }
        try t.expectEqual(small, up > 10);
        try t.expect(game.mobs.middle(0)[0] > from);
        try t.expectEqual(3, fears(&game));
    }
}

test "at the third level his ribs howl behind him, with all three breaths only" {
    for ([_]u2{ 2, 3 }) |breaths| {
        var game = facing(3, 30);
        game.player.beast.how.count = breaths;
        stand(&game, -40);
        run(&game, .heavy, 60);
        try t.expectEqual(breaths == 3, game.mobs.hp[0] < 1000);
    }
}

test "held light growls: who stands before him gives ground and is not hurt" {
    var game = facing(1, 30);
    stand(&game, 30);
    const from = game.mobs.middle(0)[0];
    hold(&game, .attack, 80);
    try t.expectEqual(fight_form_wolf_howl.growls, game.player.move);
    try t.expect(game.mobs.middle(0)[0] - from > 16 * fixed.one);
    try t.expectEqual(1000, game.mobs.hp[0]);
    try t.expectEqual(0, game.player.beast.how.count);
    run(&game, null, 60);
    try t.expect(game.player.mode != .attack);
}

test "held heavy fills his chest, let go he howls it all out and shoves who is before him" {
    var game = facing(2, 30);
    stand(&game, 40);
    hold(&game, .heavy, 80);
    try t.expectEqual(3, game.player.beast.how.count);
    const from = along(&game);
    run(&game, null, 60);
    try t.expect(game.player.beast.how.count > 0);
    try t.expect(along(&game) > from + 12);
    run(&game, null, 120);
    try t.expectEqual(0, game.player.beast.how.count);
    try t.expectEqual(1000, game.mobs.hp[0]);
}

test "a dash breaks the long howl off and keeps the breath not let out" {
    var game = facing(2, 200);
    hold(&game, .heavy, 80);
    run(&game, null, 56);
    const left = game.player.beast.how.count;
    try t.expect(left > 0 and left < 3);
    game.step(test_util.press(.roll));
    run(&game, null, 80);
    try t.expectEqual(left, game.player.beast.how.count);
    try t.expect(game.player.mode != .attack);
}

test "from the second level on the long howl follows the stick, its lane with it" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 200);
        hold(&game, .heavy, 60);
        for (0..60) |_| game.step(test_util.press(.down));
        try t.expectEqual(level > 1, game.player.beast.how.lean > 0);
        var leaned = false;
        for (&game.runs.howl.lanes) |*lane| {
            leaned = leaned or (lane.off.kind == .howl and lane.way[1] > 0.1);
        }
        try t.expectEqual(level > 1, leaned);
    }
}

test "at the third level the long howl ends in a bark that strikes, before it does not" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = facing(level, 60);
        hold(&game, .heavy, 60);
        for (0..200) |_| {
            game.step(.empty);
            if (game.player.mode != .attack) break;
            stand(&game, 60);
        }
        try t.expectEqual(level == 3, game.mobs.hp[0] < 1000);
    }
}

test "his chest full at the third level he rides his howl: past the foe, thrown back over him" {
    var game = facing(3, 40);
    stand(&game, 40);
    game.player.beast.how.count = 3;
    const from = game.player.feet_middle()[0];
    run(&game, .attack, 80);
    try t.expectEqual(0, game.player.beast.how.count);
    try t.expect(game.player.feet_middle()[0] - from > 50 * fixed.one);
    try t.expect(game.mobs.hp[0] < 1000);
    try t.expectEqual(0, fears(&game));
}

// of twelve heavies at `hour` with `breaths` in him, those a fox is heard after
fn foxes(hour: f32, breaths: u2) !usize {
    var heard: usize = 0;
    for (0..12) |nth| {
        var game = facing(1, 26);
        game.counters.set_hour(hour);
        game.weather_forced = .{};
        game.mobs.n = 0;
        game.tick = @intCast(1000 + nth * 977);
        game.player.beast.how.count = breaths;
        run(&game, .heavy, 40);
        try t.expectEqual(breaths > 0, game.runs.howl.howled < 40);
        var one = false;
        for (0..260) |_| {
            game.step(.empty);
            for (game.calls.slice()) |call| {
                one = one or call.call == call_id.id(&ambience_call.fox);
            }
        }
        heard += @intFromBool(one);
    }
    return heard;
}

test "at night a far fox answers some of his howls, a bark none, by day none at all" {
    // one barks by itself now and then
    const alone = try foxes(23, 0);
    const answered = try foxes(23, 2);
    try t.expect(answered >= alone + 2 and answered <= alone + 7);
    try t.expectEqual(0, try foxes(12, 2));
}
