//! the cyborg in the game: its arms' tree levels, the punch's load heard, the dash ring

const std = @import("std");
const Scene = @import("../Scene.zig");
const Skilltree = @import("../../Skilltree.zig");
const recipe = @import("recipe");
const fight_form_cyborg = @import("../../fight/form/cyborg.zig");
const arm_band = @import("../../art/form/cyborg/arm_band.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const fight_form_cyborg_punch = @import("../../fight/form/cyborg/punch.zig");
const player_look = @import("../../player/look.zig");
const Player = @import("../../Player.zig");
const Held = @import("engine:audio/Held.zig");
const Mixer = @import("engine:audio/Mixer.zig");

// the arms that are finished (own bodies, effects and sounds as accepted): only these reach a
// player; a dev holds the others by `Skilltree.arms_undrawn` (ctl weapon <arm>)
pub const drawn: std.EnumSet(arm_band.Arm) = .initMany(&.{
    .saber,    .buster,  .punch, .staff, .fangs, .iron, .wheel,
    .umbrella, .thrower, .pipe,  .drill, .fork,
});

/// the arms he holds by level, 0: not owned or not finished
pub fn levels(tree: *const Skilltree) fight_form_cyborg.Levels {
    var out: fight_form_cyborg.Levels = .initFill(0);
    for (std.enums.values(arm_band.Arm)) |arm| {
        if (drawn.contains(arm) or tree.arms_undrawn) out.set(arm, tree.arm_level(arm));
    }
    return out;
}

/// in and back he has cues and pictures of his own (cyborg/Change.zig)
pub fn own_change(player: *const Player) bool {
    return player.mode == .morph and player.drawn_id() == .cyborg;
}

// the held voice his load sounds on
const load_voice = 0;

/// the punch's engine; the buster's load is heard from its own system (weapon/Buster/turbine.zig)
pub fn hold(scene: Scene) void {
    if (scene.player.in_hand() == .punch) engine_runs(scene, scene.player.charge_stage());
}

const engine_turns = [3]recipe.Id{
    .cyborg_punch_lift_1, .cyborg_punch_lift_2, .cyborg_punch_lift_3,
};
const engine_catches = [load.stages]recipe.Id{
    .cyborg_punch_load1, .cyborg_punch_load2, .cyborg_punch_load3, .cyborg_punch_load4,
    .cyborg_punch_load5,
};
const engine_runs_on = [load.stages]recipe.Id{
    .cyborg_punch_load1_hold, .cyborg_punch_load2_hold, .cyborg_punch_load3_hold,
    .cyborg_punch_load4_hold, .cyborg_punch_load5_hold,
};

// the punch's engine: it turns over as the fist goes up, then each stage catches and runs on
fn engine_runs(scene: Scene, stage: u3) void {
    const player = scene.player;
    if (stage == 0 and player_look.loading(player) == null) return;
    const head = if (stage == 0) engine_turns[player.gain] else engine_catches[stage - 1];
    scene.sounds.held[load_voice] = .{
        .head = @backingInt(head),
        .loop = if (stage == 0) Held.none else @backingInt(engine_runs_on[stage - 1]),
        .gain = Mixer.gain_of(fight_form_cyborg_punch.sound_share),
        .take = stage,
    };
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
