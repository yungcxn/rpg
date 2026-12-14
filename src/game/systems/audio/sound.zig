//! the tick's sound out: a sound placed where it happens, a form's cue with its pan and pitch
// Game's methods sound_kit, play_at, play_pitched, put, cue and hit_cue

const std = @import("std");
const Game = @import("../../Game.zig");
const sfx = @import("../../audio/sfx.zig");
const player_sounds = @import("player_sounds.zig");
const kit = @import("../../audio/kit.zig");
const recipes = @import("recipes");
const engine = @import("engine");

pub fn sound_kit(self: *const Game) *const kit.Kit {
    return self.player.shape().kit;
}

pub fn play_at(self: *Game, s: recipes.Id, x: f32) void {
    play_pitched(self, s, x, engine.Mixer.full, 0);
}

/// `s` where it happens at `gain` and `pitch` (a moving thing's speed)
pub fn play_pitched(self: *Game, s: recipes.Id, x: f32, gain: u8, pitch: i8) void {
    self.sounds.put(s, gain, sfx.pan_of(x - self.player.feet_middle()[0]), pitch);
}

pub fn put(self: *Game, s: recipes.Id, gain: u8, pan: i8, pitch: i8) void {
    self.sounds.put(s, gain, pan, pitch);
}

pub fn cue(self: *Game, base: recipes.Id, c: kit.Cue, pan: i8) void {
    cue_off(self, base, c, pan, 0);
}

pub fn hit_cue(self: *Game, base: recipes.Id, c: kit.Cue, pan: i8) void {
    cue_off(self, base, c, pan, player_sounds.wander(self, Game.hit_wander));
}

fn cue_off(self: *Game, base: recipes.Id, c: kit.Cue, pan: i8, off: i8) void {
    const side = @as(i16, pan) + player_sounds.body_pan(self, c.pan);
    const p: i8 = @intCast(std.math.clamp(side, -engine.pan.side, engine.pan.side));
    const pitch: i8 = @intCast(std.math.clamp(@as(i16, c.pitch) + off, -127, 127));
    if (c.gain > 0) put(self, c.own orelse base, c.gain, p, pitch);
    if (c.layer) |l| put(self, l, engine.Mixer.full, p, off);
}
