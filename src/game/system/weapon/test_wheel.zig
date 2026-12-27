//! the loose wheel in the real game: out, called home through foes, driven, launched, spent

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_cyborg_wheel = @import("../../fight/form/cyborg/wheel.zig");
const Wheel = @import("Wheel.zig");
const Dummy = @import("../../entity/Dummy.zig");
const foe = @import("foe.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const Kind = @import("../../entity/mob.zig").Kind;
const Action = @import("../../input/control.zig").Action;
const test_util = @import("../test_util.zig");
const hurt = @import("../fight/hurt.zig");
const arm_sound = @import("arm_sound.zig");
const recipe = @import("recipe");

const dirs = std.enums.values(SheetStrip.Dir);

fn armed(level: u2, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.wheel, level);
    game.player.form = .cyborg;
    game.player.arms.held = .wheel;
    game.player.dir = dir;
    test_util.feet_at(&game, open_ground(&game));
    game.step(.empty);
    return game;
}

// free of walls so far each way, px: every facing throws alike
pub fn open_ground(game: *const Game) @Vector(2, i32) {
    const free = 136;
    var at: [2]i32 = .{ free, free };
    while (at[1] < 4000) : (at[1] += 16) {
        at[0] = free;
        while (at[0] < 4000) : (at[0] += 16) {
            const box = [4]i32{ at[0] - free, at[1] - free, 2 * free, 2 * free };
            const wall = world_grid.Tiles.first_solid_in(&game.solid, box);
            if (wall == null) return fixed.from_px(at);
        }
    }
    unreachable;
}

// foes so far ahead of him and across, px
fn foes_at(game: *Game, comptime n: usize, off: [n][2]i32) void {
    placed(game, .crab, n, off);
}

fn big_at(game: *Game, off: [2]i32) void {
    placed(game, test_util.big, 1, .{off});
}

pub fn placed(game: *Game, kind: Kind, comptime n: usize, off: [n][2]i32) void {
    const feet = fixed.px(game.player.feet_middle());
    const ahead = game.player.dir.way();
    const across = @Vector(2, i32){ @intCast(@abs(ahead[1])), @intCast(@abs(ahead[0])) };
    var homes: [n][2]i32 = undefined;
    for (&homes, off) |*home, one| {
        const at = feet + ahead * @as(@Vector(2, i32), @splat(one[0])) +
            across * @as(@Vector(2, i32), @splat(one[1]));
        home.* = .{ at[0] - 16, at[1] - 23 };
    }
    test_util.arena(game, &homes, &@as([n]Kind, @splat(kind)));
    for (0..n) |i| {
        game.mobs.hp[i] = 10_000;
        test_util.still(game, i);
    }
}

fn runs_until(game: *Game, phase: Wheel.Phase, most: usize) !usize {
    for (0..most) |tick| {
        if (game.runs.wheel.phase == phase) return tick;
        game.step(.empty);
    }
    std.debug.print("never {t}, still {t}\n", .{ phase, game.runs.wheel.phase });
    return error.Never;
}

test "wheel: thrown past the foe it sleeps, he walks free; called it saws the foe on its way home" {
    for ([_]u2{ 1, 2, 3 }) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        foes_at(&game, 1, .{.{ 40, 0 }});
        const full = game.mobs.hp[0];
        game.step(test_util.press(.attack));
        _ = try runs_until(&game, .sleeps, 60);
        try t.expectEqual(full, game.mobs.hp[0]);
        for (0..30) |_| game.step(.empty);
        try t.expect(game.player.mode != .attack);
        const before = game.player.pos;
        const side: Action = if (dir == .left or dir == .right) .down else .right;
        for (0..12) |_| game.step(test_util.press(side));
        try t.expect(@reduce(.Or, game.player.pos != before));
        try t.expectEqual(.leads, game.player.arms.stance);
        try t.expectEqual(.sleeps, game.runs.wheel.phase);
        try t.expect(game.runs.wheel.heat > 1);
        game.step(test_util.press(.attack));
        try t.expectEqual(fight_form_cyborg_wheel.calls, game.player.move);
        _ = try runs_until(&game, .home, 160);
        try t.expect(game.mobs.hp[0] < full);
        for (0..12) |_| game.step(.empty);
        try t.expect(game.player.mode != .attack);
        try t.expectEqual(.none, game.player.arms.stance);
    };
}

test "wheel: one foe a call, two at level 2, a half behind each and a clap at 3" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = armed(level, .right);
        foes_at(&game, 3, .{ .{ 40, 0 }, .{ 56, 26 }, .{ 64, -26 } });
        game.step(test_util.press(.attack));
        _ = try runs_until(&game, .sleeps, 60);
        for (0..20) |_| game.step(.empty);
        game.step(test_util.press(.attack));
        try t.expectEqual(level, game.runs.wheel.stops_n);
        var halves = false;
        var claps = false;
        // a foe is cut open once and thrown by one last cut, however often it is bitten between
        var cuts: [3]usize = @splat(0);
        var gnawed: usize = 0;
        for (0..200) |_| {
            game.step(.empty);
            for (game.runs.wheel.marks) |mark| {
                if (!mark.live or mark.tick + 1 != game.tick) continue;
                if (mark.kind == .bite) cuts[mark.mob.?] += 1;
                gnawed += @intFromBool(mark.kind == .gnaw);
            }
            halves = halves or game.runs.wheel.half != null;
            claps = claps or game.runs.wheel.phase == .claps;
            if (game.runs.wheel.phase == .home) break;
        }
        try t.expectEqual(.home, game.runs.wheel.phase);
        try t.expectEqual(level == 3, halves);
        try t.expectEqual(level == 3, claps);
        var opened: usize = 0;
        for (cuts) |n| {
            try t.expect(n <= 1);
            opened += n;
        }
        try t.expectEqual(level, opened);
        try t.expect(gnawed > 0);
        var struck: usize = 0;
        for (0..3) |i| struck += @intFromBool(game.mobs.hp[i] < 10_000);
        try t.expectEqual(level, struck);
    }
}

test "wheel: driven it drags as many as its level, bites hotter; cold let go they only fall off" {
    for ([_]u2{ 1, 2, 3 }) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        foes_at(&game, 3, .{ .{ 30, 0 }, .{ 34, 5 }, .{ 38, -5 } });
        const start = game.player.pos;
        const ahead: Action = switch (dir) {
            .left => .left,
            .right => .right,
            .up => .up,
            .down => .down,
        };
        const back: Action = switch (dir) {
            .left => .right,
            .right => .left,
            .up => .down,
            .down => .up,
        };
        for (0..30) |_| game.step(.initMany(&.{ .heavy, ahead }));
        var hung: usize = 0;
        for (game.runs.wheel.hooked) |one| hung += @intFromBool(one != null);
        try t.expectEqual(level, hung);
        const from = game.mobs.feet(0);
        for (0..40) |_| game.step(.initMany(&.{ .heavy, back }));
        try t.expectEqual(dir, game.player.dir);
        try t.expectEqual(.backs, game.player.arms.stance);
        try t.expect(fixed.len(game.mobs.feet(0) - from) > 20 * fixed.one);
        try t.expect(@reduce(.Or, game.player.pos != start));
        try t.expect(game.mobs.hp[0] < 10_000);
        try t.expect(game.runs.wheel.heat >= Wheel.hot);
        game.runs.wheel.heat = 0.2;
        game.step(.empty);
        try t.expectEqual(.shoved, game.runs.wheel.phase);
        _ = try runs_until(&game, .home, 40);
    };
}

test "wheel: hot let go it is launched, cuts free, comes home; without breath it dies" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = armed(level, .right);
        foes_at(&game, 2, .{ .{ 30, 0 }, .{ 110, 0 } });
        for (0..90) |_| game.step(.initMany(&.{.heavy}));
        try t.expect(game.runs.wheel.heat >= Wheel.hot);
        const held = game.mobs.hp[0];
        game.step(.empty);
        try t.expectEqual(.winds, game.runs.wheel.phase);
        _ = try runs_until(&game, .loose, 30);
        _ = try runs_until(&game, .home, 120);
        try t.expect(game.mobs.hp[0] < held);
        try t.expect(game.mobs.hp[1] < 10_000);
        var burns = false;
        for (game.runs.wheel.spots) |spot| burns = burns or (spot.live and spot.burns);
        try t.expectEqual(level > 1, burns);
    }
    var game = armed(3, .right);
    foes_at(&game, 1, .{.{ 30, 0 }});
    for (0..30) |_| game.step(.initMany(&.{.heavy}));
    game.vitals.stamina = 1;
    game.step(.initMany(&.{.heavy}));
    game.step(.initMany(&.{.heavy}));
    try t.expectEqual(fight_form_cyborg_wheel.spent, game.player.move);
    try t.expectEqual(.home, game.runs.wheel.phase);
}

test "wheel: held light he is drawn after it, over a small foe" {
    for (dirs) |dir| {
        var game = armed(2, dir);
        foes_at(&game, 1, .{.{ 50, 0 }});
        const start = game.player.feet_middle();
        var lifted: i32 = 0;
        for (0..60) |_| {
            game.step(.initMany(&.{.attack}));
            lifted = @max(lifted, game.player.arms.lift);
        }
        try t.expect(fixed.len(game.player.feet_middle() - start) > 60 * fixed.one);
        try t.expect(lifted > 8 * fixed.one);
        try t.expect(game.mobs.hp[0] < 10_000);
        _ = try runs_until(&game, .home, 80);
        for (0..4) |_| game.step(.empty);
        try t.expectEqual(0, game.player.arms.lift);
    }
}

test "wheel: a roll out of the drive and a swap leave nothing of it out" {
    var game = armed(3, .right);
    foes_at(&game, 1, .{.{ 30, 0 }});
    for (0..20) |_| game.step(.initMany(&.{.heavy}));
    game.step(.initMany(&.{ .heavy, .roll }));
    for (0..60) |_| game.step(.empty);
    try t.expectEqual(.home, game.runs.wheel.phase);
    game.step(test_util.press(.attack));
    _ = try runs_until(&game, .sleeps, 60);
    game.player.arms.held = .staff;
    game.skilltree.put_arm_level(.staff, 1);
    game.step(.empty);
    game.step(.empty);
    try t.expectEqual(.home, game.runs.wheel.phase);
    try t.expectEqual(.none, game.player.arms.stance);
}

test "wheel: launched hot at a big one it climbs its front, not through it, then comes home" {
    for ([_]i32{ 34, 60 }) |far| for (dirs) |dir| {
        var game = armed(2, dir);
        big_at(&game, .{ far, 0 });
        try t.expect(!foe.light(&game.mobs, 0));
        const full = game.mobs.hp[0];
        for (0..12) |_| game.step(test_util.press(.heavy));
        game.runs.wheel.heat = 3;
        game.step(test_util.press(.heavy));
        _ = try runs_until(&game, .climbs, 60);
        const bitten = game.mobs.hp[0];
        _ = try runs_until(&game, .returns, 40);
        try t.expect(game.mobs.hp[0] < bitten and bitten <= full);
        _ = try runs_until(&game, .home, 60);
    };
}

test "wheel: a big one is passed too and sawn in the back, all the call on it alone" {
    for ([_]u2{ 1, 2, 3 }) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        big_at(&game, .{ 44, 0 });
        const full = game.mobs.hp[0];
        game.step(test_util.press(.attack));
        _ = try runs_until(&game, .sleeps, 60);
        const ahead = dir.ahead();
        const past = passed(&game, ahead);
        try t.expect(past > 6);
        game.step(test_util.press(.attack));
        try t.expectEqual(1, game.runs.wheel.stops_n);
        _ = try runs_until(&game, .saws, 60);
        for (0..10) |_| {
            game.step(.empty);
            try t.expect(passed(&game, ahead) > 0);
        }
        _ = try runs_until(&game, .home, 100);
        try t.expect(game.mobs.hp[0] < full);
    };
}

// px the wheel is past the first foe, as it was thrown
fn passed(game: *const Game, ahead: [2]f32) f32 {
    const at = fixed.px_float(game.mobs.feet(0));
    const wheel = game.runs.wheel.at;
    return (wheel[0] - at[0]) * ahead[0] + (wheel[1] - at[1]) * ahead[1];
}

test "wheel: driven at a big one the rim stands in it, near by, never a gap" {
    for (dirs) |dir| {
        var game = armed(2, dir);
        big_at(&game, .{ 60, 0 });
        const ahead: Action = switch (dir) {
            .left => .left,
            .right => .right,
            .up => .up,
            .down => .down,
        };
        for (0..70) |_| game.step(.initMany(&.{ .heavy, ahead }));
        const apart = -passed(&game, dir.ahead());
        const body = game.mobs.row(0).body;
        const most: f32 = switch (dir) {
            .left, .right => @floatFromInt(@divTrunc(body[2], 2) + 9),
            .up => 11,
            .down => @floatFromInt(body[3] - 2),
        };
        errdefer std.debug.print("{t} {d} of {d}\n", .{ dir, apart, most });
        try t.expect(apart <= most and apart > most - 6);
        try t.expect(game.runs.wheel.against != null);
    }
}

// a wall two tiles thick across his way, so far ahead, px
fn walled(game: *Game, far: i32) void {
    const feet = fixed.px(game.player.feet_middle());
    const ahead = game.player.dir.way();
    const across = @Vector(2, i32){ ahead[1], ahead[0] };
    for ([_]i32{ far, far + 16 }) |deep| for ([_]i32{ -32, -16, 0, 16, 32 }) |aside| {
        const at = feet + ahead * @as(@Vector(2, i32), @splat(deep)) +
            across * @as(@Vector(2, i32), @splat(aside));
        game.solid.set(game_overworld.tile_index(at));
    };
}

test "wheel: a wall stops it in every move, it never stands in one and comes home" {
    const Try = struct { key: Action, held: usize, heat: f32 = 0 };
    const tries = [_]Try{
        .{ .key = .attack, .held = 1 },
        .{ .key = .attack, .held = 60 },
        .{ .key = .heavy, .held = 60 },
        .{ .key = .heavy, .held = 60, .heat = 3 },
    };
    for (tries) |one| for (dirs) |dir| {
        var game = armed(3, dir);
        walled(&game, 48);
        for (0..260) |tick| {
            if (one.heat > 0 and tick + 1 == one.held) game.runs.wheel.heat = one.heat;
            const called = tick == 120 and one.held == 1;
            game.step(if (tick < one.held or called) test_util.press(one.key) else .empty);
            const wheel = &game.runs.wheel;
            if (!wheel.out()) continue;
            const x: i32 = @intFromFloat(wheel.at[0]);
            const y: i32 = @intFromFloat(wheel.at[1]);
            const hit = world_grid.Tiles.first_solid_in(&game.solid, .{ x, y, 1, 1 });
            errdefer std.debug.print("{t} {t} {t} {d}\n", .{ one.key, dir, wheel.phase, tick });
            try t.expect(hit == null);
        }
        try t.expectEqual(.home, game.runs.wheel.phase);
    };
}

test "wheel: the dummy is sawn by every key" {
    const Try = struct { key: Action, held: usize };
    const tries = [_]Try{
        .{ .key = .attack, .held = 1 },
        .{ .key = .attack, .held = 60 },
        .{ .key = .heavy, .held = 60 },
    };
    for (tries) |one| for ([_]SheetStrip.Dir{ .left, .right }) |dir| {
        var game = armed(2, dir);
        const off = -dir.way() * @Vector(2, i32){ 24, 24 };
        test_util.feet_at(&game, Dummy.feet(game_overworld.built.dummy) + fixed.from_px(off));
        for (0..200) |tick| {
            const called = tick == 90 and one.held == 1;
            game.step(if (tick < one.held or called) test_util.press(one.key) else .empty);
        }
        const hits = game.dummy.hits;
        errdefer std.debug.print("{t} {d} {t}: {d}\n", .{ one.key, one.held, dir, hits });
        try t.expect(hits > 2);
    };
}

test "wheel: the last bite throws a foe away from him and the way home leaves it be" {
    for ([_]u2{ 1, 3 }) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        foes_at(&game, 1, .{.{ 40, 0 }});
        const start = fixed.len(game.mobs.feet(0) - game.player.feet_middle());
        game.step(test_util.press(.attack));
        _ = try runs_until(&game, .sleeps, 60);
        game.step(test_util.press(.attack));
        _ = try runs_until(&game, .returns, 100);
        const left = game.mobs.hp[0];
        var farthest = start;
        for (0..60) |_| {
            game.step(.empty);
            const far = fixed.len(game.mobs.feet(0) - game.player.feet_middle());
            farthest = @max(farthest, far);
        }
        try t.expectEqual(left, game.mobs.hp[0]);
        try t.expect(farthest > start + 10 * fixed.one);
    };
}

test "wheel: pressed again as it rolls out or just lies, it comes home and no blow is swung" {
    for (fight_form_cyborg_wheel.throw_tick + 1..60) |again| {
        var game = armed(1, .right);
        game.step(test_util.press(.attack));
        for (1..again) |_| game.step(.empty);
        game.step(test_util.press(.attack));
        for (0..100) |_| {
            try t.expect(game.player.move != .light2);
            if (game.runs.wheel.phase == .home) break;
            game.step(.empty);
        }
        try t.expectEqual(.home, game.runs.wheel.phase);
    }
}

const Heard = std.EnumSet(recipe.Id);

fn ours(sound: recipe.Id) bool {
    return std.mem.startsWith(u8, @tagName(sound), "cyborg_wheel_");
}

const Play = struct {
    foes: []const [2]i32,
    key: Action = .attack,
    held: usize = 1,
    // pressed once more: the call
    again: usize = 60,
    heat: f32 = 0,
    breath: bool = true,
    big: bool = false,
};
const plays = [_]Play{
    .{ .foes = &.{.{ 40, 0 }} },
    .{ .foes = &.{ .{ 40, 0 }, .{ 56, 26 }, .{ 64, -26 } } },
    .{ .foes = &.{ .{ 40, 0 }, .{ 56, 26 }, .{ 64, -26 } }, .again = 26 },
    .{ .foes = &.{ .{ 40, 0 }, .{ 56, 26 }, .{ 64, -26 } }, .heat = 1.2, .again = 26 },
    .{ .foes = &.{.{ 50, 0 }}, .held = 60, .again = 999 },
    .{ .foes = &.{.{ 30, 0 }}, .key = .heavy, .held = 10, .again = 999 },
    .{ .foes = &.{ .{ 30, 0 }, .{ 110, 0 } }, .key = .heavy, .held = 130, .again = 999 },
    .{ .foes = &.{.{ 30, 0 }}, .key = .heavy, .held = 40, .again = 999, .breath = false },
    .{ .foes = &.{.{ 34, 0 }}, .key = .heavy, .held = 60, .again = 999, .big = true },
};

// one sound a bite, none over the arm's own gain
fn listens(level: u2, play: Play, set: *Heard) !void {
    var game = armed(level, .right);
    switch (play.foes.len) {
        1 => foes_at(&game, 1, play.foes[0..1].*),
        3 => foes_at(&game, 3, play.foes[0..3].*),
        else => foes_at(&game, 2, play.foes[0..2].*),
    }
    if (play.big) big_at(&game, play.foes[0]);
    game.runs.wheel.heat = play.heat;
    for (0..320) |tick| {
        const presses = tick < play.held or tick == play.again;
        if (!play.breath and tick + 1 == play.held) game.vitals.stamina = 1;
        game.step(if (presses) test_util.press(play.key) else .empty);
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
}

// level 1 never gets that hot, only level 3 parts in two
const never = [_]recipe.Id{
    .cyborg_wheel_hit3_1,       .cyborg_wheel_hit3_1_b,     .cyborg_wheel_hit4_1,
    .cyborg_wheel_hit4_1_b,     .cyborg_wheel_last_great_1, .cyborg_wheel_fire_1,
    .cyborg_wheel_drink_1,      .cyborg_wheel_split_1,      .cyborg_wheel_split_2,
    .cyborg_wheel_clap_1,       .cyborg_wheel_clap_2,       .cyborg_wheel_clap_great_1,
    .cyborg_wheel_clap_great_2,
};

test "wheel: every other sound is heard, a level only its own, never over the arm's gain" {
    var all: Heard = .empty;
    for ([_]u2{ 1, 2, 3 }) |level| {
        var heard: Heard = .empty;
        for (plays) |play| try listens(level, play, &heard);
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
        std.debug.print("{s}: {t}\n", .{ if (silent) "heard now" else "never heard", sound });
        missing += 1;
    }
    try t.expectEqual(0, missing);
}

test "wheel: a foe that dies on the way to it is left out, the half sent to the next is the wheel" {
    for ([_]u8{ 0, 1, 2 }) |dies| for ([_]Wheel.Phase{ .comes, .saws, .claps }) |phase| {
        var game = armed(3, .right);
        foes_at(&game, 3, .{ .{ 40, 0 }, .{ 56, 26 }, .{ 64, -26 } });
        game.step(test_util.press(.attack));
        _ = try runs_until(&game, .sleeps, 60);
        game.step(test_util.press(.attack));
        const wheel = &game.runs.wheel;
        for (0..200) |_| {
            if (wheel.stop == 1 and wheel.half != null and wheel.phase == phase) break;
            game.step(.empty);
        }
        try t.expect(wheel.half != null);
        game.mobs.state[wheel.stops[dies]] = .down;
        _ = try runs_until(&game, .home, 200);
    };
}

test "wheel: launched off a big one those on its teeth fall off" {
    var game = armed(3, .right);
    placed(&game, .crab, 2, .{ .{ 30, 0 }, .{ 60, 0 } });
    test_util.become(&game, 1, test_util.big);
    for (0..60) |_| game.step(.initMany(&.{ .heavy, .right }));
    const wheel = &game.runs.wheel;
    try t.expect(wheel.against != null and wheel.hooked[0] != null);
    wheel.heat = 3;
    game.step(.empty);
    _ = try runs_until(&game, .climbs, 30);
    for (wheel.hooked) |one| try t.expectEqual(null, one);
}

test "wheel: drawn at a big one that dies under it he is drawn on" {
    var game = armed(2, .right);
    big_at(&game, .{ 44, 0 });
    for (0..70) |_| {
        game.step(.initMany(&.{.attack}));
        if (game.runs.wheel.against != null) break;
    }
    try t.expectEqual(.tows, game.runs.wheel.phase);
    const from = game.player.feet_middle();
    game.mobs.state[0] = .down;
    for (0..12) |_| game.step(.initMany(&.{.attack}));
    try t.expectEqual(null, game.runs.wheel.against);
    try t.expect(fixed.len(game.player.feet_middle() - from) > 10 * fixed.one);
}

test "wheel: standing he shows the catch for a moment, walking he walks on" {
    for ([_]bool{ false, true }) |walks| {
        var game = armed(1, .right);
        game.step(test_util.press(.attack));
        _ = try runs_until(&game, .sleeps, 60);
        game.step(test_util.press(.attack));
        _ = try runs_until(&game, .home, 100);
        var caught: usize = 0;
        for (0..30) |_| {
            game.step(if (walks) test_util.press(.left) else .empty);
            caught += @intFromBool(game.player.arms.stance == .caught);
        }
        try t.expectEqual(!walks, caught > 4);
        try t.expectEqual(.none, game.player.arms.stance);
    }
}

test "wheel: whom no grab takes never hangs on its teeth, they bite it as it passes" {
    for ([_]Kind{ .kite, .imp, .crab }) |kind| {
        var game = armed(3, .right);
        placed(&game, kind, 1, .{.{ 34, 0 }});
        for (0..60) |tick| {
            if (kind == .crab and tick < 20) game.mobs.state[0] = .roll;
            game.step(test_util.press(.heavy));
            for (game.runs.wheel.hooked) |one| if (one) |mob| {
                errdefer std.debug.print("wheel {t} tick {d}\n", .{ kind, tick });
                try t.expect(foe.gripped(&game.mobs, mob));
            };
        }
        try t.expect(kind != .kite or game.mobs.hp[0] < 10_000);
    }
}

test "wheel: hurt in the drive those on it are free, whatever key is down" {
    for ([_][2]Actions{
        .{ press_heavy, press_heavy },
        .{ .initMany(&.{ .heavy, .attack }), press_heavy },
        .{ .empty, press_heavy },
        .{ .initMany(&.{ .heavy, .attack }), .empty },
    }, 0..) |keys, nth| {
        var game = armed(3, .right);
        foes_at(&game, 2, .{ .{ 30, 0 }, .{ 36, 5 } });
        for (0..60) |_| game.step(press_heavy);
        try t.expect(game.runs.wheel.hooked[0] != null);
        game.step(keys[0]);
        game.step(keys[1]);
        game.vitals.hurt_cool = 0;
        const from = game.player.feet_middle() + fixed.from_px(.{ 12, 0 });
        try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
        var freed = false;
        for (0..14) |_| {
            game.step(keys[1]);
            freed = freed or game.runs.wheel.hooked[0] == null;
        }
        errdefer std.debug.print("wheel {d} {t}\n", .{ nth, game.runs.wheel.phase });
        try t.expect(freed);
    }
}
const Actions = @import("../../input/control.zig").Actions;
const press_heavy = test_util.press(.heavy);

test "wheel: driven at a rock it rings it now and then, never each tick" {
    const spot = fixed.from_px(game_overworld.built.obj_pos[test_util.first_object(.rock)]);
    var game = armed(3, .right);
    test_util.feet_at(&game, spot + fixed.from_px(.{ -20, 14 }));
    var still: usize = 0;
    for (0..180) |_| {
        const was = game.tick;
        game.step(test_util.press(.heavy));
        still += @intFromBool(game.tick == was);
    }
    try t.expect(still > 0 and still <= 2 * (180 / 30 + 1));
}
