//! the cyborg in the game: its arms' tree levels, the hold's and releases' sounds, the dash ring

const std = @import("std");
const combat = @import("../../fight/combat.zig");
const Scene = @import("../Scene.zig");
const Skilltree = @import("../../Skilltree.zig");
const recipe = @import("recipe");
const fight_form_cyborg = @import("../../fight/form/cyborg.zig");
const arm_band = @import("../../art/form/cyborg/arm_band.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const Mixer = @import("engine:audio/Mixer.zig");

// the arms that are finished (own bodies, effects and sounds as accepted): only these reach a
// player; a dev holds the others by `Skilltree.arms_undrawn` (ctl weapon <arm>)
pub const drawn: std.EnumSet(arm_band.Arm) = .initMany(&.{ .punch, .staff, .fangs, .pipe, .fork });

/// the arms he holds by level, 0: not owned or not finished
pub fn levels(tree: *const Skilltree) fight_form_cyborg.Levels {
    var out: fight_form_cyborg.Levels = .initFill(0);
    for (std.enums.values(arm_band.Arm)) |arm| {
        if (drawn.contains(arm) or tree.arms_undrawn) out.set(arm, tree.arm_level(arm));
    }
    return out;
}

const release_sounds = std.EnumArray(enum { buster, punch }, [load.stages]recipe.Id).init(.{
    .buster = .{
        .cyborg_cannon_1, .cyborg_cannon_2, .cyborg_cannon_3, .cyborg_cannon_4, .cyborg_cannon_5,
    },
    .punch = .{
        .cyborg_punch_1, .cyborg_punch_2, .cyborg_punch_3, .cyborg_punch_4, .cyborg_punch_5,
    },
});

// a release's own sound by its stage (the user 2026-12-07: each punch level its own event)
pub fn release_sound(weapon: combat.Weapon, move: combat.Move) ?recipe.Id {
    const stage = load.stage_of_move(move);
    if (stage == 0) return null;
    return switch (weapon) {
        .buster => release_sounds.get(.buster)[stage - 1],
        .punch => release_sounds.get(.punch)[stage - 1],
        else => null,
    };
}

// a stage's loading over the one before: a whole step, in Mixer.pitch_unit
const level_step = 31;

// the held voice his load sounds on
const load_voice = 0;

// the hold: the arm loading as it reaches each stage, a whole step higher each; the shot cuts it
pub fn hold(scene: Scene) void {
    const player = scene.player;
    const stage = player.charge_stage();
    if (stage == 0) return;
    const pitch: i8 = @intCast(@as(i16, stage - 1) * level_step);
    scene.sounds.held[load_voice] = .{
        .head = @backingInt(recipe.Id.cyborg_charge),
        .gain = Mixer.full,
        .pitch = pitch,
        .take = stage,
    };
}

test "every release has its stage's own sound, cannon and punch apart" {
    var seen: std.EnumSet(recipe.Id) = .empty;
    for (1..load.stages + 1) |k| {
        const move = load.release(@intCast(k));
        for ([_]combat.Weapon{ .buster, .punch }) |weapon| {
            const sound = release_sound(weapon, move).?;
            try std.testing.expect(!seen.contains(sound));
            seen.insert(sound);
        }
        try std.testing.expectEqual(@as(?recipe.Id, null), release_sound(.saber, move));
    }
    try std.testing.expectEqual(@as(?recipe.Id, null), release_sound(.punch, .light1));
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
