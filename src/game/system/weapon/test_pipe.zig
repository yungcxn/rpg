//! the glass pipe driven through the real game: keys in, foes on the ground

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Game = @import("../../Game.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// the pipe in hand at `level`, one foe `px` ahead of his feet
fn facing_foe(level: u2, px: i32, big: bool) Game {
    var game: Game = Game.init();
    _ = test_util.mob_target(&game, 40);
    test_util.become(&game, 0, kind_of(&game, big));
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.pipe, level);
    game.player.form = .cyborg;
    game.player.arms.held = .pipe;
    game.player.dir = .right;
    test_util.feet_at(&game, game.mobs.feet(0) - fixed.from_px(.{ px, 0 }));
    test_util.still(&game, 0);
    game.mobs.hp[0] = 10_000;
    return game;
}

fn kind_of(game: *const Game, big: bool) @TypeOf(game.mobs.kind[0]) {
    return if (big) test_util.big else .grazer;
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

const Heard = std.EnumSet(recipe.Id);

// the pipe at `level`, a foe that never falls at each of `far` px ahead of his feet
fn facing_row(level: u2, far: []const i32, big: bool) Game {
    var game = facing_foe(level, far[0], big);
    game.mobs.n = @intCast(far.len);
    for (far, 0..) |px, i| {
        test_util.become(&game, i, game.mobs.kind[0]);
        game.mobs.pos[i] = game.mobs.pos[0] + fixed.from_px(.{ px - far[0], 0 });
        game.mobs.hp[i] = 10_000;
    }
    return game;
}

const Keys = struct { usize, input_control.Actions };
const none: input_control.Actions = .empty;
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
// the second lash as soon as it chains: before the first one's glass has set
const lashes = [_]Keys{ .{ 1, light }, .{ 21, none }, .{ 1, light }, .{ 29, none } };
const stab = [_]Keys{ .{ 1, light }, .{ 60, none } };
const tapped = [_]Keys{ .{ 1, heavy }, .{ 80, none } };
const held = [_]Keys{ .{ 90, heavy }, .{ 260, none } };

const Moment = struct { tick: u32, sound: recipe.Id, pan: i8 };

/// what one played fight sounded like, a moment a sound
const Take = struct {
    moments: [400]Moment = undefined,
    n: usize = 0,
    // the first and the last tick his blowing sounded, and how high it went
    roars: [2]u32 = .{ 0, 0 },
    bend: i8 = 0,

    fn play(self: *Take, game: *Game, keys: []const Keys, heard: ?*Heard) void {
        var tick: u32 = 0;
        for (keys) |part| for (0..part[0]) |_| {
            for (0..game.mobs.n) |i| if (game.mobs.alive(i)) test_util.still(game, i);
            game.step(part[1]);
            tick += 1;
            for (game.sounds.slice()) |entry| {
                if (!ours(entry.sound)) continue;
                self.moments[self.n] = .{ .tick = tick, .sound = entry.sound, .pan = entry.pan };
                self.n += 1;
                if (heard) |set| set.insert(entry.sound);
            }
            const want = game.sounds.held[0];
            if (want.gain == 0) continue;
            if (heard) |set| set.insert(@fromBackingInt(want.loop));
            if (self.roars[0] == 0) self.roars[0] = tick;
            self.roars[1] = tick;
            self.bend = @max(self.bend, want.pitch);
        };
    }

    // the tick of the `nth` time it sounds
    fn at(self: *const Take, sound: recipe.Id, nth: usize) !u32 {
        var left = nth;
        for (self.moments[0..self.n]) |moment| if (moment.sound == sound) {
            if (left == 0) return moment.tick;
            left -= 1;
        };
        std.debug.print("not heard: {t}\n", .{sound});
        return error.TestUnexpectedResult;
    }

    fn count(self: *const Take, sound: recipe.Id) usize {
        var n: usize = 0;
        for (self.moments[0..self.n]) |moment| n += @intFromBool(moment.sound == sound);
        return n;
    }
};

fn ours(sound: recipe.Id) bool {
    return std.mem.startsWith(u8, @tagName(sound), "cyborg_pipe_");
}

test "pipe: the lash lands, its glass rings as it sets, the stab is one great break" {
    var game = facing_row(1, &.{ 40, 60 }, false);
    var take: Take = .{};
    take.play(&game, &(lashes ++ stab), null);
    const splash = try take.at(.cyborg_pipe_splash1_1, 1);
    try t.expectEqual(4, splash - try take.at(.cyborg_pipe_lash_1, 1));
    try t.expectEqual(24, try take.at(.cyborg_pipe_sets_1, 0) - splash);
    const burst = try take.at(.cyborg_pipe_burst_great_1, 0);
    try t.expectEqual(1, take.count(.cyborg_pipe_burst_great_1));
    try t.expectEqual(0, take.count(.cyborg_pipe_crack_1));
    // the splinters reach who stands behind
    try t.expectEqual(14, try take.at(.cyborg_pipe_hit2_1, 0) - burst);
}

test "pipe: a set coat breaks into the next, foe after foe, then the splinters come home" {
    var game = facing_row(3, &.{ 40, 60, 80 }, false);
    var take: Take = .{};
    take.play(&game, &(lashes ++ stab), null);
    // three coats of one lash set as one
    try t.expectEqual(1, take.count(.cyborg_pipe_sets_3));
    const great = try take.at(.cyborg_pipe_burst_great_3, 0);
    try t.expectEqual(2, try take.at(.cyborg_pipe_crack_3, 0) - great);
    try t.expectEqual(4, try take.at(.cyborg_pipe_burst_3, 0) - great);
    try t.expectEqual(8, try take.at(.cyborg_pipe_burst_3, 1) - great);
    try t.expectEqual(8 + 28, try take.at(.cyborg_pipe_home_3, 0) - great);
}

test "pipe: his blowing roars higher as the bubble swells, cut by the tick of set glass" {
    var game = facing_row(1, &.{40}, false);
    var take: Take = .{};
    take.play(&game, &held, null);
    try t.expectEqual(try take.at(.cyborg_pipe_blow_1, 0), take.roars[0]);
    const sets = try take.at(.cyborg_pipe_sets_1, 0);
    try t.expectEqual(sets, take.roars[1] + 1);
    try t.expectEqual(Mixer.pitch_of(5), take.bend);
    try t.expectEqual(9, try take.at(.cyborg_pipe_crack_1, 0) - sets);
    try t.expectEqual(12, try take.at(.cyborg_pipe_burst_great_1, 0) -
        try take.at(.cyborg_pipe_crack_1, 0));

    // a dash cuts it at once
    game = facing_row(1, &.{40}, false);
    take = .{};
    take.play(&game, &.{ .{ 40, heavy }, .{ 1, test_util.press(.roll) }, .{ 3, none } }, null);
    try t.expect(game.player.mode == .roll and take.roars[1] == 40);
}

test "pipe: hot glass splashes or pops, only cold glass bursts: never both in one blow" {
    const hot = [_]recipe.Id{ .cyborg_pipe_hotburst_2, .cyborg_pipe_splash1_2 };
    const cold = [_]recipe.Id{ .cyborg_pipe_burst_2, .cyborg_pipe_burst_great_2 };
    for ([_]bool{ false, true }) |big| for ([_][]const Keys{ &tapped, &held }) |keys| {
        for ([_]i32{ 40, 90 }) |px| {
            var game = facing_row(2, &.{px}, big);
            var take: Take = .{};
            take.play(&game, keys, null);
            for (hot) |soft| for (cold) |set| {
                try t.expect(take.count(soft) == 0 or take.count(set) == 0);
            };
        }
    };
}

test "pipe: a ball is heard from where it breaks, far to his side" {
    var game = facing_row(1, &.{120}, false);
    var take: Take = .{};
    take.play(&game, &held, null);
    for (take.moments[0..take.n]) |moment| {
        const his = moment.sound != .cyborg_pipe_burst_great_1;
        try t.expect(if (his) moment.pan == 0 else moment.pan > 40);
    }
    try t.expectEqual(1, take.count(.cyborg_pipe_burst_great_1));
}

// the page had no moment for them either: only level 1 throws its splinters into who stands
// behind (once, so no second take), only level 3 calls them home
const never = [_]recipe.Id{
    .cyborg_pipe_hit2_1_b, .cyborg_pipe_hit2_2,   .cyborg_pipe_hit2_2_b,
    .cyborg_pipe_hit2_3,   .cyborg_pipe_hit2_3_b, .cyborg_pipe_home_1,
    .cyborg_pipe_home_2,
};

test "pipe: every other sound of the set is heard, a level only its own" {
    var all: Heard = .empty;
    for ([_]u2{ 1, 2, 3 }) |level| {
        var heard: Heard = .empty;
        const plays = [_][]const Keys{
            &(lashes ++ stab), &tapped, &held, &.{ .{ 60, light }, .{ 60, none } }, &stab,
        };
        for ([_]bool{ false, true }) |big| for (plays) |keys| {
            for ([_][]const i32{ &.{ 40, 60, 80 }, &.{ 90, 120 }, &.{300} }) |far| {
                var game = facing_row(level, far, big);
                var take: Take = .{};
                take.play(&game, keys, &heard);
            }
        };
        // felled by the lash it goes to pieces
        var game = facing_row(level, &.{40}, false);
        game.mobs.hp[0] = 1;
        var take: Take = .{};
        take.play(&game, &.{ .{ 1, light }, .{ 13, none } }, &heard);
        game.mobs.shield[0].heat();
        take.play(&game, &.{.{ 20, none }}, &heard);

        var each = heard.iterator();
        while (each.next()) |sound| {
            const name = @tagName(sound);
            const own = std.mem.trimEnd(u8, name, "_b");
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
        std.debug.print("{s}: {t}\n", .{ if (silent) "heard now" else "never heard", sound });
        missing += 1;
    }
    try t.expectEqual(0, missing);
}
