//! the crows: their number, who they dive at, what a dive takes

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const test_util = @import("../../test_util.zig");
const entity_mob = @import("../../../entity/mob.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");

const t = std.testing;
const numbers = fight_form_zombie.crows;

const kinds: [4]entity_mob.Kind = @splat(.crab);

// foes standing `dxs` px to his right, awake, going nowhere
fn beside(level: u3, dxs: []const i32) Game {
    var game = Game.init_plain();
    const spot = fixed.px(game.player.feet_middle());
    var homes: [4][2]i32 = undefined;
    for (dxs, homes[0..dxs.len]) |dx, *home| home.* = .{ spot[0] + dx, spot[1] };
    test_util.arena(&game, homes[0..dxs.len], kinds[0..dxs.len]);
    game.player.form = .zombie;
    game.player.zombie.body = @intCast(level);
    for (dxs, 0..) |dx, i| {
        const off = game.player.feet_middle() + fixed.from_px(.{ dx, 0 }) - game.mobs.feet(i);
        game.mobs.pos[i] += off;
        game.mobs.state[i] = .chase;
    }
    return game;
}

// the crows alone, nothing else of the game moves
fn fly(game: *Game, ticks: usize) void {
    for (0..ticks) |_| {
        game.tick += 1;
        game.crows.step(game.make_scene());
    }
}

test "one, three, five by his body's level, and none of them over him" {
    for ([_]usize{ 1, 3, 5 }, 1..) |birds, level| {
        var game = beside(@intCast(level), &.{});
        const feet = fixed.to_float(game.player.feet_middle());
        fly(&game, 100);
        try t.expectEqual(birds, game.crows.count());
        for (0..1200) |_| {
            fly(&game, 1);
            for (game.crows.birds[0..birds]) |*bird| {
                const dx = bird.pos[0] - feet[0];
                const dy = bird.pos[1] - bird.pos[2] - (feet[1] - 10);
                try t.expect(dx * dx / (1.15 * 1.15) + dy * dy > 30 * 30);
            }
        }
    }
}

test "one dives at who comes for him, takes hp and a piece, and does not dive till it let it go" {
    var game = beside(1, &.{60});
    const before = game.mobs.hp[0];
    fly(&game, 100);
    var ticks: usize = 0;
    while (game.crows.birds[0].load == null and ticks < 3000) : (ticks += 1) fly(&game, 1);
    try t.expect(ticks < 3000);
    try t.expectEqual(before - numbers.harm, game.mobs.hp[0]);
    while (game.crows.birds[0].load != null) {
        fly(&game, 1);
        try t.expectEqual(before - numbers.harm, game.mobs.hp[0]);
    }
}

test "one that has not seen him, one that is at him, one too far off: no crow dives" {
    for ([_]i32{ 60, 20, 140 }, 0..) |dx, nth| {
        var game = beside(3, &.{dx});
        if (nth == 0) game.mobs.state[0] = .patrol;
        const before = game.mobs.hp[0];
        fly(&game, 1500);
        try t.expectEqual(before, game.mobs.hp[0]);
    }
}

test "never two on one foe; at the last level two go together at two" {
    var most: [2]usize = .{ 0, 0 };
    for (&most, [_]u3{ 2, 3 }) |*out, level| {
        var game = beside(level, &.{ 60, -60 });
        for (0..4000) |_| {
            fly(&game, 1);
            var at: [2]usize = .{ 0, 0 };
            for (game.crows.birds[0..game.crows.count()]) |*bird| switch (bird.state) {
                .looks_down, .stoops, .pecks => at[bird.foe] += 1,
                .rounds, .home => {},
            };
            try t.expect(at[0] <= 1 and at[1] <= 1);
            out.* = @max(out.*, at[0] + at[1]);
            // they stay up for the whole of it
            game.mobs.hp = @splat(100);
        }
    }
    try t.expectEqual([2]usize{ 1, 2 }, most);
}

test "no crow jumps: not in a dive, not on its way home" {
    for (1..4) |level| {
        var game = beside(@intCast(level), &.{ 60, -56 });
        fly(&game, 100);
        for (0..3000) |_| {
            fly(&game, 1);
            game.mobs.hp = @splat(100);
            for (game.crows.birds[0..game.crows.count()]) |*bird| {
                const dx = bird.pos[0] - bird.was[0];
                const dy = (bird.pos[1] - bird.pos[2]) - (bird.was[1] - bird.was[2]);
                errdefer std.debug.print("{t} {d} of {d}: {d:.1} {d:.1}\n", .{
                    bird.state, bird.k, bird.n, dx, dy,
                });
                try t.expect(dx * dx + dy * dy < 24 * 24);
            }
        }
    }
}

test "a man again, they fly off and nothing of them is left" {
    var game = beside(3, &.{60});
    fly(&game, 400);
    try t.expect(!game.crows.asleep());
    game.player.form = .human;
    fly(&game, 300);
    try t.expect(game.crows.asleep());
}
