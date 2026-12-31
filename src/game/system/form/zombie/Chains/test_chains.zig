//! his chains: against the kit's, how many hang on him, that they come along and come to rest

const std = @import("std");
const Fetter = @import("Fetter.zig");
const Game = @import("../../../../Game.zig");
const input_control = @import("../../../../input/control.zig");
const test_util = @import("../../../test_util.zig");
const zombie_pack = @import("../../../../art/form/zombie/pack.zig");

const t = std.testing;

fn far(a: [3]f64, b: [3]f64) f64 {
    const off = @as(@Vector(3, f64), a) - @as(@Vector(3, f64), b);
    return @sqrt(@reduce(.Add, off * off));
}

const Part = struct { ticks: u32, goes: [2]f64 = .{ 0, 0 } };
// agent/workfiles/art/zombie/game/chain_ticks.py goes the same way
const way = [_]Part{
    .{ .ticks = 20 },                       .{ .ticks = 50, .goes = .{ 1.6, 0 } },
    .{ .ticks = 30 },                       .{ .ticks = 40, .goes = .{ 0, 1.1 } },
    .{ .ticks = 50, .goes = .{ 0, -1.5 } }, .{ .ticks = 30, .goes = .{ -3.2, 0 } },
    .{ .ticks = 90 },
};

test "his chains: stood with, dragged, turned, jerked, they are where the kit has them" {
    const hangs = [2][3]f64{ .{ -3, 0.9, 4.2 }, .{ 0.5, -0.8, 0.6 } };
    var feet = [2]f64{ 100, 80 };
    var pair: [2]Fetter = @splat(.{});
    for (&pair, hangs, [_]u8{ 8, 9 }) |*chain, at, links| {
        chain.lay(.{ feet[0] + at[0], feet[1] + at[1], at[2] }, links, 176);
    }
    var lines = std.mem.tokenizeScalar(u8, @embedFile("test_drag.txt"), '\n');
    var tick: u32 = 0;
    for (way) |part| for (0..part.ticks) |_| {
        for (&feet, part.goes) |*axis, by| axis.* += by;
        tick += 1;
        const hop: f64 = if (part.goes[0] < -3 and tick % 6 < 3) 3 else 0;
        for (&pair, hangs) |*chain, at| {
            chain.step(.{ feet[0] + at[0], feet[1] + at[1], at[2] + hop });
        }
        Fetter.part(&pair[0], &pair[1]);
        if (tick % 7 != 0) continue;
        var words = std.mem.tokenizeScalar(u8, lines.next().?, ' ');
        errdefer std.debug.print("M tick {d}\n", .{tick});
        try t.expectEqual(tick, try std.fmt.parseInt(u32, words.next().?, 10));
        for (&pair) |*chain| {
            var nth: usize = 0;
            while (nth <= chain.links) : (nth += 2) {
                var want: [3]f64 = undefined;
                var axes = std.mem.tokenizeScalar(u8, words.next().?, ',');
                for (&want) |*axis| axis.* = try std.fmt.parseFloat(f64, axes.next().?);
                try t.expect(far(chain.points[nth], want) < 0.01);
            }
        }
        try t.expectEqual(null, words.next());
    };
    try t.expectEqual(null, lines.next());
}

fn zombie(level: u3) Game {
    var game = Game.init_plain();
    test_util.arena(&game, &.{}, &.{});
    game.player.form = .zombie;
    game.skilltree.owned.setPresent(.scariness_2, level >= 2);
    game.skilltree.owned.setPresent(.scariness_3, level >= 3);
    game.player.scariness = level;
    return game;
}

fn runs(game: *Game, keys: input_control.Actions, ticks: usize) !void {
    // a joint at rest may be a hundredth off
    const longest = Fetter.long + 0.011;
    for (0..ticks) |_| {
        game.vitals.health = 200;
        game.step(keys);
        for (game.zombie_chains.of()) |*chain| {
            const joints = chain.joints();
            for (joints[0 .. joints.len - 1], joints[1..]) |a, b| {
                try t.expect(far(a, b) < longest);
                try t.expect(b[2] >= 0);
            }
        }
    }
}

test "his chains: none at the first level, one, then two, and the irons take their place" {
    for (1..zombie_pack.levels + 1) |level| {
        var game = zombie(@intCast(level));
        try runs(&game, .empty, 5);
        try t.expectEqual(level - 1, game.zombie_chains.of().len);
        game.player.zombie.held.set = .irons;
        try runs(&game, .empty, 1);
        try t.expectEqual(0, game.zombie_chains.of().len);
        game.player.zombie.held.set = .casket;
        try runs(&game, .empty, 1);
        try t.expectEqual(level - 1, game.zombie_chains.of().len);
        game.player.form = .human;
        try runs(&game, .empty, 1);
        try t.expectEqual(0, game.zombie_chains.of().len);
    }
}

test "his chains: dragged they lie behind him, a while after he stands nothing of them moves" {
    var game = zombie(3);
    for ([_]input_control.Action{ .right, .left, .down, .up }) |key| {
        try runs(&game, .initMany(&.{ key, .run }), 60);
        try t.expectEqual(2, game.zombie_chains.of().len);
        const looks: [2]i32 = game.player.dir.way();
        for (game.zombie_chains.of()) |*chain| {
            const joints = chain.joints();
            var ahead: f64 = 0;
            for (joints[joints.len - 1][0..2], game.zombie_chains.feet, 0..) |end, feet, i| {
                ahead += (end - feet) * @as(f64, @floatFromInt(looks[i]));
            }
            try t.expect(ahead < -10);
        }
        try runs(&game, .empty, 200);
        const lain = game.zombie_chains;
        try runs(&game, .empty, 60);
        for (lain.of(), game.zombie_chains.of()) |*was, *now| {
            for (was.joints()[4..], now.joints()[4..]) |a, b| try t.expect(far(a, b) < 0.5);
        }
    }
}

test "his chains: torn away by a door or a fall they lie anew beside him" {
    var game = zombie(3);
    try runs(&game, .empty, 10);
    const fixed = @import("engine:fixed.zig");
    game.player.pos += fixed.from_px(.{ 300, 40 });
    try runs(&game, .empty, 1);
    try t.expectEqual(2, game.zombie_chains.of().len);
    for (game.zombie_chains.of()) |*chain| for (chain.joints()) |joint| {
        try t.expect(@abs(joint[0] - game.zombie_chains.feet[0]) < 40);
    };
}
