//! the zombie himself heard: his limp over the ground's steps, the lurch, his crows

const recipe = @import("recipe");
const Rng = @import("engine:Rng.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../../weapon/arm_sound.zig");
const player_look = @import("../../../player/look.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const shackles = @import("../../../player/form/zombie/shackles.zig");

/// frames from the good foot down to the other pulled after it
const drags_after = 2;
/// and to his chains after them
const chains_after = 3;
const chains_after_leap = 1;
const wander_most = 5;
const take_salt = 0x2D0D;

/// after the stride, `was`: the frame he showed before it
pub fn limps(scene: Scene, was: u32) void {
    const player = scene.player;
    const now = player_look.frame(player);
    if (player.form != .zombie or now == was) return;
    const contacts = player_look.contacts(player);
    switch (player.mode) {
        .walk => {
            if (now == contacts[0]) says(scene, "foot");
            if (now == contacts[0] + drags_after) says(scene, "drag");
            if (now == contacts[0] + chains_after) chains(scene, "chain");
        },
        .run => {
            if (now == contacts[0] or now == contacts[1]) says(scene, "run");
            if (now == contacts[1] + chains_after_leap) chains(scene, "chain");
        },
        .idle, .roll, .attack, .morph, .swap => {},
    }
}

/// one of his own sounds, by its label in recipe/form/zombie/himself.zig
pub fn says(scene: Scene, comptime label: []const u8) void {
    const level = player_form_zombie.body_level(scene.player);
    scene.put(sound_of(scene, label, level), arm_sound.set_gain, 0, scene.wander(wander_most));
}

/// his own chains, where he drags any
pub fn chains(scene: Scene, comptime label: []const u8) void {
    if (shackles.chains(scene.player) > 0) says(scene, label);
}

/// a crow's, `at` px over the ground it is above
pub fn crow(scene: Scene, comptime label: []const u8, level: u2, at: [3]f32) void {
    const off = scene.wander(wander_most);
    const from = [2]f32{ at[0], at[1] };
    arm_sound.heard(scene, sound_of(scene, label, level), from, off);
}

fn sound_of(scene: Scene, comptime label: []const u8, level: u2) recipe.Id {
    return arm_sound.id("zombie_" ++ label, level - 1, Rng.hash(scene.tick, take_salt) & 1);
}

test {
    _ = @import("test_own_sounds.zig");
}
