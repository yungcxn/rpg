//! the view_form_zombie as drawn: no more sprites than there is room for

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../Game.zig");
const player_look = @import("../../player/look.zig");
const view_form_zombie = @import("zombie.zig");
const blink = @import("../blink.zig");
const fight = @import("../fight.zig");
const view_player = @import("../player.zig");
const Crows = @import("../../system/form/zombie/Crows.zig");

const t = std.testing;

fn drawn(game: *const Game) [2]usize {
    var room: Sorted.Buffers(
        view_form_zombie.max_sprites + 64,
        view_form_zombie.max_ground + 8,
    ) = .{};
    var sorted = room.sorted();
    const figure = player_look.sprite(&game.player);
    view_form_zombie.add_field(&sorted, game);
    view_form_zombie.add(&sorted, game, 0, player_look.drawn(&game.player, figure), 0);
    return .{ sorted.n, sorted.n_ground };
}

test "nothing of him is drawn while he is another" {
    const game = Game.init_plain();
    try t.expectEqual([2]usize{ 0, 0 }, drawn(&game));
}

test "two crows in the longest dive, all loaded, all marks: within the room there is" {
    var game = Game.init_plain();
    game.player.form = .zombie;
    game.player.scariness = 3;
    game.crows.level = 3;
    game.crows.gone = 0;
    for (&game.crows.birds, 0..) |*bird, nth| {
        bird.load = 0;
        if (nth > 1) continue;
        bird.state = .stoops;
        bird.pose = .stoop;
        bird.trail_n = Crows.Bird.trail_most;
        for (&bird.trail, 0..) |*at, i| {
            const back: f32 = @floatFromInt(i);
            at.* = .{ 100 - 24 * back, 100, 30 + 24 * back };
        }
    }
    for (&game.crows.fallen) |*piece| piece.lain = 0;
    for (&game.lurch.marks, 0..) |*mark, i| {
        mark.age = 0;
        mark.move = if (i % 2 == 0) .furrow2 else .blot;
    }
    const most = drawn(&game);
    try t.expect(most[0] > 60 and most[0] <= view_form_zombie.max_sprites);
    try t.expect(most[1] > 0 and most[1] <= view_form_zombie.max_ground);
}

test "a blow turns all of him white between his lines, for a few ticks" {
    const layout = @import("engine:shader/layout.zig");
    const palette = @import("palette");
    var game = Game.init_plain();
    game.player.form = .zombie;
    for ([_]u16{ 0, 200 }, [_]palette.Tint{ .flash, .none }) |since, tint| {
        game.player.zombie.since_struck = since;
        var room: Sorted.Buffers(view_form_zombie.max_sprites, view_form_zombie.max_ground) = .{};
        var sorted = room.sorted();
        const figure = player_look.sprite(&game.player);
        view_form_zombie.add(&sorted, &game, 0, figure, 0);
        try t.expect(sorted.n > 0);
        for (sorted.items[0..sorted.n]) |item| {
            const cell: layout.Cell = @bitCast(item.s.cell);
            try t.expectEqual(@backingInt(tint), cell.tint);
        }
    }
}

test "his crows fly on while he blinks after a blow" {
    var game = Game.init_plain();
    game.player.form = .zombie;
    game.crows.level = 3;
    game.crows.gone = 0;
    var seen: [2]usize = undefined;
    for (&seen, [_]u8{ 0, 4 }) |*count, cool| {
        game.vitals.hurt_cool = cool;
        try t.expectEqual(cool > 0, blink.off(&game));
        var room: Sorted.Buffers(2048, 64) = .{};
        var sorted = room.sorted();
        _ = view_player.add(&sorted, &game, .{}, fight.seen(&game, .{ 0, 0 }, .{ 320, 180 }));
        count.* = sorted.n;
    }
    // his body is gone, they are not
    const crows = 5;
    try t.expect(seen[1] >= crows and seen[1] < seen[0]);
}
