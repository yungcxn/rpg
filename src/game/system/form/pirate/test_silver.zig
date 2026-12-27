//! tests: his silver falls seldom and at random, however he moves, and every piece is taken again

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Actions = @import("../../../input/control.zig").Actions;
const Ground = @import("../../../view/form/pirate/Ground.zig");
const view_form_pirate_silver = @import("../../../view/form/pirate/silver.zig");
const health = @import("../../../player/health.zig");
const test_util = @import("../../test_util.zig");
const test_under = @import("test_under.zig");

const t = std.testing;

const Fallen = struct { pieces: usize = 0, taken: usize = 0, most_drawn: usize = 0 };

// walks to and fro so he never meets a wall
fn watch(game: *Game, moves: bool, ticks: usize) !Fallen {
    var out: Fallen = .{};
    var buffers: Sorted.Buffers(view_form_pirate_silver.max_sprites * 2, Ground.max_shades) = .{};
    for (0..ticks) |tick| {
        const goes = if (tick / 60 % 2 == 0) test_util.press(.right) else test_util.press(.left);
        const keys: Actions = if (moves) goes else .empty;
        // else he is a man again in a minute
        game.vitals.form_time = health.form_max;
        const before = game.silver.fell;
        game.step(keys);
        out.pieces += game.silver.fell - before;
        out.taken += @intFromBool(game.sounds.contains(.pirate_walk_fetch));
        const falls = game.sounds.contains(.pirate_walk_fall1) or
            game.sounds.contains(.pirate_walk_fall2) or game.sounds.contains(.pirate_walk_whirl);
        try t.expectEqual(game.silver.fell != before, falls);
        if (tick % 2 != 0) continue;
        var sorted = buffers.sorted();
        view_form_pirate_silver.add(&sorted, game, .{
            @floatFromInt(@divFloor(game.player.pos[0], 256) - 200),
            @floatFromInt(@divFloor(game.player.pos[1], 256) - 120),
        });
        out.most_drawn = @max(out.most_drawn, sorted.n);
    }
    return out;
}

test "silver: about two pieces in ten seconds, standing or walking, some fetched by bone" {
    for ([_]bool{ false, true }) |moves| {
        var game = test_under.pirate(.tricorn, 1, .right);
        const minutes = 2;
        const fallen = try watch(&game, moves, minutes * 60 * 60);
        errdefer std.debug.print("{any}\n", .{fallen});
        try t.expect(fallen.pieces >= minutes * 9 and fallen.pieces <= minutes * 16);
        try t.expect(fallen.taken > 0 and fallen.taken <= fallen.pieces);
        try t.expect(fallen.most_drawn > 8);
        try t.expect(fallen.most_drawn <= view_form_pirate_silver.max_sprites);
    }
}

test "silver: none falls in his dash, a man has none, what lies there goes on without him" {
    var game = test_under.pirate(.scarf, 1, .right);
    game.silver.waits = 1;
    var keys = test_util.press(.right);
    keys.insert(.roll);
    game.step(keys);
    while (game.player.mode == .roll) : (game.step(.empty)) {
        try t.expectEqual(0, game.silver.fell);
    }
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(1, game.silver.fell);
    game.player.form = .human;
    for (0..2 * 40) |_| game.step(.empty);
    try t.expect(!game.silver.drops[0].is_seen());
    for (0..60 * 20) |_| game.step(.empty);
    try t.expectEqual(1, game.silver.fell);
}
