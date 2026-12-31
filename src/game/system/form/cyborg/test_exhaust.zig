//! tests: when his exhausts breathe, a dash lets it go, every body's mouths are found

const std = @import("std");
const Held = @import("engine:audio/Held.zig");
const Game = @import("../../../Game.zig");
const Exhaust = @import("Exhaust.zig");
const worn_pack = @import("../../../art/form/cyborg/worn_pack.zig");
const cyborg_band = @import("../../../art/form/cyborg_band.zig");
const test_util = @import("../../test_util.zig");

fn worn(level: u2) Game {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.player.form = .cyborg;
    game.skilltree.put_track(.chassis, level);
    game.step(.empty);
    return game;
}

fn slices(plume: *const Exhaust.Plume) [2]usize {
    var out: [2]usize = .{ 0, 0 };
    for (plume.slices) |pipes| for (pipes, &out) |pipe, *n| {
        n.* += @intFromBool(pipe != null);
    };
    return out;
}

test "exhaust: body 1 has none, body 2 breathes out of one pipe, body 3 out of two" {
    const t = std.testing;
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = worn(level);
        var breaths: usize = 0;
        for (0..200) |_| {
            game.step(.empty);
            if (game.exhaust.plume.age == 0) breaths += 1;
        }
        const pipes = slices(&game.exhaust.plume);
        if (level == 1) {
            try t.expectEqual(0, breaths);
            try t.expectEqual(Exhaust{}, game.exhaust);
            continue;
        }
        try t.expectEqual(1, breaths);
        try t.expectEqual(11, pipes[0]);
        try t.expectEqual(@as(usize, if (level == 3) 11 else 0), pipes[1]);
    }
}

test "exhaust: a dash lets the breath go at once and bigger, walking makes it quick" {
    const t = std.testing;
    var game = worn(3);
    for (0..12) |_| game.step(.empty);
    try t.expect(game.exhaust.plume.gone());
    test_util.tap(&game, .roll);
    for (0..4) |_| game.step(.empty);
    try t.expect(!game.exhaust.plume.gone());
    try t.expect(game.exhaust.plume.big > 1);
    var walks = worn(3);
    walks.step(.initOne(.right));
    walks.exhaust = .{};
    var breaths: usize = 0;
    for (0..200) |_| {
        walks.step(.initOne(.right));
        if (walks.exhaust.plume.age == 0) breaths += 1;
    }
    try t.expectEqual(1, breaths);
    try t.expect(walks.exhaust.plume.big < 1);
}

test "exhaust: a breath as he comes, then about each half minute, dashes bring no more" {
    const t = std.testing;
    for ([_]bool{ false, true }) |dashes| {
        var game = worn(3);
        // the first began as he came
        try t.expectEqual(1, game.exhaust.age);
        var last = game.tick;
        var breaths: usize = 1;
        const gauge = game.vitals.form_time;
        for (0..100 * 60) |i| {
            game.vitals.form_time = gauge;
            if (dashes and i % 90 == 0) test_util.tap(&game, .roll) else game.step(.empty);
            if (game.exhaust.age != 1) continue;
            breaths += 1;
            defer last = game.tick;
            const gap = game.tick - last;
            try t.expect(gap >= Exhaust.gap_least);
            try t.expect(gap <= Exhaust.gap_least + Exhaust.gap_wander);
        }
        try t.expect(breaths >= 3 and breaths <= 4);
    }
}

test "exhaust: a breath is heard drawn in, lit once and let go once, the great one as he dashes" {
    const t = std.testing;
    for ([_]bool{ false, true }) |dashes| {
        var game = worn(3);
        var held: usize = 0;
        var lit: usize = 0;
        var calm: usize = 0;
        var great: usize = 0;
        for (0..200) |i| {
            if (dashes and i == 10) test_util.tap(&game, .roll) else game.step(.empty);
            held += @intFromBool(game.sounds.held[3].loop != Held.none);
            lit += @intFromBool(game.sounds.contains(.cyborg_body_full_3));
            calm += @intFromBool(game.sounds.contains(.cyborg_body_out_3));
            great += @intFromBool(game.sounds.contains(.cyborg_body_out_great_3));
        }
        try t.expect(held > 8);
        try t.expectEqual(@intFromBool(!dashes), lit);
        try t.expectEqual(@intFromBool(!dashes), calm);
        try t.expectEqual(@intFromBool(dashes), great);
    }
}

test "exhaust: he holds his breath while he strikes and lets it go after" {
    const t = std.testing;
    var game = worn(3);
    var struck: usize = 0;
    for (0..240) |i| {
        if (i % 20 == 0) test_util.tap(&game, .attack) else game.step(.empty);
        if (game.player.mode != .attack) continue;
        struck += 1;
        try t.expect(game.exhaust.plume.age != 0);
    }
    try t.expect(struck > 60);
    while (game.player.mode == .attack) game.step(.empty);
    for (0..90) |_| game.step(.empty);
    try t.expect(slices(&game.exhaust.plume)[0] > 0);
}

test "exhaust: the soot hangs on where it was as he changes back, no new breath begins" {
    const t = std.testing;
    var game = worn(3);
    while (game.exhaust.plume.gone()) game.step(.empty);
    const from = game.exhaust.plume.slices[0][0].?.from;
    game.player.form = .human;
    game.step(.empty);
    try t.expectEqual(0, game.exhaust.age);
    try t.expectEqual(from, game.exhaust.plume.slices[0][0].?.from);
    for (0..80) |_| game.step(.empty);
    try t.expect(game.exhaust.plume.gone());
}

test "exhaust: standing and walking a pipe of both bodies is found, high on his back" {
    const t = std.testing;
    const table = &worn_pack.table;
    const count = table.tile.len;
    var seen: usize = 0;
    for (0..worn_pack.drawn) |body| {
        for (table.mouths[body * count ..][0..count], table.tile) |mouths, tile| {
            for (mouths) |mouth| {
                if (std.meta.eql(mouth, worn_pack.shut)) continue;
                try t.expect(mouth[1] <= -14 and mouth[1] > -48);
            }
            // he leans over them in his dash, right of these in a facing's block
            const walks = tile % cyborg_band.facing_tiles < cyborg_band.dash_tx;
            if (tile >> 8 != cyborg_band.band_row or !walks) continue;
            seen += 1;
            // the second lies half behind the first from the front
            errdefer std.debug.print("M body {d}, tile {d}\n", .{ body + 2, tile & 255 });
            try t.expect(!std.meta.eql(mouths[0], worn_pack.shut));
        }
    }
    const idle_and_walk = 2 + 6;
    try t.expectEqual(worn_pack.drawn * 3 * idle_and_walk, seen);
}
