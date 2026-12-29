//! tests: the box's arms strike, its lid shuts on who it takes in, he is thrown out stiff with fear

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const entity_mob = @import("../../entity/mob.zig");
const fight_form_zombie_casket = @import("../../fight/form/zombie/casket.zig");
const nailed_box = @import("../../art/form/zombie/nailed_box.zig");
const game_overworld = @import("../../overworld.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const plenty = 1000;
const own = fight_form_zombie_casket;
const dirs = std.enums.values(SheetStrip.Dir);

// he looks `dir`, foes stand `px` ahead of him, `beside` to its side
fn before(
    level: u2,
    dir: SheetStrip.Dir,
    kinds: []const entity_mob.Kind,
    spots: []const [2]i32,
) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..kinds.len], kinds);
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.casket, level);
    game.player.zombie.held.set = .casket;
    const middle = game.mobs.feet(0);
    test_util.feet_at(&game, middle);
    game.player.dir = dir;
    for (0..kinds.len) |i| game.mobs.hp[i] = plenty;
    const way = dir.way();
    for (spots, 0..) |spot, i| {
        const off = way * @as(@Vector(2, i32), @splat(spot[0])) +
            @Vector(2, i32){ way[1], way[0] } * @as(@Vector(2, i32), @splat(spot[1]));
        const its = game.mobs.feet(i) - game.mobs.pos[i];
        game.mobs.pos[i] = game.player.feet_middle() + fixed.from_px(off) - its;
    }
    return game;
}

fn waits(game: *Game, input: Input, ticks: usize) void {
    for (0..ticks) |_| {
        // he lives through whatever they do meanwhile, and is never out of breath
        game.vitals.health = 200;
        game.vitals.stamina = 7000;
        // his birds are no weapon in his hand
        game.crows.reset();
        game.step(input);
    }
}

fn lost(game: *const Game, i: usize) u16 {
    return plenty - game.mobs.hp[i];
}

fn ahead_of(game: *const Game, i: usize) i32 {
    const off = game.mobs.feet(i) - game.player.feet_middle();
    return @reduce(.Add, @divTrunc(off, @as(@Vector(2, i32), @splat(fixed.one))) *
        game.player.dir.way());
}

const four = [_]entity_mob.Kind{ .crab, .crab, .crab, .crab };

test "casket: light: an arm a foe, no more than there are arms, only those he looks at" {
    for (1..4) |level| for (dirs) |dir| {
        errdefer std.debug.print("M level {d} {t}\n", .{ level, dir });
        var game = before(@intCast(level), dir, &four, &.{
            .{ 26, -6 }, .{ 32, 12 }, .{ 40, -10 }, .{ 46, 14 },
        });
        game.step(test_util.press(.attack));
        waits(&game, .empty, own.reach.strikes_from + own.reach.strike_ticks + 24);
        var struck: usize = 0;
        for (0..4) |i| struck += @intFromBool(lost(&game, i) >= own.arm_damage(level - 1));
        try t.expectEqual(nailed_box.arms[level - 1], struck);
        waits(&game, .empty, 40);
        try t.expectEqual(.waits, game.runs.casket.does);
        for (&game.runs.casket.hands) |*hand| try t.expect(!hand.is_out());
        try t.expectEqual(0, game.runs.casket.chest.lid);

        var behind = before(@intCast(level), dir, four[0..1], &.{.{ -30, 0 }});
        behind.step(test_util.press(.attack));
        waits(&behind, .empty, 60);
        try t.expectEqual(0, lost(&behind, 0));
    };
}

test "casket: heavy: it takes one in, bites him 2, 3, 4 times and throws him out ahead, stiff" {
    for (1..4) |level| for (dirs) |dir| {
        errdefer std.debug.print("M level {d} {t}\n", .{ level, dir });
        const gain = level - 1;
        var game = before(@intCast(level), dir, four[0..1], &.{.{ 34, 0 }});
        game.step(test_util.press(.heavy));
        waits(&game, .empty, own.fetch.in);
        const run = &game.runs.casket;
        try t.expectEqual(0, lost(&game, 0));
        try t.expect(run.is_in(0));
        var bites: usize = 0;
        var last: u16 = 0;
        var stiff: u3 = 0;
        for (0..200) |_| {
            waits(&game, .empty, 1);
            bites += @intFromBool(run.has != null and lost(&game, 0) > last);
            last = lost(&game, 0);
            stiff = @max(stiff, game.statuses.stacks(.mob(0), .fearshock));
        }
        try t.expectEqual(own.bites[gain], bites);
        try t.expect(lost(&game, 0) >= own.bite_damage(gain) * own.bites[gain]);
        try t.expectEqual(own.fears[gain], stiff);
        try t.expect(ahead_of(&game, 0) > 10);
        try t.expectEqual(.waits, run.does);
        try t.expectEqual(.idle, game.player.mode);
    };
}

test "casket: who is brought in hangs from the hand that has him, never ahead of it" {
    for (1..4) |level| for (dirs) |dir| {
        errdefer std.debug.print("M level {d} {t}\n", .{ level, dir });
        var game = before(@intCast(level), dir, four[0..1], &.{.{ 44, 0 }});
        game.step(test_util.press(.heavy));
        const run = &game.runs.casket;
        var hung: usize = 0;
        for (0..own.fetch.in) |_| {
            waits(&game, .empty, 1);
            if (run.does != .fetches or run.has == null) continue;
            if (run.ticks <= own.fetch.pulls + 1) continue;
            const feet = fixed.float_of(game.mobs.feet(0)[1]) + run.apart[1] - run.lifted;
            const hangs = run.hands[0].tip[1] + game.mobs.size_px(0) * 0.4 + 2;
            errdefer std.debug.print("M tick {d}: {d} {d}\n", .{ run.ticks, feet, hangs });
            try t.expect(@abs(feet - hangs) < 6);
            hung += 1;
        }
        try t.expect(hung > 10);
    };
}

test "casket: held the lid goes on past the tap's bites, he walks; let go he is thrown out" {
    for (dirs) |dir| {
        var game = before(1, dir, four[0..1], &.{.{ 34, 0 }});
        const run = &game.runs.casket;
        const at = game.player.feet_middle();
        game.step(test_util.press(.heavy));
        const held = test_util.press(.heavy);
        waits(&game, held, own.fetch.in + own.bite.ticks * 5);
        try t.expect(run.is_in(0));
        try t.expectEqual(own.chews, game.player.move);
        try t.expect(lost(&game, 0) >= 4 * own.bite_damage(0));
        try t.expectEqual(at, game.player.feet_middle());
        waits(&game, .empty, own.spit.out + 10);
        try t.expect(run.has == null and run.does == .spits);
        waits(&game, .empty, 60);
        try t.expect(ahead_of(&game, 0) > 10);
        try t.expectEqual(.waits, run.does);
    }
}

test "casket: out of breath the held lid lets go" {
    var game = before(1, .right, four[0..1], &.{.{ 34, 0 }});
    game.step(test_util.press(.heavy));
    var ticks: usize = 0;
    while (game.runs.casket.does != .spits) : (ticks += 1) {
        try t.expect(ticks < 1000);
        game.vitals.health = 200;
        game.step(test_util.press(.heavy));
    }
    try t.expect(lost(&game, 0) >= 3 * own.bite_damage(0));
}

test "casket: one too big is hauled up to it and bitten there, one stack of fear" {
    for (1..4) |level| for (dirs) |dir| {
        errdefer std.debug.print("M level {d} {t}\n", .{ level, dir });
        const gain = level - 1;
        var game = before(@intCast(level), dir, &.{.ogre}, &.{.{ 46, 0 }});
        const far = ahead_of(&game, 0);
        game.step(test_util.press(.heavy));
        waits(&game, .empty, own.grab.hauled);
        try t.expect(ahead_of(&game, 0) < far - 14);
        var stiff: u3 = 0;
        for (0..140) |_| {
            waits(&game, .empty, 1);
            stiff = @max(stiff, game.statuses.stacks(.mob(0), .fearshock));
        }
        try t.expect(lost(&game, 0) >= own.bite_damage(gain) * own.bites[gain]);
        try t.expectEqual(1, stiff);
        try t.expectEqual(.waits, game.runs.casket.does);
    };
}

test "casket: a dash gives up whom it has, another weapon lets him stand where he is" {
    var game = before(2, .right, four[0..1], &.{.{ 34, 0 }});
    const run = &game.runs.casket;
    game.step(test_util.press(.heavy));
    waits(&game, .empty, own.fetch.in + 8);
    try t.expect(run.is_in(0));
    waits(&game, test_util.press(.roll), 3);
    try t.expectEqual(.spits, run.does);
    waits(&game, .empty, 10);
    try t.expectEqual(null, run.has);

    var other = before(2, .right, four[0..1], &.{.{ 34, 0 }});
    other.step(test_util.press(.heavy));
    waits(&other, .empty, own.fetch.in + 8);
    other.player.zombie.held.set = .plough;
    waits(&other, .empty, 2);
    try t.expect(!other.runs.casket.held and other.runs.casket.has == null);
    try t.expectEqual(0, other.runs.casket.height(0, other.tick));
}

test "casket: who dies between its teeth is gone, the lid falls to and he is free" {
    var game = before(3, .down, four[0..1], &.{.{ 34, 0 }});
    game.mobs.hp[0] = own.bite_damage(2) + 1;
    game.step(test_util.press(.heavy));
    game.mobs.shield[0].heat();
    var ticks: usize = 0;
    while (game.mobs.alive(0)) : (ticks += 1) {
        try t.expect(ticks < 200);
        waits(&game, test_util.press(.heavy), 1);
    }
    try t.expect(ticks > own.fetch.in);
    waits(&game, .empty, 24);
    try t.expectEqual(null, game.runs.casket.has);
    try t.expectEqual(.waits, game.runs.casket.does);
    try t.expectEqual(.idle, game.player.mode);
}

test "casket: it comes along wherever he goes, near him, and never fights by itself" {
    var game = before(3, .right, four[0..1], &.{.{ 60, 40 }});
    const away: Input = test_util.press(.left);
    for (0..90) |_| {
        waits(&game, away, 1);
        const him = fixed.to_float(game.player.feet_middle());
        const at = game.runs.casket.chest.at;
        try t.expect(@abs(at[0] - him[0]) < 60 and @abs(at[1] - him[1]) < 30);
    }
    try t.expectEqual(0, lost(&game, 0));
    try t.expectEqual(.waits, game.runs.casket.does);
}
