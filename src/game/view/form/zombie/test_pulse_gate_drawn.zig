//! tests: the gate that listens keeps to its sprites through all it does, nothing of it far off

const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const PulseGate = @import("../../../system/form/zombie/PulseGate.zig");
const test_util = @import("../../../system/test_util.zig");
const pulse_gate_drawn = @import("pulse_gate_drawn.zig");

const t = std.testing;
const view = [2]f32{ 320, 180 };

test "the gate that listens keeps to its sprites, a man refused or the zombie let through" {
    const most_sprites = pulse_gate_drawn.max_sprites;
    var room: Sorted.Buffers(most_sprites * 2, 8) = .{};
    var most: usize = 0;
    for ([_]bool{ false, true }) |is_zombie| {
        var game = Game.init();
        game.mobs.n = 0;
        game.step(.empty);
        if (is_zombie) game.player.form = .zombie;
        test_util.feet_at(&game, fixed.from_px(.{ PulseGate.foot[0], PulseGate.foot[1] + 30 }));
        game.player.dir = .up;
        for (0..400) |_| {
            game.vitals.form_time = 60_000;
            game.step(test_util.press(.up));
            var sorted = room.sorted();
            const x: f32 = @floatFromInt(PulseGate.foot[0] - 160);
            const y: f32 = @floatFromInt(PulseGate.foot[1] - 90);
            pulse_gate_drawn.add(&sorted, &game, .{ x, y }, view);
            most = @max(most, sorted.n);
            try t.expect(sorted.n >= 5);
            sorted = room.sorted();
            pulse_gate_drawn.add(&sorted, &game, .{ x + 400, y }, view);
            try t.expectEqual(0, sorted.n);
        }
    }
    errdefer std.debug.print("most {d}\n", .{most});
    try t.expect(most <= most_sprites and most * 2 > most_sprites);
}
