//! the zombie's sheets, his marks; how a form's bodies are kept: form_pack.zig

// assets/zombie is written by agent/workfiles/art/zombie/game.py and tight.py; a weapon's level is
// not his body's, so no weapon px lies in his sheets: what he holds is a sheet of its own, looked
// up by tick (equal frames are merged in each sheet by itself)
const std = @import("std");
const form_pack = @import("form_pack");

pub const name = "zombie";
pub const levels = 3;

pub const Sheet = enum {
    /// his body and the blackthorn in it, by his body's level
    him,
    /// the sword in his back at rest, a frame for every one of his, by the sword's level
    himsteel,
    /// what the lurch leaves: the furrow, a longer one behind a big foe, the blot of the blow
    himfx,
    /// him with the sword that is his weapon, by his body's level, no px of it: sunk_sword.zig
    sword,
    /// what it leaves: the cuts in the turf, where it meets a foe, a barb broken off its point
    swordfx,
    /// him with the door, by his body's level, no px of it
    door,
    /// the door itself by its own level, on the same ticks
    doorslab,
    /// what it leaves: the fist out of the gap, crumbs, the ground it lay on
    doorfx,
    /// him with the shovel, by his body's level, no px of it but his hands on it
    shovel,
    /// the shovel itself by its own level, on the same ticks
    spade,
    /// what lies on it, flies off it and comes out of the ground: the load, the hill
    spadefx,
    /// him with the old screen, by his body's level, no px of it but his hands on its cable
    telly,
    /// the screen itself by its own level, on the same ticks; its glass is a hole
    tube,
    /// what it throws out and leaves: the face that jumps out, crater, scrapes, prints
    tellyfx,
    /// who comes out of its glass, a file for each: the pale one, her with the hair, the black one
    runner,
    /// a tongue of fire by its height, for all of his that burns
    fire,
    /// the crows from three sides, the one that leads, what they tear off
    crows,

    /// the px of a picture's cell the feet stand on
    pub fn feet(_: Sheet) [2]i32 {
        return .{ 104, 124 };
    }

    /// it has one file: it looks alike at every level
    pub fn at_one_level(sheet: Sheet) bool {
        return sheet == .fire;
    }

    /// drawn on the lawn, whose green shows in it
    pub fn on_ground(sheet: Sheet) bool {
        return switch (sheet) {
            .himfx, .swordfx, .doorfx, .spadefx, .tellyfx => true,
            .him, .himsteel, .sword, .door, .doorslab, .shovel, .spade, .fire, .crows => false,
            .telly, .tube, .runner => false,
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

/// px round his feet, y down; the beak is a crow's: where what it carries hangs
pub const Mark = enum { wrist, ankle, hand, beak };
pub const marks = std.enums.values(Mark).len;
pub const mark_words = [marks][]const u8{ "wrist", "ankle", "hand", "beak" };
/// only a flying crow's beak is asked for, and every frame of those has one
pub const no_mark = [2]i8{ 0, 0 };

// lazy decls: the build imports this file for the names and the layout alone
pub const clips_file = @embedFile("zombie_clips");
pub const frames_file = @embedFile("zombie_frames");

pub const Tables = form_pack.Tables(@This());

test "body and sword run by one clock, and every lurch lands its blow on its last frame" {
    const t = std.testing;
    const Him = Tables.Of(.him);
    const Steel = Tables.Of(.himsteel);
    for (std.enums.values(Him.Move)) |move| for (1..levels + 1) |level| {
        for (std.enums.values(form_pack.Facing)) |facing| {
            const ticks = Him.ticks(move, @intCast(level), facing);
            const same = std.meta.stringToEnum(Steel.Move, @tagName(move)).?;
            for (1..levels + 1) |sword| {
                try t.expectEqual(ticks, Steel.ticks(same, @intCast(sword), facing));
            }
            const lands = Him.lands(move, @intCast(level), facing);
            try t.expectEqual(if (move == .dash) ticks - 2 else null, lands);
        }
    };
}
