//! tests: what a weapon's reach says is taken is what its own pick takes, everywhere round him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const test_util = @import("../test_util.zig");
const seek = @import("seek.zig");

const t = std.testing;

fn armed(weapon: combat.Weapon, level: u2) Game {
    var game = Game.init_plain();
    game.skilltree.set_blade_level(weapon, level);
    if (weapon == .bats or weapon == .shadow) {
        game.player.form = .vampire;
        game.player.sets.levels = game.skilltree.vampire_sets();
        game.player.sets.set = if (weapon == .bats) .batcall else .shadow;
    } else game.player.weapon = weapon;
    game.player.gain = level - 1;
    // the open meadow: nothing in sight's way, the dummy far off
    game.player.pos = fixed.from_px(.{ 540 * 16, 600 * 16 });
    game.mobs.n = 1;
    test_util.still(&game, 0);
    return game;
}

fn put(game: *Game, i: usize, off: @Vector(2, i32)) void {
    game.mobs.pos[i] += game.player.feet_middle() + fixed.from_px(off) -
        seek.spot(&game.player, &game.mobs, @intCast(i));
}

const seekers = [_]combat.Weapon{ .glove, .bats, .thunder, .kittygun, .ebur, .shadow };

test "a foe anywhere round him: the reach holds it exactly when the weapon takes it" {
    for (seekers) |weapon| for (1..4) |level| {
        var game = armed(weapon, @intCast(level));
        try t.expectEqual(weapon, game.player.fighter());
        const reach = seek.reach_of(&game.player, &game.skilltree).?;
        var held: usize = 0;
        for ([_]@TypeOf(game.player.dir){ .right, .left, .up, .down }) |dir| {
            game.player.dir = dir;
            const way = dir.way();
            const facing = [2]f32{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
            var y: i32 = -203;
            while (y <= 203) : (y += 7) {
                var x: i32 = -203;
                while (x <= 203) : (x += 7) {
                    put(&game, 0, .{ x, y });
                    const off = [2]f32{ @floatFromInt(x), @floatFromInt(y) };
                    const taken = seek.taken_by(&game.player, &game.mobs, &game.runs, reach);
                    const holds = reach.holds(off, facing);
                    held += @intFromBool(holds);
                    if (taken.mobs.isSet(0) == holds) continue;
                    // on the very edge the weapon rounds its own way
                    const near = [2]f32{ off[0] * 0.985, off[1] * 0.985 };
                    const past = [2]f32{ off[0] * 1.015, off[1] * 1.015 };
                    const turned = [2]f32{ off[0] - 0.02 * off[1], off[1] + 0.02 * off[0] };
                    const back = [2]f32{ off[0] + 0.02 * off[1], off[1] - 0.02 * off[0] };
                    const edge = for ([_][2]f32{ near, past, turned, back }) |beside| {
                        if (reach.holds(beside, facing) != holds) break true;
                    } else false;
                    if (edge) continue;
                    std.debug.print("{t} {d} {t} at {d},{d}\n", .{ weapon, level, dir, x, y });
                    return error.RingLies;
                }
            }
        }
        try t.expect(held > 20);
    };
}

test "of several in reach the ring's taken are as many as the weapon takes, the nearest" {
    for (seekers) |weapon| {
        var game = armed(weapon, 3);
        game.player.dir = .right;
        game.mobs.n = 5;
        for (0..5) |i| {
            game.mobs.kind[i] = game.mobs.kind[0];
            game.mobs.hp[i] = 1000;
            game.mobs.pos[i] = game.mobs.pos[0];
            test_util.still(&game, i);
            put(&game, i, .{ 62 - 9 * @as(i32, @intCast(i)), 0 });
        }
        const reach = seek.reach_of(&game.player, &game.skilltree).?;
        const taken = seek.taken_by(&game.player, &game.mobs, &game.runs, reach);
        const many: usize = if (weapon == .bats or weapon == .shadow) 3 else 1;
        try t.expectEqual(many, taken.mobs.count());
        for (0..5) |i| try t.expectEqual(i >= 5 - many, taken.mobs.isSet(i));
    }
}

test "a weapon that is aimed by hand has no reach to show" {
    const game = armed(.hedgecutter, 1);
    try t.expectEqual(null, seek.reach_of(&game.player, &game.skilltree));
}
