//! the cyborg in the game: its arms' tree levels, the hold's and releases' sounds, the dash ring

const std = @import("std");
const fight_combat = @import("../../fight/combat.zig");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const Skilltree = @import("../../Skilltree.zig");
const recipes = @import("recipes");
const fight_forms_cyborg = @import("../../fight/forms/cyborg.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");

// the arms whose moves are drawn (own body, effect and sound as accepted); the rest stay out
// of the hand until their art lands, never fighting with a borrowed body
// (cyborg-phase-2-moves: the saber, then the cannon, then the punch)
pub const drawn: std.EnumSet(fight_forms_cyborg.Arm) = .empty;

// the skill tree's levels: the saber and the punch only with their tools, the cannon comes with the
// form; an arm not drawn yet is not owned
pub fn levels(tree: *const Skilltree) fight_forms_cyborg.Levels {
    var out: fight_forms_cyborg.Levels = .init(.{
        .saber = if (tree.tools.contains(.beam_saber)) tree.level(.saber) else 0,
        .cannon = tree.level(.cannon),
        .punch = if (tree.tools.contains(.overdrive_punch)) tree.level(.punch) else 0,
    });
    for (std.enums.values(fight_forms_cyborg.Arm)) |arm| if (!drawn.contains(arm)) out.set(arm, 0);
    return out;
}

const cannon_sounds = [fight_forms_cyborg.charge_levels]recipes.Id{
    .cyborg_cannon_1, .cyborg_cannon_2, .cyborg_cannon_3, .cyborg_cannon_4, .cyborg_cannon_5,
};
const punch_sounds = [fight_forms_cyborg.charge_levels]recipes.Id{
    .cyborg_punch_1, .cyborg_punch_2, .cyborg_punch_3, .cyborg_punch_4, .cyborg_punch_5,
};

// a release's own sound by its level (the user 2026-12-07: each punch level its own event)
pub fn release_sound(weapon: fight_combat.Weapon, move: fight_combat.Move) ?recipes.Id {
    const level = fight_forms_cyborg.level_of_move(move) orelse return null;
    return switch (weapon) {
        .cannon => cannon_sounds[level - 1],
        .punch => punch_sounds[level - 1],
        else => null,
    };
}

// semitones a level's loading plays over the one before, as pitch units
const level_step = 31;

// the hold: the arm loading each time it reaches a level from 2 on, a whole step higher each
// (level 1 is the tap, it loads nothing)
pub fn hold(scene: Scene) void {
    const player = scene.player;
    const level = player.charge_level();
    if (level < 2 or player.arms.charge != fight_forms_cyborg.charge_at[level - 1]) return;
    const pitch: i8 = @intCast(@as(i16, level - 2) * level_step);
    scene.put(.cyborg_charge, EngineAudioMixer.full, 0, pitch);
}

test "every release has its level's own sound, cannon and punch apart" {
    var seen: std.EnumSet(recipes.Id) = .empty;
    for (1..fight_forms_cyborg.charge_levels + 1) |k| {
        const move = fight_forms_cyborg.release(@intCast(k));
        for ([_]fight_combat.Weapon{ .cannon, .punch }) |weapon| {
            const sound = release_sound(weapon, move).?;
            try std.testing.expect(!seen.contains(sound));
            seen.insert(sound);
        }
        try std.testing.expectEqual(@as(?recipes.Id, null), release_sound(.beam_blue, move));
    }
    try std.testing.expectEqual(@as(?recipes.Id, null), release_sound(.punch, .light1));
}

pub const ring_count = 28;
const ring_speed = 2.2;
const ground_squash = 0.5;

/// after the player's update (`was_rolling` the mode before it): the cyborg's dash lands in a
/// ring of light on the ground
pub fn step(scene: Scene, was_rolling: bool) void {
    const player = scene.player;
    const landed = was_rolling and (player.mode != .roll or player.events.rolled);
    if (player.form != .cyborg or !landed) return;
    const at = player.feet_middle();
    for (0..ring_count) |i| {
        const turn = std.math.tau * @as(f32, @floatFromInt(i)) / ring_count;
        const vel = [3]f32{
            @cos(turn) * ring_speed,
            @sin(turn) * ring_speed * ground_squash,
            0,
        };
        scene.parts.emit(.trail, at, 0, vel);
    }
}

pub fn own_change(_: *const Player) bool {
    return false;
}
