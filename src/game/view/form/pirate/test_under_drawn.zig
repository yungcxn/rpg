//! tests: his change and his dash drawn, every hat, level and side: he is there, within its sprites

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const Game = @import("../../../Game.zig");
const fight_form_pirate = @import("../../../fight/form/pirate.zig");
const pirate_change = @import("../../../art/form/pirate/change.zig");
const player_form_pirate_under = @import("../../../player/form/pirate/under.zig");
const player_look = @import("../../../player/look.zig");
const input_control = @import("../../../input/control.zig");
const test_under = @import("../../../system/form/pirate/test_under.zig");
const test_util = @import("../../../system/test_util.zig");
const Ground = @import("Ground.zig");
const view_form_pirate_under = @import("under.zig");

const t = std.testing;
const Buffers = Sorted.Buffers(view_form_pirate_under.max_sprites * 3, Ground.max_shades);

const Most = struct {
    buffers: Buffers = .{},
    water: usize = 0,
    himself: usize = 0,

    fn look(most: *Most, game: *const Game) !void {
        const feet = game.player.feet_middle();
        const cam = [2]f32{
            @floatFromInt(@divFloor(feet[0], 256) - 200),
            @floatFromInt(@divFloor(feet[1], 256) - 120),
        };
        var sorted = most.buffers.sorted();
        view_form_pirate_under.add(&sorted, game, cam);
        most.water = @max(most.water, sorted.n);
        const before = sorted.n;
        const figure = player_look.sprite_at(&game.player, 0);
        const in_it = view_form_pirate_under.body(&sorted, game, figure, cull.bottom(figure), cam);
        const seen = player_form_pirate_under.seen(&game.player);
        try t.expectEqual(seen != null, in_it);
        most.himself = @max(most.himself, sorted.n - before);
        if (seen) |one| try t.expectEqual(one.who != .nobody, sorted.n > before);
    }

    // every second tick from `keys` on, as long as anything of it lies there
    fn film(most: *Most, game: *Game, keys: input_control.Actions, ticks: usize) !void {
        game.step(keys);
        for (0..ticks / 2) |_| {
            try most.look(game);
            game.step(.empty);
            game.step(.empty);
        }
    }
};

const opposite = std.EnumArray(Dir, Dir).init(.{
    .up = .down,
    .down = .up,
    .left = .right,
    .right = .left,
});

fn towards(dir: Dir) input_control.Actions {
    return switch (dir) {
        inline else => |way| test_util.press(@field(input_control.Action, @tagName(way))),
    };
}

test "pirate under black water: drawn in every hat, level and side, never past its sprites" {
    const most = try t.allocator.create(Most);
    defer t.allocator.destroy(most);
    most.* = .{};
    for (std.enums.values(fight_form_pirate.Hat)) |hat| for ([_]u2{ 1, 2, 3 }) |level| {
        for (std.enums.values(Dir)) |dir| {
            errdefer std.debug.print("{t} {d} {t}\n", .{ hat, level, dir });
            var game = test_under.pirate(hat, level, dir);
            for ([_]Dir{ dir, opposite.get(dir) }) |way| {
                game.player.dir = dir;
                var keys = towards(way);
                keys.insert(.roll);
                try most.film(&game, keys, 70);
            }
            game.player.dir = dir;
            try most.film(&game, test_util.press(.morph), 2 * pirate_change.back_gone);
            if (level > 1) continue;
            try most.film(&game, test_util.press(.morph), 2 * pirate_change.into_gone);
            try t.expectEqual(.pirate, game.player.form);
        }
    };
    errdefer std.debug.print("water {d} himself {d}\n", .{ most.water, most.himself });
    // the last of one deed lies there while the next begins
    try t.expect(2 * most.water + most.himself <= view_form_pirate_under.max_sprites);
}
