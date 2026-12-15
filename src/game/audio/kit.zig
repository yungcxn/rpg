//! a form's sounds as data: every event re-pitched through the form's cue

// every event plays the human's sound through the form's cue, with at most one layer of the
// form's own on the same tick; `own` stands in where the human has no sound that fits
// (plans/forms.txt)
const std = @import("std");
const fight_combat = @import("../fight/combat.zig");
const recipes = @import("recipes");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");

pub const Cue = struct {
    // speed in 1/`sfx.pitch_unit` (the layer keeps its own pitch)
    pitch: i8 = 0,
    // 0 leaves the sound out (the layer still plays)
    gain: u8 = EngineAudioMixer.full,
    // toward the body's right side; the game turns it to the screen by the facing
    pan: i8 = 0,
    own: ?recipes.Id = null,
    layer: ?recipes.Id = null,
};

// what is under the feet: the surface, or wet ground after rain, or shallow water
pub const Ground = enum { grass, path, sand, wood, wet, shallow };
// what a strike meets
pub const Target = enum { mob, rock, dummy, bush };

pub const Kit = struct {
    // a footfall on each ground (the human's pair below)
    step: std.enums.EnumArray(Ground, Cue) = .initFill(.{}),
    // a footfall where a dash, a hop or a leap comes down
    lands: bool = false,
    roll: Cue = .{},
    hop: Cue = .{},
    // the swing a move starts with (the fighter's own sound)
    strike: std.enums.EnumArray(fight_combat.Move, Cue) = .initFill(.{}),
    // a pounce: the leap as the blade comes out, the landing as it goes in
    leap: ?Cue = null,
    landing: ?Cue = null,
    // where a dash comes down (the human's has none)
    dash_land: ?Cue = null,
    hit: std.enums.EnumArray(Target, Cue) = .initFill(.{}),
    hurt: Cue = .{},
    // the layer of a hit that leaves the last heart
    hurt_last: ?recipes.Id = null,
    tired: Cue = .{},
    // the charge held (rising each time), the idle's rare growl
    growl: ?recipes.Id = null,
    // at rest, on the idle's frame swaps: in, out
    breath: [2]?recipes.Id = .{ null, null },
    // after a long run it stands panting its tired sound
    pants: bool = false,
    // the change back when the gauge ran dry, in place of the form's change sound
    torn: ?recipes.Id = null,
    // over the turn's footfall: the claws digging in
    pivot: ?recipes.Id = null,
    // on the charged leap
    roar: ?recipes.Id = null,
};

// a sound with a layer on it plays 3 db down, so the two together stay at or under the
// human's alone (the user 2026-12-04: the foreground must not grow over the ambience)
pub const under_layer = 180;

test "semitones: an octave down halves the speed, 3 down is 0.84" {
    try std.testing.expectEqual(@as(i8, -128), EngineAudioMixer.pitch_of(-12));
    try std.testing.expectEqual(@as(i8, -41), EngineAudioMixer.pitch_of(-3));
    try std.testing.expectEqual(@as(i8, 0), EngineAudioMixer.pitch_of(0));
}
