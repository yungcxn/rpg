//! tests: particles touching down are heard by group, placed and thinned

const engine_fixed = @import("engine:fixed.zig");
const std = @import("std");
const engine_particle = @import("engine:particle.zig");
const fx_particle = @import("../../fx/particle.zig");
const fx_particle_kind = @import("../../fx/particle/kind.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const Game = @import("../../Game.zig");
const particle_sound = @import("particle_sound.zig");

// a touchdown `dx` px right of the player's feet
fn touch(game: *const Game, kind: fx_particle_kind.Id, dx: f32) fx_particle.Pool.Touch {
    const feet = engine_fixed.to_float(game.player.feet_middle());
    return .{
        .x = @intFromFloat((feet[0] + dx) * engine_particle.pos_one),
        .y = @intFromFloat(feet[1] * engine_particle.pos_one),
        .kind = kind,
    };
}

test "touchdowns: a burst is one sound to its side, a lone one sometimes, far and embers never" {
    const t = std.testing;
    var game = Game.init_plain();
    const ticks = 300;
    var burst_heard: u32 = 0;
    var lone_heard: u32 = 0;
    for (0..ticks) |tick| {
        game.tick = @intCast(tick);
        game.sounds = .empty;
        const burst: [8]fx_particle.Pool.Touch = @splat(touch(&game, .spark, 60));
        particle_sound.hear(game.make_scene(), &burst);
        const landed = game.sounds.of(.spark_land).?;
        try t.expect(landed.pan > 0 and landed.gain > 0);
        burst_heard += 1;

        game.sounds = .empty;
        particle_sound.hear(game.make_scene(), &.{touch(&game, .leaf_rust, -30)});
        if (game.sounds.of(.leaf_land)) |leaf| {
            try t.expect(leaf.pan < 0);
            lone_heard += 1;
        }

        game.sounds = .empty;
        const unheard = [_]fx_particle.Pool.Touch{
            touch(&game, .drop, audio_sfx.hear_px + 20),
            touch(&game, .ember, 5),
        };
        particle_sound.hear(game.make_scene(), &unheard);
        try t.expectEqual(@as(usize, 0), game.sounds.count());
    }
    try t.expectEqual(@as(u32, ticks), burst_heard);
    try t.expect(lone_heard > ticks / 5 and lone_heard < ticks / 2);
}

test "touchdowns: a spark burst thrown up beside the player is heard as it lands" {
    var game = Game.init_plain();
    game.weather_forced = .{};
    const feet = engine_fixed.to_float(game.player.feet_middle());
    for (0..8) |i| {
        const spread: f32 = @floatFromInt(i);
        game.parts.emit(.spark, .{ feet[0] + 40, feet[1] }, 6, .{ spread * 0.1 - 0.4, 0, 0.5 });
    }
    var heard: u32 = 0;
    for (0..60) |_| {
        game.step(.empty);
        heard += @intFromBool(game.sounds.contains(.spark_land));
    }
    try std.testing.expect(heard > 0);
}
