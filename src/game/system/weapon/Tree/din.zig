//! the tree heard: it booms where it strikes, creaks as it falls, rattles as he climbs

const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_wolf_tree = @import("../../../fight/form/wolf/tree.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "wolf_tree_";
/// ticks a light's air is heard ahead of it, and after which the roll's sound starts over
pub const swing_ahead = 8;
pub const rolls_again = 54;

/// the set is balanced in itself: it stands at full gain
pub fn say(scene: Scene, comptime word: []const u8) void {
    scene.put(arm_sound.id(set ++ word, scene.player.gain, 0), Mixer.full, 0, 0);
}

/// `word` where it happens
pub fn say_from(
    scene: Scene,
    comptime word: []const u8,
    level: u2,
    at: @Vector(2, i32),
) void {
    scene.play_from(arm_sound.id(set ++ word, level - 1, 0), at, 0);
}

// `word` 1 to 3
fn nth_id(comptime word: []const u8, nth: usize, gain: usize) recipe.Id {
    return switch (nth) {
        0, 1 => arm_sound.id(set ++ word ++ "1", gain, 0),
        2 => arm_sound.id(set ++ word ++ "2", gain, 0),
        else => arm_sound.id(set ++ word ++ "3", gain, 0),
    };
}

/// what a foe adds to the blow it meets, by the lumps in the roots
pub fn hit_id(move: combat.Move, gain: usize) recipe.Id {
    const blow = fight_form_wolf_tree.struck(move) orelse
        return if (move == fight_form_wolf_tree.swipes)
            arm_sound.id("wolf_claws_light1", gain, 0)
        else
            arm_sound.id(set ++ "clods", gain, 0);
    if (!blow.pound) return arm_sound.id(set ++ "ploughs2", gain, 0);
    return nth_id("pounds", @as(usize, blow.load) + 1, gain);
}

/// the ball on the ground, whoever it met
pub fn strikes(scene: Scene, move: combat.Move) void {
    if (scene.swing.mobs.count() > 0) return;
    scene.put(hit_id(move, scene.player.gain), Mixer.full, 0, 0);
}

/// a lump more in the roots, a stage higher in the crown
pub fn loads(scene: Scene, count: usize) void {
    scene.put(nth_id("loads", count, scene.player.gain), Mixer.full, 0, 0);
}
pub fn climbs(scene: Scene, stage: usize) void {
    scene.put(nth_id("climbs", stage, scene.player.gain), Mixer.full, 0, 0);
}
