//! a new level comes: a wind he faces takes the old coat off in scraps, the new one stands in it

// the level last seen; 0: none yet, a run starts dressed
seen: u3 = 0,
from: u3 = 1,
tick: u32 = 0,
blows: bool = false,

const Rise = @This();

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const Scene = @import("../Scene.zig");
const player_pack = @import("../../art/player/pack.zig");

pub const frame_ticks = 2;
/// frames the wind takes over him, from the right to the left, then it runs out
pub const wipe_frames = 30;
pub const wind_frames = 38;
/// the frame the first scrap tears off, one every other frame till the wipe is over
pub const first_scrap = 6;
/// the frames a man who stands turns into the wind and leans on it
pub const braced = [2]u32{ 5, 32 };
const snap_ticks = wipe_frames * frame_ticks;

/// frames since the wind came up; null: none blows
pub fn frame(self: *const Rise, tick: u32) ?u32 {
    const now = (tick -| self.tick) / frame_ticks;
    return if (self.blows and now < wind_frames) now else null;
}

/// px right of his middle the new coat has come to; left of it he stands in the old one
pub fn edge(now: u32) f64 {
    const share = @as(f64, @floatFromInt(now -| braced[0])) / (wipe_frames - braced[0]);
    return 14 - share * 30;
}

pub fn step(self: *Rise, scene: Scene) void {
    const level = scene.player.level;
    const rises = level > self.seen and self.seen > 0 and scene.player.form == .human;
    if (rises) {
        const from = self.seen;
        self.* = .{ .seen = level, .from = from, .tick = scene.tick, .blows = true };
        const sound: recipe.Id = switch (level) {
            1, 2 => .level_up_2,
            3 => .level_up_3,
            4 => .level_up_4,
            5...7 => .level_up_5,
            0 => unreachable,
        };
        scene.put(sound, Mixer.full, 0, 0);
    }
    self.seen = level;
    if (!self.blows) return;
    const age = scene.tick -| self.tick;
    if (age >= wind_frames * frame_ticks) {
        self.blows = false;
        return;
    }
    if (age == snap_ticks) scene.parts.burst(.dust, scene.player.feet_middle(), 0, 6, 0.8, 0.3);
}

comptime {
    std.debug.assert(player_pack.levels == 5);
}
