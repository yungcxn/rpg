//! the staff in the real game: presses summed into leaps, the slam, the bent staff, big foes

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const entity_mob = @import("../../entity/mob.zig");
const hurt = @import("../fight/hurt.zig");
const test_util = @import("../test_util.zig");
const recipe = @import("recipe");
const combat = @import("../../fight/combat.zig");
const Beat = @import("../../fight/form/cyborg/staff.zig").Beat;
const input_control = @import("../../input/control.zig");
const Action = input_control.Action;

fn armed(level: u2) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.staff, level);
    game.player.form = .cyborg;
    game.player.arms.held = .staff;
    game.player.dir = .right;
    game.step(.empty);
    return game;
}

/// `presses` of heavy 14 ticks apart, then nothing; the most leaps seen in the staff
fn leaps(game: *Game, presses: usize) u8 {
    var most: u8 = 0;
    for (0..240) |tick| {
        const down = tick % 14 < 3 and tick / 14 < presses;
        game.step(if (down) test_util.press(.heavy) else .empty);
        most = @max(most, game.runs.staff.sum);
    }
    return most;
}

test "staff: each press a leap more up to the level's most, his facing kept, he lands ahead" {
    for ([_]u2{ 1, 2, 3 }, [_]u8{ 3, 4, 5 }) |level, most| {
        var last: i32 = 0;
        for ([_]usize{ 1, 2, most + 1 }, [_]u8{ 1, 2, most }) |presses, seen| {
            var game = armed(level);
            const from = game.player.pos[0];
            try t.expectEqual(seen, leaps(&game, presses));
            try t.expectEqual(seen, game.runs.staff.slam.count);
            try t.expect(game.player.dir == .right and game.player.mode != .attack);
            const went = game.player.pos[0] - from;
            try t.expect(went > last);
            last = went;
        }
    }
}

test "staff: held it bends, let go he leaps once and the slam pays the level's full count" {
    for ([_]u2{ 1, 2, 3 }, [_]u8{ 3, 4, 5 }) |level, most| {
        var game = armed(level);
        const from = game.player.pos[0];
        for (0..70) |_| game.step(test_util.press(.heavy));
        try t.expectEqual(most, game.runs.staff.sum);
        for (0..120) |_| game.step(.empty);
        try t.expectEqual(most, game.runs.staff.slam.count);
        try t.expect(game.player.pos[0] > from);
        try t.expect(game.player.arms.lift == 0 and game.player.mode != .attack);
    }
}

test "staff: before a big foe mashing gives no leap more than the level has" {
    for ([_]u2{ 1, 2, 3 }, [_]u8{ 3, 4, 5 }) |level, most| {
        for (4..14) |every| {
            var game = facing(level, stays, 34);
            var seen: u8 = 0;
            for (0..400) |tick| {
                for (game.mobs.hp[0..game.mobs.n]) |*left| left.* = @max(left.*, 300);
                game.vitals.health = game.skilltree.max_health;
                game.step(if (tick % every < 2) test_util.press(.heavy) else .empty);
                seen = @max(seen, game.runs.staff.sum);
            }
            try t.expectEqual(most, seen);
        }
    }
}

test "staff: heavy pressed late after a slam is the staff's own heavy again" {
    var game = armed(3);
    var again = false;
    for (0..200) |tick| {
        const late = game.player.move == .heavy and game.player.mode_ticks > Beat.strike + 20;
        const was = game.player.mode_ticks;
        game.step(if (tick < 3 or (late and was % 4 < 2)) test_util.press(.heavy) else .empty);
        if (game.player.mode != .attack) continue;
        try t.expectEqual(combat.Move.heavy, game.player.move);
        again = again or (late and game.player.mode_ticks < was);
    }
    try t.expect(again);
}

// a foe that far ahead of him on open ground, it stands
// a big one no blow pushes off its post
const stays: entity_mob.Kind = .tripod;

fn facing(level: u2, kind: entity_mob.Kind, ahead: i32) Game {
    var game = armed(level);
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    const px = fixed.px(at);
    test_util.arena(&game, &.{.{ px[0] + ahead - 8, px[1] - 12 }}, &.{kind});
    test_util.still(&game, 0);
    return game;
}

test "staff: over a small foe he lands behind it, a big one he never passes and strikes harder" {
    var game = facing(2, .crab, 22);
    const full = game.mobs.hp[0];
    _ = leaps(&game, 3);
    try t.expect(game.player.feet_middle()[0] > game.mobs.middle(0)[0]);
    try t.expect(game.mobs.hp[0] < full);
    var taken: [3]u16 = undefined;
    for (&taken, 1..) |*one, presses| {
        var big = facing(2, test_util.big, 60);
        big.mobs.hp[0] = 500;
        for (0..260) |tick| {
            const down = tick % 24 < 3 and tick / 24 < presses;
            big.step(if (down) test_util.press(.heavy) else .empty);
            try t.expect(big.player.feet_middle()[0] < big.mobs.middle(0)[0]);
        }
        one.* = 500 - big.mobs.hp[0];
    }
    try t.expect(taken[0] > 0 and taken[1] > taken[0] and taken[2] > taken[1]);
}

test "staff: in the air nothing reaches him, planted on the ground it does" {
    var game = armed(1);
    var met = [2]bool{ false, false };
    for (0..90) |tick| {
        game.step(if (tick < 3) test_util.press(.heavy) else .empty);
        const high = game.player.arms.lift >= 10 * fixed.one;
        const open = game.player.arms.guard.answer == .open;
        try t.expect(high != open);
        met[@intFromBool(high)] = true;
    }
    try t.expect(met[0] and met[1]);
}

/// tapped on into the wheel
fn wheel(game: *Game) void {
    for (0..200) |tick| {
        if (game.player.mode == .attack and game.player.move == .light4) return;
        game.step(if (tick % 6 < 3) test_util.press(.attack) else .empty);
    }
    unreachable;
}

fn shoot_at_him(game: *Game, from: i32) void {
    const at = game.player.feet_middle() + fixed.from_px(.{ from, -6 });
    game.shots.spawn(.bullet, .mob, at, .{ if (from > 0) -fixed.one else fixed.one, 0 }, 20);
}

test "staff: the wheel knocks a shot down, throws it back at who shot, or keeps all to the end" {
    var taken: [3]u16 = undefined;
    for (&taken, [_]u2{ 1, 2, 3 }) |*one, level| {
        var game = facing(level, test_util.big, 130);
        game.mobs.hp[0] = 500;
        const health = game.vitals.health;
        wheel(&game);
        const shots = &game.runs.staff.caught.shots;
        var most: usize = 0;
        for (0..130) |tick| {
            if (tick == 2 or tick == 20 or tick == 36) shoot_at_him(&game, 60);
            game.step(.empty);
            var ride: usize = 0;
            for (shots) |*shot| ride += @intFromBool(shot.phase == .rides);
            most = @max(most, ride);
        }
        try t.expectEqual(health, game.vitals.health);
        try t.expectEqual(([3]usize{ 0, 2, 3 })[level - 1], most);
        for (shots) |*shot| try t.expect(shot.phase == .none);
        one.* = 500 - game.mobs.hp[0];
    }
    // at level three the last stab reaches him too
    try t.expectEqual([3]u16{ 0, 3 * 14, 3 * 10 + 16 }, taken);
}

test "staff: a shot from behind and a claw pass the wheel, and one left early drops its shots" {
    for ([_]bool{ true, false }) |behind| {
        var game = armed(2);
        const health = game.vitals.health;
        wheel(&game);
        if (behind) {
            shoot_at_him(&game, -40);
        } else {
            const from = game.player.feet_middle() + fixed.from_px(.{ 20, 0 });
            game.step(.empty);
            _ = hurt.by_mob(game.make_scene(), 20, from, .claw);
        }
        for (0..20) |_| game.step(.empty);
        try t.expect(game.vitals.health < health);
    }
    var game = armed(3);
    wheel(&game);
    shoot_at_him(&game, 60);
    for (0..14) |_| game.step(.empty);
    const shot = &game.runs.staff.caught.shots[0];
    try t.expect(shot.phase == .rides);
    game.player.set_mode(.idle);
    game.step(.empty);
    game.step(.empty);
    try t.expect(shot.phase == .lies);
}

test "staff: struck as his shots run to its point they fall, the stab that flings them never came" {
    for ([_]?Action{ null, .attack, .heavy }) |next| {
        var game = armed(3);
        wheel(&game);
        shoot_at_him(&game, 60);
        const shot = &game.runs.staff.caught.shots[0];
        for (0..90) |_| if (shot.phase != .gathers) game.step(.empty);
        try t.expect(shot.phase == .gathers);
        const from = game.player.feet_middle() + fixed.from_px(.{ -20, 0 });
        const keys: input_control.Actions = if (next) |press| test_util.press(press) else .empty;
        game.step(keys);
        game.vitals.hurt_cool = 0;
        try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
        for (0..24) |_| {
            game.step(keys);
            try t.expect(shot.phase != .flies);
        }
    }
}

test "staff: at level three the fire leaps from the foe it strikes to one beside the line" {
    var game = armed(3);
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    const px = fixed.px(at) - @Vector(2, i32){ 8, 12 };
    const homes = [_][2]i32{
        .{ px[0] + 40, px[1] }, .{ px[0] + 70, px[1] + 34 }, .{ px[0] + 70, px[1] - 120 },
    };
    test_util.arena(&game, &homes, &@as([3]entity_mob.Kind, @splat(.crab)));
    for (0..3) |i| test_util.still(&game, i);
    const beside = 1;
    const far = 2;
    const full = game.mobs.hp[beside];
    game.runs.staff.awake = true;
    game.runs.staff.fire = 60;
    for (0..40) |tick| game.step(if (tick < 3) test_util.press(.attack) else .empty);
    try t.expect(game.runs.staff.bolt != null);
    try t.expect(game.mobs.hp[beside] < full and game.mobs.hp[far] == full);
}

const Heard = std.EnumSet(recipe.Id);

// `ticks` of `press`ed taps `every` so many ticks, the first `held` of each down
const Play = struct { press: Action, every: usize, held: usize = 3, for_ticks: usize };

fn play(game: *Game, how: Play, ticks: usize, heard: *Heard) void {
    for (0..ticks) |tick| {
        const down = tick < how.for_ticks and tick % how.every < how.held;
        const turns = game.player.mode == .attack and game.player.move == .light4;
        const beat = game.player.mode_ticks;
        if (turns and (beat == 4 or beat == 30)) shoot_at_him(game, 60);
        for (game.mobs.hp[0..game.mobs.n]) |*left| left.* = @max(left.*, 300);
        game.vitals.health = game.skilltree.max_health;
        game.step(if (down) test_util.press(how.press) else .empty);
        for (game.sounds.slice()) |entry| heard.insert(entry.sound);
        for (game.sounds.held) |want| {
            if (std.enums.fromInt(recipe.Id, want.loop)) |sound| heard.insert(sound);
        }
    }
}

// no moment of the game has these
fn has_no_moment(label: []const u8, level: usize) bool {
    const Word = enum { call, jump, back, throw, out, clack, caught, spat };
    // a step more than the level leaps
    const step = std.fmt.parseInt(usize, label[label.len - 1 ..], 10) catch 0;
    if (step > level + 2) return true;
    return switch (std.meta.stringToEnum(Word, label) orelse return false) {
        // the foe's: the mobs have voices of their own
        .call => true,
        // the fire goes on to the next foe, the shots are flung: the third level's
        .jump, .throw => level != 3,
        // a caught shot goes back at its sender: the second's
        .back => level != 2,
        // the first level's staff stays whole and only knocks a shot down
        .out, .clack, .caught, .spat => level == 1,
    };
}

test "staff: each sound of its set is heard in a fight of its own level, no other level's is" {
    var wrong: usize = 0;
    for (1..4) |level| {
        var heard: Heard = .empty;
        for ([_]Play{
            .{ .press = .attack, .every = 8, .for_ticks = 104 },
            .{ .press = .attack, .every = 8, .for_ticks = 280 },
            .{ .press = .heavy, .every = 12, .for_ticks = 40 },
            .{ .press = .heavy, .every = 12, .for_ticks = 12 * (level + 3) },
            .{ .press = .heavy, .every = 60, .held = 60, .for_ticks = 60 },
        }) |how| for ([_]i32{ 30, 60, 110 }) |ahead| {
            // a big one stays before him to the last stab
            const stands = how.press == .attack and ahead > 60;
            var game = facing(@intCast(level), if (stands) stays else .crab, ahead);
            // what the wheel sends back dies on it
            if (how.press == .attack) test_util.wall_by(&game, .{ 1, 0 }, 7);
            play(&game, how, 300, &heard);
            // what a slam lit burns off in the next stab
            play(&game, .{ .press = .heavy, .every = 60, .for_ticks = 3 }, 74, &heard);
            play(&game, .{ .press = .attack, .every = 60, .for_ticks = 3 }, 60, &heard);
        };
        for (std.enums.values(recipe.Id)) |sound| {
            const name = std.mem.cutPrefix(u8, @tagName(sound), "cyborg_staff_") orelse continue;
            const take = std.mem.cutSuffix(u8, name, "_b") orelse name;
            const for_all = std.mem.endsWith(u8, take, "_hold");
            const own = take[take.len - 1] - '0' == level;
            const label = take[0 .. take.len - 2];
            const expected = for_all or (own and !has_no_moment(label, level));
            if (heard.contains(sound) == expected) continue;
            std.debug.print("level {d}: {s} heard: {}\n", .{ level, name, !expected });
            wrong += 1;
        }
    }
    try t.expectEqual(0, wrong);
}

fn turning_heard(game: *const Game) bool {
    const loop = @backingInt(recipe.Id.cyborg_staff_spin_hold);
    return for (game.sounds.held) |want| {
        if (want.loop == loop) break true;
    } else false;
}

test "staff: its turning sounds as long as it turns, silent for a catch, cut as it is let go" {
    var game = armed(2);
    wheel(&game);
    var gaps: usize = 0;
    for (0..80) |tick| {
        if (tick == 2) shoot_at_him(&game, 60);
        const turns = game.player.move == .light4 and game.player.mode_ticks < 60;
        if (turns and !turning_heard(&game)) gaps += 1;
        if (!turns) try t.expect(!turning_heard(&game));
        if (game.player.mode_ticks == 60) try t.expect(game.sounds.contains(.cyborg_staff_stop_2));
        game.step(.empty);
    }
    try t.expectEqual(10, gaps);

    var broken = armed(1);
    wheel(&broken);
    broken.step(.empty);
    try t.expect(turning_heard(&broken));
    broken.player.set_mode(.idle);
    broken.step(.empty);
    try t.expect(!turning_heard(&broken));
}

test "staff: a stab through three foes is one sound, on the tick it takes their health" {
    var game = armed(1);
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    const px = fixed.px(at) - @Vector(2, i32){ 8, 12 };
    const homes = [_][2]i32{
        .{ px[0] + 20, px[1] }, .{ px[0] + 26, px[1] + 2 }, .{ px[0] + 32, px[1] - 2 },
    };
    test_util.arena(&game, &homes, &@as([3]entity_mob.Kind, @splat(.crab)));
    for (0..3) |i| test_util.still(&game, i);
    const full = game.mobs.hp[0];
    var blows: usize = 0;
    for (0..30) |tick| {
        const before = game.mobs.hp[0];
        game.step(if (tick < 3) test_util.press(.attack) else .empty);
        const hit = game.sounds.contains(.cyborg_staff_hit1_1);
        try t.expectEqual(game.mobs.hp[0] < before, hit);
        blows += @intFromBool(hit);
    }
    try t.expectEqual(1, blows);
    for (game.mobs.hp[0..3]) |left| try t.expect(left < full);
}
