//! heart pieces lying in the world: taken once on touch, with a chime and a glint burst
const Scene = @import("../Scene.zig");
const fixed = @import("engine:fixed.zig");
const interact = @import("interact.zig");
const Skilltree = @import("../../Skilltree.zig");
const health = @import("../../player/health.zig");
const layout = @import("engine:shader/layout.zig");
const game_overworld = @import("../../overworld.zig");

const glints = 8;
const glint_speed = 0.6;
const glint_z = 6;

pub fn touch(scene: Scene, skilltree: *Skilltree) void {
    const feet = fixed.to_float(scene.player.feet_middle());
    for (game_overworld.built.heart_piece_pos, 0..) |spot, i| {
        if (scene.progress.pieces_taken.isSet(i) or !interact.in_tile(feet, spot)) continue;
        scene.progress.pieces_taken.set(i);
        add_heart(skilltree, scene.vitals);
        scene.sounds.insert(.heart_piece);
        const mid = @Vector(2, f32){
            spot[0] + layout.tile_px / 2,
            spot[1] + layout.tile_px / 2,
        };
        scene.parts.burst(.glint, fixed.from_floats(mid), glint_z, glints, glint_speed, 1.2);
    }
}

/// a heart piece counted: a heart filled up heals the player whole
pub fn add_heart(skilltree: *Skilltree, vitals: *health.Vitals) void {
    const was = skilltree.max_health;
    skilltree.add_heart_piece();
    if (skilltree.max_health > was) vitals.health = skilltree.max_health;
}

/// a vessel piece counted: a vessel filled up refills stamina and mana
pub fn add_vessel(skilltree: *Skilltree, vitals: *health.Vitals) void {
    const was = skilltree.vessel;
    skilltree.add_vessel_piece();
    if (skilltree.vessel == was) return;
    const full = health.in_parts(skilltree.vessel);
    vitals.stamina = full;
    vitals.mana = full;
}

test "walking onto a piece takes it once: a piece counted, chime, glints, no second take" {
    const Game = @import("../../Game.zig");
    const std = @import("std");
    var game = Game.init_plain();
    try std.testing.expect(game_overworld.built.heart_piece_pos.len > 0);
    const spot = game_overworld.built.heart_piece_pos[0];
    const before = game.skilltree.heart_pieces;
    game.player.place(fixed.from_floats(spot));
    const at = fixed.to_float(game.player.feet_middle());
    const half = layout.tile_px / 2;
    const centred = spot + @as(@Vector(2, f32), @splat(half)) - (at - spot);
    game.player.place(fixed.from_floats(centred));
    touch(game.make_scene(), &game.skilltree);
    try std.testing.expect(game.progress.pieces_taken.isSet(0));
    try std.testing.expect(game.sounds.contains(.heart_piece));
    try std.testing.expect(game.parts.count(.glint) > 0);
    try std.testing.expectEqual(before + 1, game.skilltree.heart_pieces);
    touch(game.make_scene(), &game.skilltree);
    try std.testing.expectEqual(before + 1, game.skilltree.heart_pieces);
}
