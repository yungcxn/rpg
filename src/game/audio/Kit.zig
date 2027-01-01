//! a form's sounds as data: every event re-pitched through the form's cue

// at most one layer of the form's own per tick; `own` stands in where the human has no sound
// that fits (plans/forms.txt)
const std = @import("std");
const combat = @import("../fight/combat.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");

// the human's pair per ground: player/form/human.zig steps
step: std.enums.EnumArray(Ground, Cue) = .initFill(.{}),
// a footfall where a dash, a hop or a leap comes down
step_on_land: bool = false,
roll: Cue = .{},
hop: Cue = .{},
// the swing a move starts with (the fighter's own sound)
strike: std.enums.EnumArray(combat.Move, Cue) = .initFill(.{}),
// where a dash comes down (the human's has none)
dash_land: ?Cue = null,
hit: std.enums.EnumArray(StrikeTarget, Cue) = .initFill(.{}),
hurt: Cue = .{},
// the layer of a hit that leaves the last heart
hurt_last: ?recipe.Id = null,
// in place of both, by his body's level (the zombie)
cries: ?*const Cries = null,
tired: Cue = .{},
// in place of it, by his body's level (the zombie)
gasps: ?*const Gasps = null,
// at rest, on the idle's frame swaps: in, out
breath: [2]?recipe.Id = .{ null, null },
// after a long run it stands panting its tired sound
pants_after_run: bool = false,
// the change back when the gauge ran dry, in place of the form's change sound
torn: ?recipe.Id = null,
// over the turn's footfall: the claws digging in
pivot: ?recipe.Id = null,

pub const Cue = struct {
    // speed in 1/`Mixer.pitch_unit` (the layer keeps its own pitch)
    pitch: i8 = 0,
    // 0 leaves the sound out (the layer still plays)
    gain: u8 = Mixer.full,
    // toward the body's right side; the game turns it to the screen by the facing
    pan: i8 = 0,
    own: ?recipe.Id = null,
    // a step's: in place of `own`, as he walks and as he runs, a foot each
    feet: ?*const [2][2]recipe.Id = null,
    layer: ?recipe.Id = null,
    // in place of `layer` where his body's level makes another (Player.zig chassis)
    layers: ?*const [body_levels]recipe.Id = null,

    /// `body`: from 1; one with no level of its own is the first
    pub fn layer_at(cue: Cue, body: u8) ?recipe.Id {
        const layers = cue.layers orelse return cue.layer;
        return layers[std.math.clamp(body, 1, body_levels) - 1];
    }
};

const body_levels = 3;

/// `blow`: two takes by turns; `last`: the blow that leaves the last heart
pub const Cries = struct {
    blow: [2][body_levels]recipe.Id,
    last: [body_levels]recipe.Id,
    gain: u8,
};

/// two takes by turns, silent for `every` ticks after each
pub const Gasps = struct {
    sounds: [2][body_levels]recipe.Id,
    every: u16,
    gain: u8,
};

// wet: ground after rain
pub const Ground = enum { grass, path, sand, wood, wet, shallow };
const StrikeTarget = enum { mob, rock, dummy, bush };

// a sound with a layer on it plays 3 db down, so the two together stay at or under the
// human's alone (the user 2026-12-04: the foreground must not grow over the ambience)
pub const under_layer = 180;

test "semitones: an octave down halves the speed, 3 down is 0.84" {
    try std.testing.expectEqual(@as(i8, -128), Mixer.pitch_of(-12));
    try std.testing.expectEqual(@as(i8, -41), Mixer.pitch_of(-3));
    try std.testing.expectEqual(@as(i8, 0), Mixer.pitch_of(0));
}
