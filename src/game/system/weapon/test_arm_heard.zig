//! his own arm as it is heard: more joints the higher it climbs, its fingers all the way home

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");
const ArmDin = @import("Arm/Din.zig");

const arm = "own_arm";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const far_off = 300;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.arm, level);
    game.player.zombie.held.set = .arm;
    game.step(.empty);
    return game;
}

fn loop_of(game: *const Game) u16 {
    return game.sounds.held[ArmDin.slot].loop;
}

fn blow(game: *Game, log: *Log, key: Input) !void {
    try log.run(game, key, 1);
    try log.run(game, .empty, 40);
}

// who it has goes where it takes him: he is not put back
fn goes(game: *Game, log: *Log, keys: Input, ticks: usize) !void {
    for (0..ticks) |_| try log.run(game, keys, 1);
}

// one it hangs on, a blow from his end
fn dying(level: u2, log: *Log) !Game {
    var game = facing(level, 20);
    try blow(&game, log, light);
    game.mobs.hp[0] = 1;
    game.mobs.shield[0] = .{ .cracks = 3 };
    return game;
}

test "own arm heard: it reaches and shuts, each blow drives it a step up, a miss only reaches" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 24);
        var log: Log = .{};
        for (0..3) |_| try blow(&game, &log, light);
        try log.run(&game, .empty, 20);
        try log.is(if (level == 1)
            &.{ "reach", "grip", "ram", "climb1", "ram" }
        else
            &.{ "reach", "grip", "ram", "climb1", "ram", "climb2" });
    }
    var alone = facing(1, far_off);
    var silent: Log = .{};
    try blow(&alone, &silent, light);
    try silent.is(&.{"reach"});
}

test "own arm heard: he drags him, it lets go, its fingers are heard till it is back in his hand" {
    var game = facing(1, 24);
    var log: Log = .{};
    try blow(&game, &log, light);
    // he turns his back on him and goes
    try goes(&game, &log, Input.initMany(&.{ .attack, .left }), 90);
    try t.expectEqual(.dragged, game.player.zombie.arm.where);
    try t.expectEqual(@backingInt(recipe.Id.own_arm_drag_hold_1), loop_of(&game));
    // standing still nothing rubs
    try goes(&game, &log, Input.initOne(.attack), 30);
    try t.expectEqual(Held.none, loop_of(&game));
    log.n = 0;
    try log.run(&game, .empty, 2);
    try log.is(&.{"let"});
    var crawled: usize = 0;
    while (game.player.zombie.arm.where != .in_hand) : (crawled += 1) {
        try t.expect(crawled < 400);
        try log.run(&game, Input.initOne(.left), 1);
        const crawls = game.runs.arm.bones.how == .crawls;
        const loop = @backingInt(recipe.Id.own_arm_crawl_hold_1);
        try t.expectEqual(if (crawls) loop else Held.none, loop_of(&game));
    }
    try log.is(&.{ "let", "back" });
    try log.run(&game, .empty, 1);
    try t.expectEqual(Held.none, loop_of(&game));
}

test "own arm heard: far off its fingers are faint" {
    var log: Log = .{};
    var game = try dying(1, &log);
    try blow(&game, &log, light);
    while (game.runs.arm.bones.how != .crawls) try log.run(&game, .empty, 1);
    const near = game.sounds.held[ArmDin.slot].gain;
    game.player.pos += fixed.from_px(.{ -120, 0 });
    game.step(.empty);
    const far = game.sounds.held[ArmDin.slot].gain;
    try t.expect(near > far);
}

test "own arm heard: let go each level ends it its own way" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 24);
        var log: Log = .{};
        try blow(&game, &log, light);
        try goes(&game, &log, light, 80);
        log.n = 0;
        try goes(&game, &log, .empty, 45);
        try log.is(switch (level) {
            1 => &.{ "let", "back" },
            2 => &.{ "sling", "flung" },
            else => &.{ "lift", "hurl_great" },
        });
    }
}

test "own arm heard: heavy, up and down with every joint at once, the last level twice" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 24);
        var log: Log = .{};
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 200);
        try log.is(if (level == 3)
            &.{ "reach", "grip", "lift", "smash", "lift", "smash_great" }
        else
            &.{ "reach", "grip", "lift", "smash_great" });
    }
}

test "own arm heard: every sound of it plays" {
    var all: test_heard.Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        var game = facing(@intCast(level), 24);
        for (0..3) |_| try blow(&game, &log, light);
        try goes(&game, &log, Input.initMany(&.{ .attack, .left }), 80);
        try goes(&game, &log, .empty, 200);
        var other = facing(@intCast(level), 24);
        log.n = 0;
        try log.run(&other, heavy, 1);
        try log.run(&other, .empty, 200);
        // whom it hangs on dies: it comes home
        var last = try dying(@intCast(level), &log);
        try blow(&last, &log, light);
        try goes(&last, &log, .empty, 200);
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    // a level has its own way to let go, only the last one smashes twice
    try test_heard.every_word(all, arm, &.{
        .own_arm_climb2_1, .own_arm_sling_1,      .own_arm_sling_3,      .own_arm_flung_1,
        .own_arm_flung_3,  .own_arm_hurl_great_1, .own_arm_hurl_great_2, .own_arm_smash_1,
        .own_arm_smash_2,
    });
}
