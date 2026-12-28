//! tests: the wall of light keeps to its sprites through all it does, nothing of it far off

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const Holo = @import("../../../system/form/cyborg/Holo.zig");
const test_util = @import("../../../system/test_util.zig");
const view_form_cyborg_holo = @import("holo.zig");

const t = std.testing;
const view = [2]f32{ 320, 180 };

test "the wall of light keeps to its sprites, a man held or the cyborg let through" {
    const most_sprites = view_form_cyborg_holo.max_sprites;
    var room: Sorted.Buffers(most_sprites * 2, 8) = .{};
    var most: usize = 0;
    for ([_]bool{ false, true }) |is_cyborg| {
        var game = Game.init();
        game.mobs.n = 0;
        game.step(.empty);
        if (is_cyborg) game.player.form = .cyborg;
        test_util.feet_at(&game, fixed.from_px(.{ Holo.foot[0], Holo.foot[1] + 30 }));
        game.player.dir = .up;
        for (0..300) |_| {
            game.vitals.form_time = 60_000;
            game.step(test_util.press(.up));
            var sorted = room.sorted();
            const x: f32 = @floatFromInt(Holo.foot[0] - 160);
            const y: f32 = @floatFromInt(Holo.foot[1] - 90);
            view_form_cyborg_holo.add(&sorted, &game, .{ x, y }, view);
            most = @max(most, sorted.n);
            try t.expect(sorted.n > 200);
            sorted = room.sorted();
            view_form_cyborg_holo.add(&sorted, &game, .{ x + 400, y }, view);
            try t.expectEqual(0, sorted.n);
        }
    }
    errdefer std.debug.print("most {d}\n", .{most});
    try t.expect(most <= most_sprites and most * 2 > most_sprites);
}
