//! spin on the foes: whirling, drifting, bumping and handing it on; big ones turned by quarters

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const Spin = @import("../../entity/Status/Spin.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const entity_mob = @import("../../entity/mob.zig");
const foe = @import("foe.zig");
const spun = @import("spun.zig");

// a man with a sword in hand: spin needs no drill
fn field() Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.player.dir = .right;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

fn wait(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

fn stacks(game: *const Game, i: usize) u8 {
    return game.statuses.spin.stacks[i + 1];
}

fn off(game: *const Game, i: usize) @Vector(2, f32) {
    return fixed.to_float(game.mobs.feet(i) - game.player.feet_middle());
}

test "spin: a small foe whirls by its own four sides, drifts, strikes nobody, then faces him" {
    var game = field();
    test_wheel.placed(&game, .crab, 1, .{.{ 50, 0 }});
    spun.give(game.make_scene(), 0, .{ .stacks = 2, .way = .{ 0.6, 0 } });
    const start = off(&game, 0);
    var seen: std.EnumSet(SheetStrip.Dir) = .empty;
    for (0..2 * Spin.stack_ticks) |k| {
        game.step(.empty);
        seen.insert(SheetStrip.facing(game.mobs.face[0]));
        try t.expectEqual(.stagger, game.mobs.state[0]);
        const left: u8 = if (k + 1 < Spin.stack_ticks) 2 else 1;
        try t.expectEqual(left, @max(1, stacks(&game, 0)));
    }
    try t.expectEqual(4, seen.count());
    const gone = off(&game, 0) - start;
    try t.expect(@abs(gone[0]) + @abs(gone[1]) > 40);
    wait(&game, Spin.coast_ticks + 20);
    try t.expect(!game.statuses.spin.on(.mob(0)));
    try t.expect(game.mobs.state[0] != .stagger);
    const to_him = SheetStrip.facing(-off(&game, 0));
    try t.expectEqual(to_him, SheetStrip.facing(game.mobs.face[0]));
}

test "spin: three, handed on through a row: a stack a bump, both go on with the rest" {
    var game = field();
    test_wheel.placed(&game, .crab, 3, .{ .{ 40, 0 }, .{ 70, 0 }, .{ 100, 0 } });
    spun.give(game.make_scene(), 0, .{ .stacks = 3, .way = .{ 1, 0 } });
    const hp = game.mobs.hp[1];
    var bumps: usize = 0;
    var before = [3]u8{ 3, 0, 0 };
    for (0..400) |_| {
        game.step(.empty);
        const spin = &game.statuses.spin;
        const now = [3]u8{ stacks(&game, 0), stacks(&game, 1), stacks(&game, 2) };
        for (0..3) |i| {
            // whoever gets some gets one less than the most there was
            if (now[i] > before[i]) try t.expect(now[i] < std.mem.max(u8, &before));
        }
        for (&spin.bumps) |bump| {
            if (bump.live and bump.tick + 1 == game.tick) bumps += 1;
        }
        before = now;
    }
    try t.expect(bumps >= 2);
    try t.expect(game.mobs.hp[1] < hp);
    for (0..3) |i| try t.expect(!game.statuses.spin.on(.mob(i)));
    // it ends: nothing is handed on for ever
    try t.expect(bumps < 12);
}

test "spin: the first bump leaves two and two, the last one of a single stack leaves none" {
    for ([_]u8{ 1, 3 }) |given| {
        var game = field();
        test_wheel.placed(&game, .crab, 2, .{ .{ 40, 0 }, .{ 64, 0 } });
        spun.give(game.make_scene(), 0, .{ .stacks = given, .way = .{ 1, 0 } });
        for (0..60) |_| {
            game.step(.empty);
            if (game.statuses.spin.bumps[0].live) break;
        }
        try t.expect(game.statuses.spin.bumps[0].live);
        try t.expectEqual(given - 1, stacks(&game, 0));
        try t.expectEqual(given - 1, stacks(&game, 1));
        // both part, the one struck reels too
        const apart = off(&game, 1)[0] - off(&game, 0)[0];
        wait(&game, 10);
        try t.expect(off(&game, 1)[0] - off(&game, 0)[0] > apart);
        try t.expect(game.statuses.spin.on(.mob(1)));
    }
}

test "spin: thrown back by him and by a wall, no stack lost" {
    var game = field();
    test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
    spun.give(game.make_scene(), 0, .{ .stacks = 1, .way = .{ -1.5, 0 } });
    var nearest: f32 = 1000;
    for (0..60) |_| {
        game.step(.empty);
        nearest = @min(nearest, @abs(off(&game, 0)[0]));
    }
    try t.expect(nearest > 18 and nearest < 34);
    try t.expect(off(&game, 0)[0] > nearest + 8);
    try t.expectEqual(1, stacks(&game, 0));

    var walled = field();
    test_wheel.placed(&walled, .crab, 1, .{.{ 32, 0 }});
    test_util.wall_by(&walled, .{ 1, 0 }, 2);
    spun.give(walled.make_scene(), 0, .{ .stacks = 1, .way = .{ 1.5, 0 } });
    var farthest: f32 = 0;
    var back = false;
    for (0..40) |_| {
        walled.step(.empty);
        farthest = @max(farthest, off(&walled, 0)[0]);
        back = back or walled.statuses.spin.whirls[1].way[0] < -0.4;
    }
    try t.expect(farthest < 64);
    try t.expect(back);
    try t.expectEqual(1, stacks(&walled, 0));
}

test "spin: a blow on a whirling foe sends it off its way" {
    var game = field();
    test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
    spun.give(game.make_scene(), 0, .{ .stacks = 2, .way = .{ 0.5, 0 } });
    wait(&game, 10);
    try t.expect(game.mobs.hurl(0, fixed.from_px(.{ 0, 2 })));
    game.step(.empty);
    try t.expect(game.statuses.spin.whirls[1].way[1] > 1);
}

test "spin: a big foe is turned a quarter a stack, two at most, and back as they go" {
    var game = field();
    test_wheel.placed(&game, test_util.big, 1, .{.{ 60, 0 }});
    spun.give(game.make_scene(), 0, .{ .stacks = 3 });
    const at = game.mobs.pos[0];
    const spin = &game.statuses.spin;
    var most: u8 = 0;
    const ways = [_]SheetStrip.Dir{ .left, .up, .right };
    for (0..Spin.stack_ticks * 3 + 60) |_| {
        const was = spin.quarters[1];
        game.step(.empty);
        const now = spin.quarters[1];
        try t.expect(@max(was, now) - @min(was, now) <= 1);
        most = @max(most, now);
        if (now > 0 and @reduce(.And, at == game.mobs.pos[0]))
            try t.expectEqual(ways[now], SheetStrip.facing(game.mobs.face[0]));
        // it never whirls
        try t.expect(game.mobs.state[0] != .stagger);
        try t.expectEqual(0, spin.whirls[1].perch);
    }
    try t.expectEqual(Spin.quarters_most, most);
    try t.expectEqual(0, spin.quarters[1]);
    try t.expect(!spin.on(.mob(0)));
}

test "spin: a big foe turned round strikes past him, its back takes the blow" {
    var hurt = [2]bool{ false, false };
    for ([_]bool{ false, true }, &hurt) |turned, *harmed| {
        var game = field();
        test_wheel.placed(&game, .ogre, 1, .{.{ 26, 0 }});
        game.mobs.timer[0] = 1;
        const full = game.vitals.health;
        for (0..240) |_| {
            if (turned) spun.give(game.make_scene(), 0, .{ .stacks = 2 });
            game.step(.empty);
            test_util.feet_at(&game, game.mobs.feet(0) - fixed.from_px(.{ 26, 0 }));
        }
        harmed.* = game.vitals.health < full;
        const away = fixed.unit(game.mobs.middle(0) - game.player.feet_middle());
        if (turned) try t.expect(fixed.dot(away, game.mobs.face[0]) > 0);
    }
    try t.expectEqual([2]bool{ true, false }, hurt);
}

test "spin: one in the air waits to land, a dead one and a respawn leave nothing" {
    var game = field();
    test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
    spun.give(game.make_scene(), 0, .{ .stacks = 1, .way = .{ 0.5, 0 }, .waits = 20 });
    wait(&game, 19);
    try t.expect(!game.statuses.spin.runs(.mob(0)));
    try t.expectEqual(0, game.statuses.spin.whirls[1].perch);
    wait(&game, 3);
    try t.expect(game.statuses.spin.runs(.mob(0)));
    game.mobs.state[0] = .down;
    game.step(.empty);
    try t.expect(!game.statuses.spin.on(.mob(0)));
    spun.give(game.make_scene(), 0, .{ .stacks = 1 });
    try t.expect(!game.statuses.spin.on(.mob(0)));
}

test "spin: open or on its back it is no longer than a foe that stands still, then whirls on" {
    for ([_]entity_mob.State{ .open, .flipped }) |lies| {
        var long: [2]usize = @splat(0);
        for ([_]u8{ 0, 3 }, &long) |given, *ticks| {
            var game = field();
            test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
            game.mobs.state[0] = lies;
            game.mobs.timer[0] = 60;
            if (given > 0) spun.give(game.make_scene(), 0, .{ .stacks = given });
            for (0..200) |_| {
                game.step(.empty);
                ticks.* += @intFromBool(game.mobs.state[0] == lies);
            }
            if (given > 0) try t.expectEqual(.stagger, game.mobs.state[0]);
        }
        try t.expect(long[0] > 50);
        try t.expect(@abs(@as(i32, @intCast(long[0])) - @as(i32, @intCast(long[1]))) <= 1);
    }
}

test "spin: a bump lays nobody open, small or big, however often; of its poise it takes one" {
    for ([_]entity_mob.Kind{ .crab, .ogre }) |other| {
        var game = field();
        const feet = fixed.px(game.player.feet_middle());
        const by: i32 = if (other == .ogre) 90 else 84;
        test_util.arena(&game, &.{
            .{ feet[0] + 60 - 16, feet[1] - 23 }, .{ feet[0] + by - 16, feet[1] - 23 },
        }, &.{ .crab, other });
        for (0..2) |i| {
            game.mobs.hp[i] = 10_000;
            test_util.still(&game, i);
        }
        const whole = game.mobs.poise[1];
        var bumps: usize = 0;
        for (0..500) |tick| {
            if (tick % 100 == 0)
                spun.give(game.make_scene(), 0, .{ .stacks = 3, .way = .{ 1, 0 } });
            const was = game.mobs.hp[1];
            const had = game.mobs.poise[1];
            game.step(.empty);
            if (game.mobs.hp[1] < was) {
                bumps += 1;
                try t.expectEqual(@max(1, had - 1), game.mobs.poise[1]);
            }
            for (0..2) |i| {
                const state = game.mobs.state[i];
                try t.expect(state != .open and state != .flipped);
            }
        }
        errdefer std.debug.print("{t}: poise {d}, {d} bumps\n", .{ other, whole, bumps });
        try t.expect(whole > 1 and bumps > 0);
    }
}

test "spin: two let go together are off each other at first, one that stood there is bumped" {
    for ([_]bool{ true, false }) |both| {
        var game = field();
        test_wheel.placed(&game, .crab, 2, .{ .{ 40, 0 }, .{ 58, 0 } });
        spun.give(game.make_scene(), 0, .{ .stacks = 1, .way = .{ 0.6, 0 } });
        if (both) spun.give(game.make_scene(), 1, .{ .stacks = 1, .way = .{ -0.6, 0 } });
        for (0..Spin.fresh_ticks - 1) |_| game.step(.empty);
        try t.expectEqual(!both, game.statuses.spin.bumps[0].live);
        for (0..2) |i| try t.expectEqual(both, stacks(&game, i) == 1);
    }
    // in the air its time does not run yet; one that shoves passes who stands there too
    var game = field();
    test_wheel.placed(&game, .crab, 2, .{ .{ 40, 0 }, .{ 58, 0 } });
    spun.give(game.make_scene(), 0, .{ .stacks = 1, .waits = 30 });
    wait(&game, 28);
    try t.expectEqual(Spin.fresh_ticks, game.statuses.spin.whirls[1].fresh);
    spun.give(game.make_scene(), 0, .{ .stacks = 1, .way = .{ 0.6, 0 }, .shoves = true });
    wait(&game, Spin.fresh_ticks - 1);
    try t.expect(!game.statuses.spin.bumps[0].live);
    wait(&game, 60);
    try t.expect(game.statuses.spin.bumps[0].live);
}

test "spin: in a hand it hangs still, its stacks wait and are laid anew as it is let go" {
    var game = field();
    test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
    spun.give(game.make_scene(), 0, .{ .stacks = 2, .way = .{ 1, 0 } });
    wait(&game, 60);
    const spin = &game.statuses.spin;
    const left = spin.left[1];
    try t.expect(left < Spin.stack_ticks - 50);
    const at = game.mobs.middle(0);
    foe.hold(game.make_scene(), 0, at, fixed.one);
    game.step(.empty);
    const face = game.mobs.face[0];
    for (0..60) |_| {
        foe.hold(game.make_scene(), 0, at, fixed.one);
        game.step(.empty);
        try t.expect(fixed.within(game.mobs.middle(0), at, 2 * fixed.one));
        try t.expectEqual(face, game.mobs.face[0]);
        try t.expect(spin.left[1] >= left - 1 and !spin.runs(.mob(0)));
    }
    try t.expect(spin.whirls[1].perch < 0.5);
    wait(&game, 4);
    try t.expect(spin.runs(.mob(0)) and spin.whirls[1].wound < 3);
    try t.expectEqual(2, stacks(&game, 0));
    // with none left it only turned out: held it is over
    spin.stacks[1] = 0;
    spin.coasts[1] = Spin.coast_ticks;
    foe.hold(game.make_scene(), 0, at, fixed.one);
    try t.expect(!spin.on(.mob(0)));
}
