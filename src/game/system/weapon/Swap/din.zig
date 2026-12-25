//! the change of weapon heard: each leaves him and comes to him in its own matter, on its ticks

const Mixer = @import("engine:audio/Mixer.zig");
const fight_form_wolf = @import("../../../fight/form/wolf.zig");
const FightFormWolfChange = @import("../../../fight/form/wolf/Change.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

/// what is said at `tick` of the half about `set`
pub fn says(
    scene: Scene,
    half: FightFormWolfChange.Half,
    set: fight_form_wolf.Set,
    tick: u32,
) void {
    switch (half) {
        .off => switch (set) {
            .claws => switch (tick) {
                0 => say(scene, "claws_drop1"),
                4 => say(scene, "claws_drop2"),
                8 => say(scene, "claws_drop3"),
                else => {},
            },
            .night => if (tick == 0) say(scene, "night_run"),
            .jaw => switch (tick) {
                0 => say(scene, "jaw_open"),
                12 => say(scene, "jaw_fall"),
                else => {},
            },
            .tree => if (tick == 2) say(scene, "tree_drop"),
            .bone => switch (tick) {
                6 => say(scene, "bone_let"),
                12 => say(scene, "bone_lie"),
                else => {},
            },
            .howl => if (tick == 2) say(scene, "howl_drop"),
            .ring => if (tick == 0) say(scene, "ring_leave"),
        },
        .on => switch (set) {
            .claws => switch (tick) {
                FightFormWolfChange.claws_at[0] => say(scene, "claws_drive1"),
                FightFormWolfChange.claws_at[1] => say(scene, "claws_drive2"),
                FightFormWolfChange.claws_at[2] => say(scene, "claws_drive3"),
                FightFormWolfChange.claws_tried_at => say(scene, "claws_spark"),
                else => {},
            },
            .night => switch (tick) {
                0 => say(scene, "night_spread"),
                16 => say(scene, "night_coat"),
                else => {},
            },
            .jaw => switch (tick) {
                FightFormWolfChange.jaw_worn_at => say(scene, "jaw_yawn"),
                FightFormWolfChange.jaw_shuts_at => say(scene, "jaw_shut"),
                FightFormWolfChange.jaw_torn_at => say(scene, "jaw_tear"),
                else => {},
            },
            .tree => switch (tick) {
                FightFormWolfChange.tree_pulls_at[0] => say(scene, "tree_pull1"),
                FightFormWolfChange.tree_pulls_at[1] => say(scene, "tree_pull2"),
                FightFormWolfChange.tree_pulls_at[2] => say(scene, "tree_pull3"),
                else => {},
            },
            .bone => switch (tick) {
                FightFormWolfChange.bone_digs_at[0] => say(scene, "bone_dig1"),
                FightFormWolfChange.bone_digs_at[1] => say(scene, "bone_dig2"),
                FightFormWolfChange.bone_digs_at[2] => say(scene, "bone_dig3"),
                FightFormWolfChange.bone_digs_at[3] => say(scene, "bone_dig4"),
                FightFormWolfChange.bone_out_at => say(scene, "bone_out"),
                else => {},
            },
            .howl => switch (tick) {
                0 => say(scene, "howl_fill"),
                14 => say(scene, "howl_break"),
                FightFormWolfChange.howl_calls_at => say(scene, "howl_call"),
                else => {},
            },
            .ring => switch (tick) {
                4 => say(scene, "ring_call"),
                FightFormWolfChange.ring_eyes => say(scene, "ring_eyes"),
                FightFormWolfChange.ring_there => say(scene, "ring_there"),
                else => {},
            },
        },
    }
}

/// the set is balanced in itself: it stands at full gain
fn say(scene: Scene, comptime word: []const u8) void {
    scene.put(arm_sound.id("wolf_swap_" ++ word, scene.player.gain, 0), Mixer.full, 0, 0);
}
