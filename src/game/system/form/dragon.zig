//! the dragon in the game: grass and dust where he brakes and glides

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const player_form_dragon = @import("../../player/form/dragon.zig");
const dragon_pack = @import("../../art/form/dragon/pack.zig");
const system_fx_particle = @import("../fx/particle.zig");

/// px from his middle by his level: the tips of his open wings, his heels as he brakes
const tips = [dragon_pack.levels]f32{ 13, 25, 32 };
const heels = [dragon_pack.levels]f32{ 9, 11, 14 };
// on the ground behind him: a green blade before his black body is a hole in it
const behind = -2;

/// after the player's update; his steps throw theirs as anyone's do (player/sound.zig)
pub fn step(scene: Scene, _: bool) void {
    const player = scene.player;
    if (player.form != .dragon or player.mode == .morph) return;
    const now = player_form_dragon.shown(player);
    if (!now.began()) return;
    const level = player_form_dragon.body_level(player) - 1;
    switch (now.hit() orelse return) {
        .step, .land => {},
        .skid => for ([_]f32{ -1, 1 }) |side| {
            kick(scene, .{ side * heels[level], behind }, if (side < 0) std.math.pi else 0, 1);
        },
        .go => for ([_]f32{ -1, 1 }) |side| {
            const out: f32 = if (side < 0) std.math.pi else 0;
            kick(scene, .{ side * heels[level], behind }, out, 2 + @as(usize, level));
        },
        // the grass under one wing tip, then under the other
        .wake => {
            const side: f32 = if (now.at % 2 == 0) -1 else 1;
            const at: [2]f32 = switch (player.dir) {
                .left, .right => .{ 0, side * 5 + behind },
                .up, .down => .{ side * tips[level], behind },
            };
            kick(scene, at, player.dir.angle() + std.math.pi, 2);
        },
    }
}

fn kick(scene: Scene, off: [2]f32, way: f32, motes: usize) void {
    const at = scene.player.feet_middle() + fixed.from_floats(off);
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, way, 0.6, motes);
}

test "his glide sweeps the grass under his wings, his walk leaves that to his steps" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const test_util = @import("../test_util.zig");
    var game = Game.init_plain();
    game.player.form = .dragon;
    game.player.scariness = 2;
    game.step(test_util.press(.roll));
    var thrown: usize = 0;
    for (0..40) |_| {
        const before = game.parts.count(.blade) + game.parts.count(.dust);
        game.step(.{});
        thrown += (game.parts.count(.blade) + game.parts.count(.dust)) -| before;
    }
    try t.expect(thrown > 3);
}
