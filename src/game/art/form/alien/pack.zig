//! the alien's sheets; how a form's bodies are kept: form_pack.zig

// assets/alien is written by agent/workfiles/art/alien/game.py and tight.py; his body goes with the
// weapon in his hand, so no sheet is there on another level's body
const std = @import("std");
const form_pack = @import("form_pack");

pub const name = "alien";
pub const levels = 3;

/// a weapon has a sheet, what it leaves in the world one of its own
pub const Sheet = enum {
    /// Red Arms: him without his limbs, those are drawn px by px
    arms,
    /// fires by size, comets by where they fly, blasts, splashes, burnt grass, the thing he turns
    armsfx,
    /// Mantis: him with his blades
    mantis,
    /// the holes his blows leave, what his leap leaves, the cut out of hiding, chips and turf
    mantisfx,
    /// the Lure: him with the sockets of his lamps, those hang at marks
    lure,
    /// his lamps, the eyes they are in flight, their bursts, the one great lamp, fires
    lurefx,
    /// what comes up under the light, whom it has by marks, the torn ground it leaves
    lurebeast,
    /// the Colony: him without his line
    colony,
    /// its beads: each trade round the bead's middle, what of it goes with the start and the foe
    colonybead,
    /// what they leave: blows, shorn and burnt grass, wind, fire, smoke, the oldest as it falls
    colonyfx,

    /// the px of a picture's cell the feet stand on
    pub fn feet(_: Sheet) [2]i32 {
        return .{ 104, 124 };
    }

    /// drawn on the lawn, whose green shows in it
    pub fn on_ground(sheet: Sheet) bool {
        return switch (sheet) {
            .armsfx, .mantisfx, .lurefx, .lurebeast, .colonyfx => true,
            .arms, .mantis, .lure, .colony, .colonybead => false,
        };
    }

    pub fn on_bodies(_: Sheet) bool {
        return false;
    }

    pub fn moves_on_bodies(_: Sheet, _: []const u8) bool {
        return false;
    }
};
pub const sheets = std.enums.values(Sheet).len;

/// each sheet names its own, so many at most (Red Arms: two hands before and behind him, the thing,
/// six legs of the ring)
pub const marks = 12;
pub const mark_words = [0][]const u8{};
pub const no_mark: [2]i8 = @splat(std.math.minInt(i8));

// lazy decls: the build imports this file for the names and the layout alone
pub const clips_file = @embedFile("alien_clips");
pub const frames_file = @embedFile("alien_frames");

pub const Tables = form_pack.Tables(@This());
