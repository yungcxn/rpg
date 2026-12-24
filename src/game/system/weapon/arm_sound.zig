//! an arm's sounds by label, level and how often: repeats take turns, a little apart in pitch

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const Sounds = @import("engine:audio/sounds.zig").Of(recipe.Id);

const levels = 3;

// as in the fights the sounds were picked from (the user 2026-12-24)
const apart = [_]i8{ 0, Mixer.pitch_of(0.4), Mixer.pitch_of(-0.35) };

/// a whole set stands under its page: a stab's blow by the clank it replaced, a slam by the
/// human's (kb/sound.txt the mix); the shares in a set are the user's pick
pub const set_gain = Mixer.gain_of(0.65);

/// `name`: "<weapon>_<label>"; `level` from 0; `nth`: how many of it came before in this move
pub fn play(sounds: *Sounds, comptime name: []const u8, level: usize, nth: usize) void {
    sounds.put(id(name, level, nth), set_gain, 0, apart[nth % apart.len]);
}

/// a sound with a note: always the same
pub fn play_tuned(sounds: *Sounds, comptime name: []const u8, level: usize) void {
    sounds.put(id(name, level, 0), set_gain, 0, 0);
}

pub fn id(comptime name: []const u8, level: usize, nth: usize) recipe.Id {
    const takes = comptime takes_of(name);
    return takes[nth % takes.len][level];
}

fn takes_of(comptime name: []const u8) []const [levels]recipe.Id {
    if (@hasField(recipe.Id, name)) return &.{@splat(@field(recipe.Id, name))};
    const first = by_level(name, "");
    if (!@hasField(recipe.Id, name ++ "_1_b")) return &.{first};
    return &.{ first, by_level(name, "_b") };
}

fn by_level(comptime name: []const u8, comptime take: []const u8) [levels]recipe.Id {
    return .{
        @field(recipe.Id, name ++ "_1" ++ take),
        @field(recipe.Id, name ++ "_2" ++ take),
        @field(recipe.Id, name ++ "_3" ++ take),
    };
}

test "a blow has two takes in turn, a hold one sound at every level, repeats differ in pitch" {
    const t = std.testing;
    try t.expectEqual(recipe.Id.cyborg_staff_hit1_2, id("cyborg_staff_hit1", 1, 0));
    try t.expectEqual(recipe.Id.cyborg_staff_plant5_3, id("cyborg_staff_plant5", 2, 7));
    try t.expectEqual(recipe.Id.cyborg_punch_load5_hold, id("cyborg_punch_load5_hold", 1, 0));
    var sounds: Sounds = .empty;
    play(&sounds, "cyborg_staff_swing", 0, 0);
    play(&sounds, "cyborg_staff_jump", 0, 1);
    try t.expectEqual(0, sounds.slice()[0].pitch);
    try t.expectEqual(set_gain, sounds.slice()[0].gain);
    try t.expect(sounds.slice()[1].pitch > 0);
}
