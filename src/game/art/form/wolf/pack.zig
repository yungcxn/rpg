//! the werewolf's sheets, his marks; how a form's bodies are kept: form_pack.zig

// assets/wolf is written by agent/workfiles/art/wolf/game.py and tight.py; his body has a level of
// its own, so most sheets are there once more on the bodies of the higher levels
const std = @import("std");
const form_pack = @import("form_pack");

pub const name = "wolf";
pub const levels = 3;

/// a weapon of his has a sheet, the ring's wolves, the grave and the standing tree one of their own
pub const Sheet = enum {
    base,
    claws,
    night,
    jaw,
    tree,
    stand,
    bone,
    grave,
    howl,
    ring,
    hound,
    swap,
    morph,
    /// what the claws leave: cuts, claws in a foe, in the air and in the turf, torn ground
    clawfx,
    /// what the night leaves: its blots by radius, claws out of their edge, slashes, flakes
    nightfx,
    /// what the iron jaw leaves: cuts on a body, dents, ripped sod
    jawfx,
    /// what the tree leaves: dents, furrows, lumps, splinters, roots, crows in the air
    treefx,
    /// what the bone and its grave leave
    bonefx,
    /// what the howl leaves: torn land, the rags of breath, frost
    howlfx,
    /// what the pack leaves: pressed grass, prints, torn off bits
    ringfx,
    /// what a change of weapon leaves: the dug hole, clods, blood, sparks
    swapfx,
    /// what his change leaves: blood, shreds, sods, steam, tufts
    morphfx,

    /// the px of a picture's cell the feet stand on
    pub fn feet(sheet: Sheet) [2]i32 {
        return switch (sheet) {
            .bone, .swap, .morph => .{ 104, 124 },
            .clawfx, .nightfx, .jawfx, .treefx, .bonefx => .{ 104, 124 },
            .howlfx, .ringfx, .swapfx, .morphfx => .{ 104, 124 },
            .base, .claws, .night, .jaw, .tree, .stand, .grave, .howl, .ring, .hound => .{
                64, 88,
            },
        };
    }

    /// drawn once more for each higher body; the rest does not show him, or is his body's alone
    /// and goes by that level
    pub fn on_bodies(sheet: Sheet) bool {
        return switch (sheet) {
            .claws, .night, .jaw, .tree, .bone, .howl, .ring, .swap, .swapfx => true,
            .base, .stand, .grave, .hound, .morph, .clawfx, .nightfx => false,
            .jawfx, .treefx, .bonefx, .howlfx, .ringfx, .morphfx => false,
        };
    }

    /// `move` is on those sheets too: what falls off him or lies there is his weapon's alone
    pub fn moves_on_bodies(sheet: Sheet, move: []const u8) bool {
        return switch (sheet) {
            .swap => !std.mem.startsWith(u8, move, "loose_") and
                !std.mem.startsWith(u8, move, "left_"),
            .swapfx => std.mem.startsWith(u8, move, "flash_"),
            .claws, .night, .jaw, .tree, .bone, .howl, .ring => true,
            .base, .stand, .grave, .hound, .morph, .clawfx, .nightfx => false,
            .jawfx, .treefx, .bonefx, .howlfx, .ringfx, .morphfx => false,
        };
    }
};
pub const sheets = std.enums.values(Sheet).len;

/// what he shows out of a move, each weapon's sheet by a name of its own
pub const Gait = enum { idle, tired, walk, run, dash, land, halt, hurt };

/// px round his feet, y down
pub const Mark = enum { right_hand, left_hand, mouth, nape, tail };
pub const marks = std.enums.values(Mark).len;

/// the words the marks files have for them
pub const mark_words = [marks][]const u8{ "rh", "lh", "mouth", "nape", "tail" };
/// what only lies about has no marks, nobody asks for them
pub const no_mark = [2]i8{ 0, 0 };

/// the layer of each sheet that is he himself, the others lie over or under him
pub const own_layer = "body";
// lazy decls: the build imports this file for the names and the layout alone
pub const clips_file = @embedFile("wolf_clips");
pub const frames_file = @embedFile("wolf_frames");

pub const Tables = form_pack.Tables(@This());
pub const Facing = form_pack.Facing;
pub const Piece = form_pack.Piece;
pub const Strip = form_pack.Strip;
pub const hole = form_pack.hole;
pub const most_layers = form_pack.most_layers;
pub const Hole = Tables.Hole;
pub const Frame = Tables.Frame;
pub const Look = Tables.Look;
pub const frames = Tables.frames;
pub const looks = Tables.looks;
pub const pieces = Tables.pieces;
pub const Of = Tables.Of;
pub const layer_named = Tables.layer_named;
pub const ticks_of = Tables.ticks_of;
pub const frame_at = Tables.frame_at;
pub const look_at = Tables.look_at;
