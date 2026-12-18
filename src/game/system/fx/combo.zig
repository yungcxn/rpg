//! the combo heard: each step of the player's blow chain a note higher, a long one's cadence

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const FxCombo = @import("../../fx/Combo.zig");
const Scene = @import("../Scene.zig");

// the step sound is made at the scale's top note and played down to its root
const step_pitch = blk: {
    var table: [FxCombo.scale.len]i8 = undefined;
    for (&table, FxCombo.scale) |*pitch, semis| {
        pitch.* = EngineAudioMixer.pitch_of(@floatFromInt(@as(i16, semis) - 12));
    }
    break :blk table;
};

pub fn step(scene: Scene) void {
    if (scene.combo.step()) scene.put(.combo_end, EngineAudioMixer.full, 0, 0);
}

/// a blow of the player's landed at `x` subpixels
pub fn landed(scene: Scene, x: i32) void {
    const steps = scene.combo.land() orelse return;
    scene.play_pitched(.combo_step, x, EngineAudioMixer.full, step_pitch[FxCombo.note_of(steps)]);
}

test "a swing's blow is the chain's first step; more climb the scale, a long one's cadence" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const FxNumbers = @import("../../fx/Numbers.zig");
    const fight_hit = @import("../fight/hit.zig");
    const test_util = @import("../test_util.zig");
    var game = Game.init_plain();
    const middle = test_util.mob_target(&game, 26);
    game.step(test_util.press(.attack));
    var first: ?i8 = null;
    for (0..test_util.light1.chain_from) |_| {
        game.step(.empty);
        if (game.sounds.of(.combo_step)) |entry| first = entry.pitch;
    }
    try t.expectEqual(step_pitch[0], first);

    const from = engine_fixed.from_floats(middle - @Vector(2, f32){ 20, 0 });
    for (1..FxCombo.cadence_from) |i| {
        _ = fight_hit.hit_mob(game.make_scene(), 0, .light, 1, 0, from, .thwack);
        try t.expectEqual(step_pitch[i], game.sounds.of(.combo_step).?.pitch);
        // the hit stop holds the world, the chain's clock with it
        while (game.juice.hit_stop > 0) game.step(.empty);
        game.step(.empty);
    }
    var cadences: usize = 0;
    for (0..3 * FxNumbers.chain_ticks) |_| {
        game.step(.empty);
        cadences += @intFromBool(game.sounds.contains(.combo_end));
    }
    try t.expectEqual(1, cadences);
}
