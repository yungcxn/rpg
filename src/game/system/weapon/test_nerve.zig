//! tests: who hangs on the nerve, what each key sends down it, where it tears and heals, every end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const entity_mob = @import("../../entity/mob.zig");
const fight_form_alien_nerve = @import("../../fight/form/alien/nerve.zig");
const input_control = @import("../../input/control.zig");
const Nerve = @import("Nerve.zig");
const Zaps = @import("Zaps.zig");
const Mobs = @import("../../entity/Mobs.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const harm = fight_form_alien_nerve.harm;
const many = 1000;
/// ticks, two to a frame
const half_sung = Nerve.Sewn.sings_for;

/// the feet of who stands at the left of 14 tiles of grass, three rows free over and under them
fn lawn(game: *const Game) @Vector(2, i32) {
    const grids = game_overworld.grids;
    for (4..world_grid.h - 4) |y| spots: for (1..world_grid.w - 16) |x| {
        for (y - 3..y + 4) |row| for (x - 1..x + 14) |column| {
            const tile = row * world_grid.w + column;
            if (game.solid.isSet(tile) or grids.surface[tile] != .grass) continue :spots;
            if (grids.shallow.isSet(tile) or grids.water.isSet(tile)) continue :spots;
        };
        return Mobs.tile_mid(.{ @intCast(x), @intCast(y) });
    };
    unreachable;
}

/// foes in a row to his right that stand still and take a lot, each `px` from the one before
const Row = struct {
    game: Game,
    at: [Nerve.Sewn.most + 2]@Vector(2, i32),

    fn init(level: u2, px: []const i32, kind: entity_mob.Kind) Row {
        var row: Row = .{ .game = .init_plain(), .at = undefined };
        const game = &row.game;
        const grass = lawn(game);
        const homes: [8][2]i32 = @splat(.{ 0, 0 });
        const kinds: [8]entity_mob.Kind = @splat(kind);
        test_util.arena(game, homes[0..px.len], kinds[0..px.len]);
        test_util.feet_at(game, grass);
        game.player.dir = .right;
        game.player.form = .alien;
        game.skilltree.set_blade_level(.nerve, level);
        game.player.alien.held = .{ .set = .nerve, .levels = game.skilltree.alien };
        var x: i32 = 0;
        for (px, 0..) |off, i| {
            x += off;
            test_util.still(game, i);
            game.mobs.hp[i] = many;
            row.stands(i, grass + fixed.from_px(.{ x, 0 }));
        }
        return row;
    }

    /// he has run his light through all of them
    fn sewn(level: u2, px: []const i32) Row {
        var row: Row = .init(level, px, .skeleton);
        for (px) |_| {
            row.hold(.attack, 1);
            row.waits(40);
        }
        // the last light is home too and he has his breath back
        row.waits(200);
        for (0..px.len) |i| row.game.mobs.hp[i] = many;
        return row;
    }

    fn stands(row: *Row, i: usize, feet: @Vector(2, i32)) void {
        row.at[i] = feet;
        const mobs = &row.game.mobs;
        mobs.pos[i] += feet - mobs.feet(i);
    }

    // a tick at a time: one that jumps farther is another foe
    fn shoves(row: *Row, i: usize, px: i32) void {
        const each: i32 = if (px < 0) -10 else 10;
        for (0..@abs(@divExact(px, 10))) |_| {
            row.stands(i, row.at[i] + fixed.from_px(.{ each, 0 }));
            row.waits(1);
        }
    }

    // put back each tick: what is counted is the blow, not where it threw them
    fn keeps(row: *Row, input: input_control.Actions, ticks: usize) void {
        for (0..ticks) |_| {
            for (0..row.game.mobs.n) |i| {
                if (row.game.mobs.alive(i)) row.stands(i, row.at[i]);
            }
            row.game.step(input);
        }
    }
    fn waits(row: *Row, ticks: usize) void {
        row.keeps(.empty, ticks);
    }
    fn hold(row: *Row, key: input_control.Action, ticks: usize) void {
        row.keeps(test_util.press(key), ticks);
    }

    fn lost(row: *const Row, i: usize) u16 {
        return many - row.game.mobs.hp[i];
    }
    fn hung(row: *const Row) usize {
        return row.game.runs.nerve.chain.n;
    }
    fn walks(row: *Row, px: i32) void {
        test_util.feet_at(&row.game, row.game.player.feet_middle() + fixed.from_px(.{ px, 0 }));
    }
};

/// nothing of it runs, holds a foe or is still to come
fn expect_bare(row: *const Row) !void {
    const nerve = &row.game.runs.nerve;
    try t.expectEqual(0, nerve.chain.n);
    for (&nerve.pulses) |*pulse| try t.expect(!pulse.live);
    for (&nerve.chain.dead) |*dead| try t.expect(!dead.live());
    for (&nerve.tongues.all) |*tongue| try t.expect(!tongue.live());
    for (&nerve.pictures.all) |*picture| {
        // at rest it sheds a light now and then
        const sheds = std.mem.startsWith(u8, @tagName(picture.move), "fleck");
        if (!sheds or !nerve.his) try t.expectEqual(null, picture.frame());
    }
    try t.expect(nerve.leap == null and nerve.tug == null and nerve.burst == null);
    try t.expect(!nerve.taut and !nerve.feed.runs and nerve.thrown.count() == 0);
    for (0..row.game.mobs.n) |i| {
        try t.expectApproxEqAbs(0, nerve.height(i, row.game.tick), 0.1);
        try t.expect(!row.game.mobs.in_hand.isSet(i));
    }
}

test "nerve: a light runs through all that hang on it and takes the next, 2, 4, 6 at most" {
    for (1..4) |level| {
        errdefer std.debug.print("level {d}\n", .{level});
        const gain = level - 1;
        const most = fight_form_alien_nerve.most[gain];
        var row: Row = .init(@intCast(level), &.{ 36, 28, 28, 28, 28, 28, 28 }, .skeleton);
        for (1..8) |press| {
            row.hold(.attack, 1);
            row.waits(50);
            try t.expectEqual(@min(press, most), row.hung());
        }
        // struck as it took them, then once a light, the last ones again on its way home
        try t.expectEqual(0, row.lost(most));
        try t.expect(row.lost(0) >= 7 * harm.pulse[gain]);
        try t.expectEqual((8 - @as(u16, most)) * harm.pulse[gain], row.lost(most - 1) -
            if (level == 3) @as(u16, harm.home) else 0);
    }
}

test "nerve: nobody within his reach, it cracks ahead and holds nobody" {
    var row: Row = .init(1, &.{70}, .skeleton);
    row.hold(.attack, 1);
    row.waits(60);
    try t.expectEqual(0, row.hung());
    try t.expectEqual(0, row.lost(0));
}

test "nerve: too far out it sings, then tears there: all before it stay, all behind are free" {
    const Case = struct { far: usize, by: i32, left: usize };
    for ([_]Case{
        .{ .far = 2, .by = 30, .left = 2 },
        .{ .far = 1, .by = 30, .left = 1 },
        .{ .far = 0, .by = 40, .left = 0 },
    }) |case| {
        errdefer std.debug.print("{any}\n", .{case});
        var row: Row = .sewn(3, &.{ 36, 28, 28, 28 });
        try t.expectEqual(4, row.hung());
        for (case.far..4) |i| row.shoves(i, case.by);
        row.waits(half_sung);
        try t.expectEqual(4, row.hung());
        row.waits(half_sung + 8);
        try t.expectEqual(case.left, row.hung());
    }
}

test "nerve: back in time it sings no more, held taut it lasts longer" {
    var row: Row = .sewn(2, &.{ 36, 28 });
    row.shoves(1, 30);
    row.waits(half_sung);
    row.shoves(1, -30);
    row.waits(60);
    try t.expectEqual(2, row.hung());
    row.hold(.attack, 20);
    for (0..3) |_| {
        row.stands(1, row.at[1] + fixed.from_px(.{ 10, 0 }));
        row.hold(.attack, 1);
    }
    row.hold(.attack, 3 * half_sung);
    try t.expectEqual(2, row.hung());
}

test "nerve: one falls in the middle: near enough the ends find each other, else it tears" {
    for ([_]i32{ 20, 30 }) |px| {
        var row: Row = .sewn(3, &.{ 36, px, px, 28 });
        try t.expectEqual(4, row.hung());
        row.game.mobs.state[1] = .down;
        row.waits(2);
        try t.expectEqual(if (px == 20) @as(usize, 3) else 1, row.hung());
        row.waits(60);
        try t.expectEqual(row.game.runs.nerve.chain.links[0].mob, 0);
    }
}

test "nerve: another foe in a dead one's place is not the one that hung there" {
    var row: Row = .sewn(1, &.{36});
    test_util.become(&row.game, 0, .crab);
    row.waits(2);
    try t.expectEqual(0, row.hung());
    var far: Row = .sewn(1, &.{36});
    far.stands(0, far.at[0] + fixed.from_px(.{ 40, 0 }));
    far.waits(2);
    try t.expectEqual(0, far.hung());
}

test "nerve: light held draws in who hangs far out, never a big one" {
    for ([_]entity_mob.Kind{ .skeleton, .ogre }) |kind| {
        errdefer std.debug.print("{t}\n", .{kind});
        var row: Row = .init(1, &.{50}, kind);
        row.hold(.attack, 1);
        row.waits(60);
        try t.expectEqual(1, row.hung());
        const from = row.game.mobs.feet(0)[0];
        for (0..80) |_| row.game.step(test_util.press(.attack));
        const came = @divTrunc(from - row.game.mobs.feet(0)[0], fixed.one);
        if (kind == .ogre) try t.expect(@abs(came) <= 1) else try t.expect(came > 10);
        for (0..30) |_| row.game.step(.empty);
        try t.expect(!row.game.mobs.in_hand.isSet(0));
    }
}

test "nerve: a tug throws all on it the way of the stick, toward him with none, never into him" {
    for ([_]?input_control.Action{ null, .right, .up, .down }) |stick| {
        errdefer std.debug.print("{?t}\n", .{stick});
        var row: Row = .sewn(2, &.{ 50, 40 });
        const before = [2]@Vector(2, i32){ row.game.mobs.feet(0), row.game.mobs.feet(1) };
        var keys = test_util.press(.heavy);
        if (stick) |way| keys.insert(way);
        row.game.step(keys);
        keys.remove(.heavy);
        for (0..50) |_| row.game.step(keys);
        for (before, 0..) |was, i| {
            try t.expect(row.lost(i) >= harm.tug[1]);
            const went = fixed.px(row.game.mobs.feet(i) - was);
            const along = switch (stick orelse .left) {
                .right => went[0],
                .left => -went[0],
                .up => -went[1],
                .down => went[1],
                .run, .roll, .interact, .quit, .bag, .attack, .heavy, .parry, .swap => unreachable,
                .left_hand, .morph, .menu, .skilltree, .cards, .map => unreachable,
                .browse_up, .browse_down => unreachable,
            };
            errdefer std.debug.print("{d} {any}\n", .{ i, went });
            try t.expect(along > 8);
        }
        const near = fixed.px(row.game.mobs.feet(0) - row.game.player.feet_middle());
        try t.expect(@abs(near[0]) + @abs(near[1]) > 12);
    }
}

test "nerve: a tug throws them into each other, both are hurt by it" {
    var row: Row = .sewn(2, &.{ 36, 26 });
    var keys = test_util.press(.heavy);
    keys.insert(.right);
    row.game.step(keys);
    keys.remove(.heavy);
    for (0..50) |_| row.game.step(keys);
    try t.expect(row.lost(0) > harm.tug[1]);
    try t.expect(row.lost(1) > harm.tug[1]);
}

test "nerve: the current goes off in all of them, the nearest the most, more the longer he fed" {
    for (1..4) |level| {
        errdefer std.debug.print("level {d}\n", .{level});
        const n = fight_form_alien_nerve.most[level - 1];
        const all = [_]i32{ 36, 28, 28, 28, 28, 28 };
        var before: u8 = 0;
        for ([_]usize{ 30, 100 }) |held| {
            var row: Row = .sewn(@intCast(level), all[0..n]);
            row.hold(.heavy, held);
            try t.expect(row.game.runs.nerve.feed.runs);
            for (0..n) |i| try t.expectEqual(0, row.lost(i));
            row.waits(200);
            const lumps = row.game.runs.nerve.feed.sent;
            try t.expectEqual(held == 100, lumps == fight_form_alien_nerve.lumps[level - 1]);
            const whole = harm.burst[level - 1] + harm.burst_lump * @as(u16, lumps);
            for (0..n) |i| {
                const own = whole * harm.tenths[@min(i, harm.tenths.len - 1)] / 10;
                // the charge of those behind it runs home along the nerve
                try t.expectEqual(0, (row.lost(i) - own) % Zaps.charge_hp);
                if (i > 0) try t.expect(row.lost(i) < row.lost(i - 1) or row.lost(i) == own);
            }
            try t.expect(lumps > before);
            before = lumps;
            try t.expect(!row.game.runs.nerve.feed.runs);
            try t.expectEqual(n, row.hung());
        }
    }
}

test "nerve: the burst leaves charge, the nearest the most" {
    var row: Row = .sewn(2, &.{ 36, 28, 28, 28 });
    row.hold(.heavy, 90);
    var most: [4]u8 = @splat(0);
    for (0..120) |_| {
        row.waits(1);
        for (&most, 0..) |*own, i| own.* = @max(own.*, row.game.statuses.stacks(.mob(i), .charge));
    }
    try t.expect(most[0] >= most[1] and most[1] >= most[2] and most[0] > most[3]);
}

test "nerve: the first one's charge leaps off the nerve to a free foe, never to the second" {
    var row: Row = .sewn(1, &.{ 36, 28 });
    const mobs = &row.game.mobs;
    row.hold(.heavy, 100);
    row.waits(60);
    const first = row.lost(0);
    const second = row.lost(1);
    mobs.n = 3;
    test_util.become(&row.game, 2, .skeleton);
    test_util.still(&row.game, 2);
    mobs.hp[2] = many;
    row.stands(2, row.at[0] + fixed.from_px(.{ 0, 24 }));
    row.waits(60);
    try t.expect(row.lost(2) >= Zaps.charge_hp);
    try t.expect(row.lost(0) > first);
    try t.expectEqual(second, row.lost(1));
}

test "nerve: with nobody on it a held heavy stays a tug" {
    var row: Row = .init(2, &.{100}, .skeleton);
    row.hold(.heavy, 60);
    try t.expect(!row.game.runs.nerve.feed.runs);
    row.waits(80);
    try expect_bare(&row);
}

test "nerve: at the last level who runs into it while it is fed is hurt and thrown back" {
    for ([_]u2{ 2, 3 }) |level| {
        var row: Row = .sewn(level, &.{50});
        const mobs = &row.game.mobs;
        mobs.n = 2;
        test_util.become(&row.game, 1, .skeleton);
        test_util.still(&row.game, 1);
        mobs.hp[1] = many;
        row.stands(1, row.at[0] + fixed.from_px(.{ -26, 0 }));
        row.hold(.heavy, 60);
        try t.expectEqual(level == 3, row.lost(1) > 0);
    }
}

test "nerve: struck, swapped, changed back, the foe dead or gone: nothing of any key stays" {
    const End = enum { struck, swapped, back, dead, gone };
    const Key = struct { key: input_control.Action, held: usize, on: usize };
    for ([_]Key{
        .{ .key = .attack, .held = 1, .on = 9 },
        .{ .key = .attack, .held = 1, .on = 20 },
        .{ .key = .attack, .held = 50, .on = 0 },
        .{ .key = .heavy, .held = 1, .on = 17 },
        .{ .key = .heavy, .held = 60, .on = 0 },
        .{ .key = .heavy, .held = 60, .on = 26 },
    }) |key| for (std.enums.values(End)) |end| {
        errdefer std.debug.print("{any} {t}\n", .{ key, end });
        var row: Row = .sewn(3, &.{ 36, 28, 28 });
        const game = &row.game;
        row.hold(key.key, key.held);
        row.waits(key.on);
        switch (end) {
            .struck => test_util.strike_him(game),
            .swapped => game.player.alien.held.set = .mantis,
            .back => game.player.form = .human,
            .dead => for (0..3) |i| {
                game.mobs.state[i] = .down;
            },
            .gone => game.mobs.n = 0,
        }
        row.waits(200);
        // a blow he takes does not cost him whom he holds
        if (end == .struck) {
            try t.expect(row.hung() > 0);
            row.walks(-200);
            row.waits(200);
        }
        try expect_bare(&row);
        if (end == .back or end == .swapped) try t.expect(!game.player.alien.nerve.holds);
    };
}

test "nerve: in his hand again it is a new one, nobody on it" {
    var row: Row = .sewn(2, &.{ 36, 28 });
    row.waits(40);
    row.game.player.alien.held.set = .mantis;
    row.waits(3);
    try t.expectEqual(0, row.hung());
    row.game.player.alien.held.set = .nerve;
    row.waits(3);
    try t.expectEqual(0, row.hung());
    row.hold(.attack, 1);
    row.waits(50);
    try t.expectEqual(1, row.hung());
}

test "nerve: a reset in the middle leaves nothing" {
    var row: Row = .sewn(3, &.{ 36, 28, 28 });
    row.hold(.heavy, 60);
    row.game.runs.nerve.reset(test_util.context(&row.game));
    try t.expectEqual(0, row.hung());
    try t.expect(!row.game.player.alien.nerve.holds);
}
