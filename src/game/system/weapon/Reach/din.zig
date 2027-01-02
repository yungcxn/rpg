//! the flock heard: it answers behind him, the earth tears, it comes, butts, falls; the dry bell

const std = @import("std");
const recipe = @import("recipe");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "reach_";
// a head that only shoves is heard under the one that hurts
const shoved_gain = arm_sound.set_gain / 5 * 3;

fn say(scene: Scene, comptime word: []const u8, level: usize, at: ?[2]f32) void {
    const id = arm_sound.id(set ++ word, level, 0);
    if (at) |from| return arm_sound.heard(scene, id, from, 0);
    scene.put(id, arm_sound.set_gain, 0, 0);
}

/// those who wait behind him answer his bell, `second` more of them
pub fn answers(scene: Scene, level: usize, second: bool, at: [2]f32) void {
    if (second) say(scene, "answers2", level, at) else say(scene, "answers1", level, at);
}

/// the light flock is under way
pub fn comes(scene: Scene, level: usize) void {
    say(scene, "comes", level, null);
}

/// the heavy's: the ground gives behind him and they come out of it
pub fn flock(scene: Scene, level: usize, at: [2]f32) void {
    say(scene, "tears1", level, at);
    say(scene, "flock", level, null);
}

/// the tone of the last blow runs off behind him, nothing else is heard
pub fn sinks(scene: Scene, level: usize, at: [2]f32) void {
    say(scene, "sinks", level, at);
}

/// then the edge breaks
pub fn thunder(scene: Scene, level: usize, at: [2]f32) void {
    say(scene, "tears2", level, at);
    say(scene, "thunder", level, null);
}

/// horn on a body
pub fn butt_id(scene: Scene, level: usize) recipe.Id {
    return arm_sound.id(set ++ "butt", level, scene.tick / 8 % 2);
}

pub fn shoves(scene: Scene, level: usize, x: i32) void {
    scene.play_pitched(butt_id(scene, level), x, shoved_gain, arm_sound.pitch(scene.tick / 4));
}

/// a ram goes down on a wall or a heavy body
pub fn falls(scene: Scene, level: usize, at: [2]f32) void {
    say(scene, "falls", level, at);
}

/// a blow that would have called them met nobody
pub fn rattle(scene: Scene, level: usize) void {
    say(scene, "rattle", level, null);
}

test "reach: the flock is heard as long as it runs, the ground before it by level" {
    const t = std.testing;
    const audio_sfx = @import("../../../audio/sfx.zig");
    for (0..3) |level| {
        const long = struct {
            fn of(comptime word: []const u8, at: usize) usize {
                return audio_sfx.bank.decoded(arm_sound.id(set ++ word, at, 0)).len;
            }
        }.of;
        try t.expect(long("comes", level) < long("flock", level));
        try t.expect(long("tears1", level) < long("tears2", level));
        try t.expect(long("tears2", level) < long("thunder", level));
        if (level > 0) try t.expect(long("thunder", level) > long("thunder", level - 1));
    }
}
