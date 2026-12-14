//! the tick's sound out: a sound placed where it happens, a form's cue with its pan and pitch
// Game's methods sound_kit, play_at, play_pitched, put, cue and hit_cue

const std = @import("std");
const Game = @import("../../Game.zig");
const sfx = @import("../../audio/sfx.zig");
const player_sounds = @import("player_sounds.zig");
const kit = @import("../../audio/kit.zig");
const recipes = @import("recipes");
const engine = @import("engine");

pub fn sound_kit(game: *const Game) *const kit.Kit {
    return game.player.shape().kit;
}

pub fn play_at(game: *Game, sound: recipes.Id, x: f32) void {
    play_pitched(game, sound, x, engine.Mixer.full, 0);
}

/// `s` where it happens at `gain` and `pitch` (a moving thing's speed)
pub fn play_pitched(game: *Game, sound: recipes.Id, x: f32, gain: u8, pitch: i8) void {
    game.sounds.put(sound, gain, sfx.pan_of(x - game.player.feet_middle()[0]), pitch);
}

pub fn put(game: *Game, sound: recipes.Id, gain: u8, pan: i8, pitch: i8) void {
    game.sounds.put(sound, gain, pan, pitch);
}

pub fn cue(game: *Game, base: recipes.Id, kit_cue: kit.Cue, pan: i8) void {
    cue_off(game, base, kit_cue, pan, 0);
}

pub fn hit_cue(game: *Game, base: recipes.Id, kit_cue: kit.Cue, pan: i8) void {
    cue_off(game, base, kit_cue, pan, player_sounds.wander(game, player_sounds.hit_wander));
}

fn cue_off(game: *Game, base: recipes.Id, kit_cue: kit.Cue, pan: i8, off: i8) void {
    const summed = @as(i16, pan) + player_sounds.body_pan(game, kit_cue.pan);
    const panned: i8 = @intCast(std.math.clamp(summed, -engine.pan.side, engine.pan.side));
    const pitch: i8 = @intCast(std.math.clamp(@as(i16, kit_cue.pitch) + off, -127, 127));
    if (kit_cue.gain > 0) put(game, kit_cue.own orelse base, kit_cue.gain, panned, pitch);
    if (kit_cue.layer) |layer| put(game, layer, engine.Mixer.full, panned, off);
}
