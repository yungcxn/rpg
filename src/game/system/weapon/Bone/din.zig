//! the bone heard: dry knocks, it splits, he gnaws; what lies there comes up rib by rib and shuts

const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "wolf_bone_";
/// ticks its air is heard ahead of a blow, and after which the teeth start over on it
pub const swing_ahead = 4;
pub const gnaws_again = 40;

/// the set is balanced in itself: it stands at full gain
pub fn say(scene: Scene, comptime word: []const u8) void {
    scene.put(arm_sound.id(set ++ word, scene.player.gain, 0), Mixer.full, 0, 0);
}

/// `word` where it happens
pub fn say_from(scene: Scene, comptime word: []const u8, level: u2, at: @Vector(2, i32)) void {
    scene.play_from(arm_sound.id(set ++ word, level - 1, 0), at, 0);
}

/// what a foe adds to the blow it meets: the sharper the bone the harder, at last it goes through
pub fn hit_id(count: usize, gain: usize) recipe.Id {
    return switch (count) {
        0 => arm_sound.id(set ++ "knocks1", gain, 0),
        1 => arm_sound.id(set ++ "knocks2", gain, 0),
        else => arm_sound.id(set ++ "through", gain, 0),
    };
}

/// it splits and is one sharper
pub fn chips(scene: Scene, count: usize) void {
    if (count > 1) say(scene, "chips2") else say(scene, "chips1");
}

pub fn comes(scene: Scene, part: usize, level: u2, at: @Vector(2, i32)) void {
    switch (part) {
        0 => say_from(scene, "comes1", level, at),
        1 => say_from(scene, "comes2", level, at),
        else => say_from(scene, "comes3", level, at),
    }
}

pub fn tugs(scene: Scene, nth: usize) void {
    switch (nth) {
        0 => say(scene, "tugs1"),
        1 => say(scene, "tugs2"),
        else => say(scene, "tugs3"),
    }
}
