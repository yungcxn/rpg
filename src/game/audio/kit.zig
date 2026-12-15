//! a form's sounds as data: every event re-pitched through the form's cue

// at most one layer of the form's own per tick; `own` stands in where the human has no sound
// that fits (plans/forms.txt)
const std = @import("std");
const fight_combat = @import("../fight/combat.zig");
const recipe = @import("recipe");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");

pub const Cue = struct {
    // speed in 1/`Mixer.pitch_unit` (the layer keeps its own pitch)
    pitch: i8 = 0,
    // 0 leaves the sound out (the layer still plays)
    gain: u8 = EngineAudioMixer.full,
    // toward the body's right side; the game turns it to the screen by the facing
    pan: i8 = 0,
    own: ?recipe.Id = null,
    layer: ?recipe.Id = null,
};

// wet: ground after rain
pub const Ground = enum { grass, path, sand, wood, wet, shallow };
const StrikeTarget = enum { mob, rock, dummy, bush };

pub const Kit = struct {
    // the human's pair per ground: player/form/human.zig steps
    step: std.enums.EnumArray(Ground, Cue) = .initFill(.{}),
    // a footfall where a dash, a hop or a leap comes down
    step_on_land: bool = false,
    roll: Cue = .{},
    hop: Cue = .{},
    // the swing a move starts with (the fighter's own sound)
    strike: std.enums.EnumArray(fight_combat.Move, Cue) = .initFill(.{}),
    // a pounce: the leap as the blade comes out, the landing as it goes in
    leap: ?Cue = null,
    landing: ?Cue = null,
    // where a dash comes down (the human's has none)
    dash_land: ?Cue = null,
    hit: std.enums.EnumArray(StrikeTarget, Cue) = .initFill(.{}),
    hurt: Cue = .{},
    // the layer of a hit that leaves the last heart
    hurt_last: ?recipe.Id = null,
    tired: Cue = .{},
    // the charge held (rising each time), the idle's rare growl
    growl: ?recipe.Id = null,
    // at rest, on the idle's frame swaps: in, out
    breath: [2]?recipe.Id = .{ null, null },
    // after a long run it stands panting its tired sound
    pants_after_run: bool = false,
    // the change back when the gauge ran dry, in place of the form's change sound
    torn: ?recipe.Id = null,
    // over the turn's footfall: the claws digging in
    pivot: ?recipe.Id = null,
    // on the charged leap
    roar: ?recipe.Id = null,
};

// a sound with a layer on it plays 3 db down, so the two together stay at or under the
// human's alone (the user 2026-12-04: the foreground must not grow over the ambience)
pub const under_layer = 180;

test "semitones: an octave down halves the speed, 3 down is 0.84" {
    try std.testing.expectEqual(@as(i8, -128), EngineAudioMixer.pitch_of(-12));
    try std.testing.expectEqual(@as(i8, -41), EngineAudioMixer.pitch_of(-3));
    try std.testing.expectEqual(@as(i8, 0), EngineAudioMixer.pitch_of(0));
}
