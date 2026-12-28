//! tests: the hedge drawn through all it does, day in day out within its sprites, nothing far off

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const Hedge = @import("../../../system/form/pirate/Hedge.zig");
const test_util = @import("../../../system/test_util.zig");
const view_form_pirate_hedge = @import("hedge.zig");

const t = std.testing;
const view = [2]f32{ 320, 180 };

test "the hedge keeps to its sprites, a man flung or the pirate let through" {
    var room: Sorted.Buffers(view_form_pirate_hedge.max_sprites * 2, 256) = .{};
    var most: usize = 0;
    for ([_]bool{ false, true }) |pirate| {
        var game = Game.init();
        game.mobs.n = 0;
        game.step(.empty);
        if (pirate) game.player.form = .pirate;
        test_util.feet_at(&game, fixed.from_px(.{ Hedge.foot[0], Hedge.foot[1] + 14 }));
        game.player.dir = .up;
        for (0..400) |_| {
            game.step(test_util.press(.up));
            var sorted = room.sorted();
            const x: f32 = @floatFromInt(Hedge.foot[0] - 160);
            const y: f32 = @floatFromInt(Hedge.foot[1] - 90);
            view_form_pirate_hedge.add(&sorted, &game, .{ x, y }, view);
            most = @max(most, sorted.n);
            try t.expect(sorted.n > 200);
            sorted = room.sorted();
            view_form_pirate_hedge.add(&sorted, &game, .{ x + 400, y }, view);
            try t.expectEqual(0, sorted.n);
        }
    }
    errdefer std.debug.print("most {d}\n", .{most});
    const room_for = view_form_pirate_hedge.max_sprites;
    try t.expect(most <= room_for and most * 2 > room_for);
}
