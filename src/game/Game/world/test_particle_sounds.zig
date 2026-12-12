//! tests: particles touching down are heard by group, placed and thinned

const std = @import("std");
const engine = @import("engine");
const overworld = @import("../../world/overworld.zig");
const particles = @import("../../fx/particles.zig");
const kinds = @import("../../fx/particles/kinds.zig");
const sfx = @import("../../audio/sfx.zig");
const Game = @import("../../Game.zig");
const particle_sounds = @import("particle_sounds.zig");

// a touchdown `dx` px right of the player's feet
fn touch(g: *const Game, kind: kinds.Id, dx: f32) particles.Pool.Touch {
    const feet = g.player.feet_middle();
    return .{
        .x = @intFromFloat((feet[0] + dx) * engine.particles.pos_one),
        .y = @intFromFloat(feet[1] * engine.particles.pos_one),
        .kind = kind,
    };
}

test "touchdowns: a burst is one sound to its side, a lone one sometimes, far and embers never" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const ticks = 300;
    var burst_heard: u32 = 0;
    var lone_heard: u32 = 0;
    for (0..ticks) |tick| {
        g.tick = @intCast(tick);
        g.sounds = .empty;
        const burst: [8]particles.Pool.Touch = @splat(touch(&g, .spark, 60));
        particle_sounds.hear(&g, &burst);
        const e = g.sounds.of(.spark_land).?;
        try t.expect(e.pan > 0 and e.gain > 0);
        burst_heard += 1;

        g.sounds = .empty;
        particle_sounds.hear(&g, &.{touch(&g, .leaf_rust, -30)});
        if (g.sounds.of(.leaf_land)) |leaf| {
            try t.expect(leaf.pan < 0);
            lone_heard += 1;
        }

        g.sounds = .empty;
        particle_sounds.hear(&g, &.{ touch(&g, .drop, sfx.hear_px + 20), touch(&g, .ember, 5) });
        try t.expectEqual(@as(usize, 0), g.sounds.count());
    }
    try t.expectEqual(@as(u32, ticks), burst_heard);
    try t.expect(lone_heard > ticks / 5 and lone_heard < ticks / 2);
}

test "touchdowns: a spark burst thrown up beside the player is heard as it lands" {
    var g = Game.init_plain(&overworld.baked);
    g.weather_forced = .{};
    const feet = g.player.feet_middle();
    for (0..8) |i| {
        const spread: f32 = @floatFromInt(i);
        g.parts.emit(.spark, .{ feet[0] + 40, feet[1] }, 6, .{ spread * 0.1 - 0.4, 0, 0.5 });
    }
    var heard: u32 = 0;
    for (0..60) |_| {
        g.step(.empty);
        heard += @intFromBool(g.sounds.contains(.spark_land));
    }
    try std.testing.expect(heard > 0);
}
