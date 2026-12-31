//! the gallows heard: a hanging in its order, the drum stops, one stroke if nothing else came

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const fight_form_zombie_gallows = @import("../../fight/form/zombie/gallows.zig");
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");
const GallowsDin = @import("Gallows/Din.zig");

const own = fight_form_zombie_gallows;
const arm = "drum_gallows";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const far_off = 300;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.gallows, level);
    game.player.zombie.held.set = .gallows;
    game.step(.empty);
    return game;
}

// who hangs there goes where the rope goes: he is not put back
fn goes(game: *Game, log: *Log, keys: Input, ticks: usize) !void {
    for (0..ticks) |_| {
        game.vitals.health = 200;
        try log.run(game, keys, 1);
    }
}

fn loop_of(game: *const Game) u16 {
    return game.sounds.held[GallowsDin.slot].loop;
}

test "drum gallows heard: the winch, the rope runs, it is at its end, up with him" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 48);
        var log: Log = .{};
        try goes(&game, &log, light, 1);
        try goes(&game, &log, .empty, 100);
        try log.is(&.{ "whip", "throw", "close1", "up" });
    }
    var alone = facing(1, far_off);
    var log: Log = .{};
    try goes(&alone, &log, light, 1);
    try goes(&alone, &log, .empty, 100);
    try log.is(&.{ "whip", "throw", "reel" });
}

test "drum gallows heard: a low roll as they swing, a stroke as they go by, then it is still" {
    const loops = [_]recipe.Id{
        .drum_gallows_sway_hold_1, .drum_gallows_sway_hold_2, .drum_gallows_sway_hold_3,
    };
    for (1..4) |level| {
        var game = facing(@intCast(level), far_off);
        var log: Log = .{};
        try goes(&game, &log, light, 1);
        try goes(&game, &log, Input.initOne(.attack), 60);
        try t.expectEqual(own.sways, game.player.move);
        try t.expectEqual(@backingInt(loops[level - 1]), loop_of(&game));
        try goes(&game, &log, .empty, 60);
        try t.expectEqual(Held.none, loop_of(&game));
        try log.is(&.{ "whip", "pass1", "pass1", "still" });
    }
}

test "drum gallows heard: the roll stops as he lets go, in the silence the floor falls" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 48);
        var log: Log = .{};
        try goes(&game, &log, light, 1);
        try goes(&game, &log, .empty, 100);
        log.n = 0;
        try goes(&game, &log, heavy, 1);
        try goes(&game, &log, .empty, 150);
        try log.is(&.{ "round", "let", "reel", "land1_great" });
    }
}

fn runs_out(game: *Game, log: *Log) !void {
    try goes(game, log, heavy, 1);
    try goes(game, log, Input.initOne(.heavy), own.winds + 2);
    for (0..1500) |_| {
        if (game.player.move != own.runs_out) break;
        try goes(game, log, Input.initOne(.heavy), 1);
    }
}

test "drum gallows heard: held, hands over the boards, and one stroke once nothing else comes" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 80);
        var log: Log = .{};
        try runs_out(&game, &log);
        try goes(&game, &log, .empty, 100);
        errdefer for (log.said[0..log.n]) |word| std.debug.print("M {s}\n", .{word});
        for ([_][]const u8{ "lift", "plant", "drop" }, log.said[0..3]) |word, said| {
            try t.expectEqualStrings(word, said);
        }
        try t.expectEqual(0, log.count("round"));
        for ([_][]const u8{ "hand", "leap", "seize", "pull" }) |word| {
            try t.expect(log.count(word) >= level);
        }
        // a run each, the drum answers the last one alone
        try t.expectEqual(level, log.count("rend1_great"));
        try t.expectEqual(1, log.count("answer"));
        try t.expectEqualStrings("answer", log.said[log.n - 1]);
        try t.expectEqual(1, log.count("free"));
        try t.expectEqual(1, log.count("home"));
    }
}

test "drum gallows heard: he throws again at once, no stroke comes into it" {
    var game = facing(1, 80);
    var log: Log = .{};
    try runs_out(&game, &log);
    try goes(&game, &log, .empty, 36);
    try goes(&game, &log, light, 1);
    try goes(&game, &log, .empty, 100);
    try t.expectEqual(1, log.count("rend1_great"));
    try t.expect(log.count("whip") > 0);
    try t.expectEqual(0, log.count("answer"));
}

// a noose for each of `hung`, one more stands there
fn fills(level: u2, hung: u8, log: *Log) !Game {
    var game = facing(level, 48);
    game.mobs.n = hung + 1;
    const at = game.mobs.feet(0);
    for (1..game.mobs.n) |i| {
        test_util.still(&game, i);
        game.mobs.kind[i] = game.mobs.kind[0];
        game.mobs.hp[i] = 5000;
        const px: i32 = @intCast(6 * i);
        game.mobs.pos[i] += at + fixed.from_px(.{ px, 0 }) - game.mobs.feet(i);
    }
    for (0..hung) |_| {
        try goes(&game, log, light, 1);
        try goes(&game, log, .empty, 100);
        log.n = 0;
    }
    return game;
}

test "drum gallows heard: every sound of it plays" {
    var all: test_heard.Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        for (0..level + 1) |hung| {
            var game = try fills(@intCast(level), @intCast(hung), &log);
            // he swings them though there is room for more
            game.player.zombie.gallows.full = true;
            try goes(&game, &log, light, 1);
            for (0..game.mobs.n) |i| {
                const hangs = game.runs.gallows.height(i, game.tick) > 0;
                if (!hangs) game.mobs.pos[i] = game.player.feet_middle() +
                    fixed.from_px(.{ 34, 0 }) + game.mobs.pos[i] - game.mobs.feet(i);
            }
            for (0..90) |_| {
                try goes(&game, &log, Input.initOne(.attack), 1);
                log.n = 0;
            }
            // spent as he hangs there
            if (hung > 0) game.mobs.fall(0);
            log.n = 0;
            try goes(&game, &log, .empty, 60);
            log.n = 0;
        }
        var other = try fills(@intCast(level), @intCast(level), &log);
        try goes(&other, &log, heavy, 1);
        try goes(&other, &log, .empty, 160);
        log.n = 0;
        var out = facing(@intCast(level), 80);
        try runs_out(&out, &log);
        try goes(&out, &log, .empty, 100);
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    try test_heard.every_word(all, arm, &.{
        // so many never hang there at that level
        .drum_gallows_close2_1, .drum_gallows_close3_1, .drum_gallows_close3_2,
        .drum_gallows_pass2_1,  .drum_gallows_pass3_1,  .drum_gallows_pass3_2,
        .drum_gallows_knock3_1, .drum_gallows_knock4_1, .drum_gallows_knock4_2,
        .drum_gallows_land_1,
    });
}
