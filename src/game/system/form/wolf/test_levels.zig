//! tests: the werewolf's body and his weapons have levels of their own: what each of them does

const std = @import("std");
const Game = @import("../../../Game.zig");
const fixed = @import("engine:fixed.zig");
const input_control = @import("../../../input/control.zig");
const fight_form_wolf = @import("../../../fight/form/wolf.zig");
const test_util = @import("../../test_util.zig");

const t = std.testing;
const Set = fight_form_wolf.Set;

// the level rule: `weapon` is never above `body` (test in Skilltree.zig)
fn holding(set: Set, body: u2, weapon: u2) Game {
    std.debug.assert(weapon <= body);
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.player.beast.held.set = set;
    game.skilltree.set_blade_level(fight_form_wolf.weapon_of(set), weapon);
    game.skilltree.owned.setPresent(.scariness_2, body >= 2);
    game.skilltree.owned.setPresent(.scariness_3, body >= 3);
    return game;
}

const bodies = [_]u2{ 1, 2, 3 };
const foes = 5;
/// what a fight leaves of the foes, and where he stands after it
const Left = struct { hp: [foes]u16, at: [foes]@Vector(2, i32), him: @Vector(2, i32) };

// a row of foes ahead of him, near and far; `key` held for `held` ticks, then let go
fn fought(game: *Game, key: input_control.Action, held: usize) Left {
    _ = test_util.mob_target(game, 0);
    const first = game.mobs.pos[0] + fixed.from_px(.{ 24, 0 });
    game.mobs.n = foes;
    for (0..foes) |i| {
        game.mobs.kind[i] = .crab;
        game.mobs.pos[i] = first + fixed.from_px(.{ @as(i32, @intCast(i)) * 18, 0 });
        game.mobs.hp[i] = 1000;
        test_util.still(game, i);
    }
    for (0..held) |_| game.step(test_util.press(key));
    for (0..90) |_| game.step(.empty);
    return .{
        .hp = game.mobs.hp[0..foes].*,
        .at = game.mobs.pos[0..foes].*,
        .him = game.player.pos,
    };
}

test "damage and reach go by the weapon's level, his body's changes nothing of them" {
    for (std.enums.values(Set)) |set| {
        var by_weapon: [3]u32 = @splat(0);
        for ([_]u2{ 1, 2, 3 }, &by_weapon) |weapon, *harm| {
            for ([_]input_control.Action{ .attack, .heavy, .attack, .heavy }, 0..) |key, nth| {
                const held: usize = if (nth < 2) 1 else 70;
                var game = holding(set, weapon, weapon);
                const want = fought(&game, key, held);
                for (want.hp) |hp| harm.* += 1000 - hp;
                for (bodies[weapon..]) |body| {
                    var other = holding(set, body, weapon);
                    try t.expectEqual(want, fought(&other, key, held));
                    try t.expectEqual(weapon - 1, other.player.gain);
                }
            }
        }
        try t.expect(by_weapon[0] != by_weapon[2]);
    }
}

test "his time as the wolf goes by his body's level, no weapon's changes it" {
    for (std.enums.values(Set)) |set| for ([_]u2{ 1, 2, 3 }) |weapon| {
        for ([_]i32{ 10, 9, 8 }, bodies) |tenths, body| {
            if (body < weapon) continue;
            var game = holding(set, body, weapon);
            const full = game.player.shape().drain;
            game.step(.empty);
            const before = game.vitals.form_time;
            game.step(.empty);
            const spent: i32 = @intCast(before - game.vitals.form_time);
            try t.expectEqual(@divExact(full * tenths, 10), spent);
        }
    };
}

test "a howl let go goes on by its own level when he has another weapon already" {
    var harm: [2]u32 = undefined;
    for ([_]u2{ 1, 3 }, &harm) |after, *done| {
        var game = holding(.howl, 3, 3);
        game.skilltree.set_blade_level(.ring, after);
        _ = test_util.mob_target(&game, 50);
        game.mobs.hp[0] = 1000;
        test_util.still(&game, 0);
        game.player.beast.how.count = 2;
        game.step(test_util.press(.heavy));
        const under_way = struct {
            fn any(of: *const Game) bool {
                for (&of.runs.howl.lanes) |*lane| if (lane.live) return true;
                return false;
            }
        }.any;
        while (!under_way(&game)) game.step(.empty);
        game.player.mode = .idle;
        game.player.beast.held.set = .ring;
        for (0..60) |_| game.step(.empty);
        done.* = 1000 - game.mobs.hp[0];
    }
    try t.expect(harm[0] > 0);
    try t.expectEqual(harm[0], harm[1]);
}
