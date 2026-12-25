//! the night heard: frost as he draws it, the run that drags it, what stands up in it

const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_wolf_night = @import("../../../fight/form/wolf/night.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "wolf_night_";
/// ticks a light's air is heard ahead of it, and after which the run's sound starts over
const swing_ahead = 6;
const drags_again = 92;

/// the set is balanced in itself: it stands at full gain
pub fn say(scene: Scene, comptime word: []const u8, level: usize) void {
    scene.put(arm_sound.id(set ++ word, level, 0), Mixer.full, 0, 0);
}

/// `word` where it happens
pub fn say_from(
    scene: Scene,
    comptime word: []const u8,
    level: usize,
    at: @Vector(2, i32),
) void {
    scene.play_from(arm_sound.id(set ++ word, level, 0), at, 0);
}

/// what a foe adds to the blow it meets
pub fn hit_id(move: combat.Move, level: usize) recipe.Id {
    return switch (fight_form_wolf_night.act_of(move) orelse .first) {
        .first, .calls, .gathers => arm_sound.id(set ++ "rakes1", level, 0),
        .second => arm_sound.id(set ++ "rakes2", level, 0),
        .third => arm_sound.id(set ++ "rakes3", level, 0),
        .drags => arm_sound.id(set ++ "passes", level, 0),
        .throws => arm_sound.id(set ++ "throws", level, 0),
    };
}

/// tick `ticks` of his move: what starts on it, whoever it meets
pub fn moves(scene: Scene, move: combat.Move, ticks: u32) void {
    const level = scene.player.gain;
    switch (fight_form_wolf_night.act_of(move) orelse return) {
        .drags => {
            if (ticks % drags_again == 0) say(scene, "drags", level);
        },
        .calls => if (ticks == 0) say(scene, "calls", level),
        .throws => if (ticks == 0) say(scene, "swing", level),
        .first, .second, .third => {
            const swung = fight_form_wolf_night.blow_at(move, ticks + swing_ahead, level);
            if (swung) |blow| if (blow.at == ticks + swing_ahead) say(scene, "swing", level);
        },
        .gathers => {},
    }
}

/// a light goes through the air of the place it smears; met by none it is heard all the same
pub fn lands(scene: Scene, move: combat.Move) void {
    if (scene.swing.mobs.count() > 0) return;
    scene.put(hit_id(move, scene.player.gain), Mixer.full, 0, 0);
}

/// stage `stage` of the gather begins, from 1
pub fn gathers(scene: Scene, stage: usize) void {
    const level = scene.player.gain;
    switch (stage) {
        1 => say(scene, "gathers1", level),
        2 => say(scene, "gathers2", level),
        else => say(scene, "gathers3", level),
    }
}
