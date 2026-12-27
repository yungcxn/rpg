//! the pirate's change of hats on the world: its splashes, drops and the new weapon's first pieces

const fixed = @import("engine:fixed.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const pirate_pack = @import("../../art/form/pirate/pack.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const player_form_pirate = @import("../../player/form/pirate.zig");
const player_form_pirate_under = @import("../../player/form/pirate/under.zig");
const particle_kind = @import("../../fx/particle/kind.zig");

// frames of the bow: under water, up out of it, and the wet way back to his head
const dips_at = 7;
const rises_at = 11;
const wet_from = 12;
const wet_to = 16;
const crown_up = 26;

/// in and back he has cues and water of his own (pirate/Under.zig)
pub fn own_change(player: *const Player) bool {
    return player_form_pirate_under.changes(player);
}

pub fn step(scene: Scene, _: bool) void {
    const player = scene.player;
    if (player.form != .pirate or player.mode != .swap or player.flinching()) return;
    if (player.mode_ticks % fight_form_pirate.frame_ticks != 0) return;
    const frame = player.mode_ticks / fight_form_pirate.frame_ticks;
    const facing: usize = @backingInt(player_form_pirate.facing(player.dir));
    const feet = fixed.from_floats(player_form_pirate.ground(player.pos));

    if (frame == dips_at or frame == rises_at) {
        const at = feet + mirrored(player.dir == .left, pirate_pack.table.pool_at[facing]);
        scene.parts.burst(.drop, at, 1, if (frame == dips_at) 6 else 8, 0.8, 2.4);
        scene.sounds.insert(if (frame == dips_at) .splash else .water);
    } else if (frame >= wet_from and frame <= wet_to) {
        const hand = pirate_pack.table.hand[player_form_pirate.shown(player).frame()];
        const at = feet + mirrored(player.dir == .left, .{ hand[0], 0 });
        const up: f32 = @floatFromInt(-@as(i32, hand[1]));
        scene.parts.emit(.drop, at, up, .{ 0, 0, 0 });
    } else if (frame == pirate_pack.loose_frames) {
        scene.parts.burst(sheds(player.hats.set), feet, crown_up, 3, 0.6, 0.6);
    }
}

fn mirrored(left: bool, px: [2]i8) @Vector(2, i32) {
    return fixed.from_px(.{ if (left) -@as(i32, px[0]) else px[0], px[1] });
}

// what flies off the hat as it sits: the flag's embers, the gun's ash, the anchor's water, a
// feather, the captain's blood
fn sheds(hat: fight_form_pirate.Hat) particle_kind.Id {
    return switch (hat) {
        .tricorn => .ember_flake,
        .bicorn => .grime,
        .navy => .drop,
        .feather => .feather,
        .scarf => .blood,
    };
}

test "the bow splashes twice, drips and sheds, and its every deed is heard once" {
    const t = @import("std").testing;
    const Game = @import("../../Game.zig");
    var game = Game.init_plain();
    game.player.form = .pirate;
    game.player.mode = .swap;
    var splashes: usize = 0;
    var most: usize = 0;
    for (0..fight_form_pirate.swap_ticks) |tick| {
        game.player.mode_ticks = @intCast(tick);
        game.sounds = .empty;
        const before = game.parts.count(.drop);
        step(game.make_scene(), false);
        most = @max(most, game.parts.count(.drop) - before);
        splashes += @intFromBool(game.sounds.contains(.splash) or game.sounds.contains(.water));
    }
    try t.expectEqual(2, splashes);
    try t.expectEqual(8, most);
}
