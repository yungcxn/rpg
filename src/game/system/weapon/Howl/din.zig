//! the howl heard by those it strikes: one slam, then deaf ears, a ring and the own heart

const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_wolf_howl = @import("../../../fight/form/wolf/howl.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "wolf_howl_";
/// the tick of a bite its air is heard at
pub const swings_at = 4;
/// the growl is one voice in so many pieces, said on end: let go it is not heard on
const growl_pieces = 3;
pub const growl_ticks = 30;

/// the set is balanced in itself: it stands at full gain
pub fn say(scene: Scene, comptime word: []const u8) void {
    scene.put(arm_sound.id(set ++ word, scene.player.gain, 0), Mixer.full, 0, 0);
}

// `word` 1 to 3
fn nth(scene: Scene, comptime word: []const u8, number: usize) void {
    switch (number) {
        0, 1 => say(scene, word ++ "1"),
        2 => say(scene, word ++ "2"),
        else => say(scene, word ++ "3"),
    }
}

pub fn breathes(scene: Scene, breaths: usize) void {
    nth(scene, "breathes", breaths);
}

pub fn growls(scene: Scene, piece: usize) void {
    nth(scene, "growls", 1 + piece % growl_pieces);
}

/// a breath of the long howl, the first, second or third
pub fn wails(scene: Scene, number: usize) void {
    nth(scene, "wails", number);
}

/// what lets go of him
pub fn lets_go(scene: Scene, off: fight_form_wolf_howl.Off) void {
    switch (off.kind) {
        .bark => say(scene, "barks"),
        .blast => nth(scene, "howls", off.breaths),
        .ride => say(scene, "leaps"),
        .growl, .howl, .ribs => {},
    }
}

/// what a foe adds to the bite it meets
pub fn hit_id(move: combat.Move, gain: usize) recipe.Id {
    return switch (fight_form_wolf_howl.act_of(move) orelse .first) {
        .second, .over => arm_sound.id(set ++ "rakes", gain, 0),
        .third => if (fight_form_wolf_howl.tosses(move, gain))
            arm_sound.id(set ++ "tosses", gain, 0)
        else
            arm_sound.id(set ++ "snaps", gain, 0),
        .first, .full, .growls, .hushes, .barks, .blasts, .fills => arm_sound.id(
            set ++ "snaps",
            gain,
            0,
        ),
        .howl1, .howl2, .howl3 => arm_sound.id(set ++ "snaps", gain, 0),
    };
}
