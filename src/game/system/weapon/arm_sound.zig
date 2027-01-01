//! an arm's sounds by label, level and how often: repeats take turns, a little apart in pitch

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const Scene = @import("../Scene.zig");
const Sounds = @import("engine:audio/sounds.zig").Of(recipe.Id);

const levels = 3;

// as in the fights the sounds were picked from (the user 2026-12-24)
const apart = [_]i8{ 0, Mixer.pitch_of(0.4), Mixer.pitch_of(-0.35) };

/// a whole set stands under its page: a stab's blow by the clank it replaced, a slam by the
/// human's (kb/sound.txt the mix); the shares in a set are the user's pick
pub const set_gain = Mixer.gain_of(0.65);

/// `name`: "<weapon>_<label>"; `level` from 0; `nth`: how many of it came before in this move
pub fn play(sounds: *Sounds, comptime name: []const u8, level: usize, nth: usize) void {
    sounds.put(id(name, level, nth), set_gain, 0, pitch(nth));
}

/// how far repeat `nth` is off in pitch
pub fn pitch(nth: usize) i8 {
    return apart[nth % apart.len];
}

/// a sound with a note: always the same
pub fn play_tuned(sounds: *Sounds, comptime name: []const u8, level: usize) void {
    sounds.put(id(name, level, 0), set_gain, 0, 0);
}

/// a sound from where it is, px: fainter the farther off, to its side
pub fn heard(scene: Scene, sound: recipe.Id, at: [2]f32, off: i8) void {
    heard_at(scene, sound, at, off, set_gain);
}

/// the same for a set that stands at a gain of its own
pub fn heard_at(scene: Scene, sound: recipe.Id, at: [2]f32, off: i8, own: u8) void {
    const from = fixed.from_floats(at);
    const away = vecmath.len(fixed.to_float(from - scene.player.feet_middle()));
    const near = @as(u16, audio_sfx.gain_of(away));
    const gain: u8 = @intCast(near * own / Mixer.full);
    if (gain > 0) scene.play_pitched(sound, from[0], gain, off);
}

pub fn id(comptime name: []const u8, level: usize, nth: usize) recipe.Id {
    const takes = comptime takes_of(name);
    return takes[nth % takes.len][level];
}

fn takes_of(comptime name: []const u8) []const [levels]recipe.Id {
    if (@hasField(recipe.Id, name)) {
        const same: [levels]recipe.Id = @splat(@field(recipe.Id, name));
        if (!@hasField(recipe.Id, name ++ "_b")) return &.{same};
        return &.{ same, @splat(@field(recipe.Id, name ++ "_b")) };
    }
    const first = by_level(name, "");
    if (!@hasField(recipe.Id, name ++ "_3_b")) return &.{first};
    return &.{ first, by_level(name, "_b") };
}

fn by_level(comptime name: []const u8, comptime take: []const u8) [levels]recipe.Id {
    var out: [levels]recipe.Id = @splat(@field(recipe.Id, name ++ "_3" ++ take));
    // what comes in at a later level has no sound before it: there stands the next one's
    for ([_][]const u8{ "_2", "_1" }, [_]usize{ 1, 0 }) |digit, level| {
        const own = name ++ digit ++ take;
        out[level] = if (@hasField(recipe.Id, own)) @field(recipe.Id, own) else out[level + 1];
    }
    return out;
}

test "a blow has two takes in turn, a hold one sound at every level, repeats differ in pitch" {
    const t = std.testing;
    try t.expectEqual(recipe.Id.cyborg_staff_hit1_2, id("cyborg_staff_hit1", 1, 0));
    try t.expectEqual(recipe.Id.cyborg_staff_plant5_3, id("cyborg_staff_plant5", 2, 7));
    try t.expectEqual(recipe.Id.cyborg_punch_load5_hold, id("cyborg_punch_load5_hold", 1, 0));
    try t.expectEqual(recipe.Id.flag_light_over_hit_2_b, id("flag_light_over_hit", 1, 1));
    try t.expectEqual(recipe.Id.flag_axe_big_3, id("flag_axe_big", 0, 0));
    try t.expectEqual(recipe.Id.root_plough_heel_b, id("root_plough_heel", 2, 1));
    var sounds: Sounds = .empty;
    play(&sounds, "cyborg_staff_swing", 0, 0);
    play(&sounds, "cyborg_staff_jump", 0, 1);
    try t.expectEqual(0, sounds.slice()[0].pitch);
    try t.expectEqual(set_gain, sounds.slice()[0].gain);
    try t.expect(sounds.slice()[1].pitch > 0);
}
