//! the iron jaw heard: air, the bite, each notch wound and let off, the leap and what shuts there

const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_wolf_jaw = @import("../../../fight/form/wolf/jaw.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "wolf_jaw_";
/// ticks a light's air is heard ahead of it
const swing_ahead = 8;

/// the set is balanced in itself: it stands at full gain
fn say(scene: Scene, comptime word: []const u8) void {
    scene.put(arm_sound.id(set ++ word, scene.player.gain, 0), Mixer.full, 0, 0);
}

// `word` 1 to 3
fn nth_id(comptime word: []const u8, nth: usize, gain: usize) recipe.Id {
    return switch (nth) {
        0, 1 => arm_sound.id(set ++ word ++ "1", gain, 0),
        2 => arm_sound.id(set ++ word ++ "2", gain, 0),
        else => arm_sound.id(set ++ word ++ "3", gain, 0),
    };
}

fn say_nth(scene: Scene, comptime word: []const u8, nth: usize) void {
    scene.put(nth_id(word, nth, scene.player.gain), Mixer.full, 0, 0);
}

/// what a foe adds to the blow it meets
pub fn hit_id(move: combat.Move, gain: usize) recipe.Id {
    if (fight_form_wolf_jaw.leapt(move)) |notches| return nth_id("snaps", notches, gain);
    return switch (fight_form_wolf_jaw.act_of(move) orelse .aside) {
        .aside => nth_id("bites", 1, gain),
        .over => nth_id("bites", 2, gain),
        .under => nth_id("bites", 3, gain),
        .offs, .stops, .digs, .leap0, .leap1, .leap2, .leap3 => arm_sound.id(
            set ++ "strikes",
            gain,
            0,
        ),
    };
}

/// tick `ticks` of a light: its air ahead of the bite
pub fn swings(scene: Scene, move: combat.Move, ticks: u32) void {
    const ahead = ticks + swing_ahead;
    const blow = fight_form_wolf_jaw.blow_at(move, ahead, scene.player.gain) orelse return;
    if (blow.at == ahead) say(scene, "swing");
}

/// iron on iron: it shuts in the air all the same
pub fn shuts(scene: Scene, move: combat.Move) void {
    if (scene.swing.mobs.count() > 0) return;
    scene.put(hit_id(move, scene.player.gain), Mixer.full, 0, 0);
}

pub fn digs(scene: Scene) void {
    say(scene, "digs");
}

pub fn leaps(scene: Scene, notches: usize) void {
    say_nth(scene, "leaps", notches);
}

/// the spring stood at `had` notches a tick ago
pub fn turns(scene: Scene, had: u2, notches: u2) void {
    if (notches > had) return say_nth(scene, "winds", notches);
    if (had > 0 and scene.player.move == fight_form_wolf_jaw.offs) say_nth(scene, "lets", had);
}
