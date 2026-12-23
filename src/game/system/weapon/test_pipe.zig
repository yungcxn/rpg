//! the glass pipe driven through the real game: keys in, foes on the ground

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// the pipe in hand at `level`, one foe `px` ahead of his feet
fn facing_foe(level: u2, px: i32, big: bool) Game {
    var game: Game = Game.init();
    _ = test_util.mob_target(&game, 40);
    game.mobs.kind[0] = kind_of(&game, big);
    game.skilltree.arms_undrawn = true;
    game.skilltree.arms.set(.pipe, level);
    game.player.form = .cyborg;
    game.player.arms.held = .pipe;
    game.player.dir = .right;
    test_util.feet_at(&game, game.mobs.feet(0) - fixed.from_px(.{ px, 0 }));
    test_util.still(&game, 0);
    game.mobs.hp[0] = 10_000;
    return game;
}

fn kind_of(game: *const Game, big: bool) @TypeOf(game.mobs.kind[0]) {
    return if (big) .banger else .grazer;
}

fn run(game: *Game, keys: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| {
        test_util.still(game, 0);
        game.step(keys);
    }
}

test "pipe: two lashes lay glass, the stab breaks it set, never past the level's layers" {
    var hurt: [3]u16 = undefined;
    for ([3]u2{ 1, 2, 3 }, &hurt) |level, *harm| {
        var game = facing_foe(level, 40, false);
        const pipe = &game.runs.pipe;
        for (0..2) |_| {
            run(&game, test_util.press(.attack), 1);
            run(&game, .empty, 29);
        }
        try t.expect(pipe.coat_on(0) != null);
        try t.expect(pipe.coat_on(0).?.layers <= level);
        const before = game.mobs.hp[0];
        run(&game, test_util.press(.attack), 1);
        run(&game, .empty, 40);
        try t.expect(pipe.coat_on(0) == null);
        harm.* = @intCast(before - game.mobs.hp[0]);
    }
    try t.expect(hurt[0] < hurt[1] and hurt[0] < hurt[2]);
}

test "pipe: held beside a foe the bubble closes round it, let go it breaks; a big one is never in" {
    for ([2]bool{ false, true }) |big| {
        var game = facing_foe(1, 40, big);
        const pipe = &game.runs.pipe;
        const before = game.mobs.hp[0];
        run(&game, test_util.press(.heavy), 26);
        try t.expectEqual(!big, pipe.bubble.live and pipe.bubble.count == 1);
        run(&game, test_util.press(.heavy), 20);
        run(&game, .empty, 60);
        try t.expect(!pipe.bubble.live);
        try t.expect(game.mobs.hp[0] < before);
    }
}

test "pipe: held with none near he bats it off, it bursts on the foe far off" {
    for ([3]u2{ 1, 2, 3 }) |level| {
        var game = facing_foe(level, 90, false);
        const before = game.mobs.hp[0];
        run(&game, test_util.press(.heavy), 40);
        try t.expect(game.player.mode == .attack);
        try t.expectEqual(before, game.mobs.hp[0]);
        run(&game, .empty, 220);
        try t.expect(game.runs.pipe.ball.state == .none);
        try t.expect(game.mobs.hp[0] < before);
    }
}

test "pipe: tapped near it bursts in the face, far off it flies and lays a coat" {
    var near = facing_foe(1, 40, false);
    var far = facing_foe(1, 90, false);
    for ([2]*Game{ &near, &far }) |game| {
        const before = game.mobs.hp[0];
        run(game, test_util.press(.heavy), 1);
        run(game, .empty, 70);
        try t.expect(game.mobs.hp[0] < before);
    }
    try t.expect(near.runs.pipe.coat_on(0) == null);
    try t.expect(far.runs.pipe.coat_on(0) != null);
}

test "pipe: a roll takes him out of a lash, the whirl and the blowing, and the bubble is gone" {
    const Case = struct { key: @TypeOf(test_util.press(.attack)), held: usize, free: usize };
    for ([_]Case{
        .{ .key = test_util.press(.attack), .held = 1, .free = 21 },
        .{ .key = test_util.press(.attack), .held = 40, .free = 0 },
        .{ .key = test_util.press(.heavy), .held = 40, .free = 0 },
    }) |case| {
        var game = facing_foe(2, 40, false);
        run(&game, case.key, case.held);
        run(&game, .empty, case.free);
        try t.expect(game.player.mode == .attack);
        run(&game, test_util.press(.roll), 3);
        try t.expect(game.player.mode == .roll);
        try t.expect(!game.runs.pipe.bubble.live);
    }
}
