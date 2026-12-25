//! the pack heard: one growls, the next answers; the nearer, the shorter

const fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const fight_form_wolf = @import("../../../fight/form/wolf.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "wolf_ring_";
/// ticks a light's air is heard ahead of it
pub const swing_ahead = 6;

// their level, also when he has let go of the ring and they still hold a foe
fn gain_of(player: *const Player) u2 {
    return fight_form_wolf.level_of(player.beast.held.levels, .ring) - 1;
}

/// the set is balanced in itself: it stands at full gain
pub fn say(scene: Scene, comptime word: []const u8) void {
    scene.put(arm_sound.id(set ++ word, gain_of(scene.player), 0), Mixer.full, 0, 0);
}

/// `word` where a wolf is
pub fn say_from(scene: Scene, comptime word: []const u8, at: @Vector(2, f32), pitch: i8) void {
    const id = arm_sound.id(set ++ word, gain_of(scene.player), 0);
    scene.play_from(id, fixed.from_floats(at), pitch);
}

// `word` 1 to 3
fn nth_id(comptime word: []const u8, nth: usize, gain: usize) recipe.Id {
    return switch (nth) {
        0, 1 => arm_sound.id(set ++ word ++ "1", gain, 0),
        2 => arm_sound.id(set ++ word ++ "2", gain, 0),
        else => arm_sound.id(set ++ word ++ "3", gain, 0),
    };
}

/// his light `nth` on a foe, or on none
pub fn strikes(nth: usize, gain: usize) recipe.Id {
    return nth_id("strikes", nth + 1, gain);
}

/// the ring is at step `near`
pub fn closes(scene: Scene, near: usize) void {
    scene.put(nth_id("closes", near, gain_of(scene.player)), Mixer.full, 0, 0);
}

// one of four, a pack never says the same twice in a row
fn talk_id(comptime word: []const u8, nth: usize, gain: usize) recipe.Id {
    return switch (@as(u2, @truncate(nth))) {
        inline 0...3 => |at| arm_sound.id(set ++ word ++ [1]u8{'1' + @as(u8, at)}, gain, 0),
    };
}

/// ticks from what one says to what the next one answers, by level; far off they talk seldom
const answers_after = [3]u16{ 45, 28, 16 };
const far_off = 5;

/// the `nth` thing said, by the wolf at `at`; the ticks until the next
pub fn mutters(scene: Scene, nth: usize, at: @Vector(2, f32), circling: bool) u16 {
    const gain: usize = gain_of(scene.player);
    const from = fixed.from_floats(at);
    const away = fixed.len(from - scene.player.feet_middle());
    const heard: u16 = audio_sfx.gain_of(fixed.float_of(away));
    // now one is nearer, now another
    const near: u16 = ([4]u16{ 8, 5, 7, 4 })[nth & 3];
    const loud: u8 = @intCast(heard * near / 8);
    if (loud > 0) scene.play_pitched(talk_id("mutters", nth, gain), from[0], loud, 0);
    const wait = answers_after[gain] + 4 * @as(u16, @intCast(nth * 5 & 3));
    return if (circling) wait else wait * far_off;
}

/// he runs among them: close by, one after the other; the ticks until the next
pub fn joins(scene: Scene, nth: usize) u16 {
    scene.put(talk_id("joins", nth, gain_of(scene.player)), Mixer.full, 0, 0);
    return ([4]u16{ 29, 26, 23, 20 })[nth & 3];
}
