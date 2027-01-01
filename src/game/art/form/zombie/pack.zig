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
    /// him with his own far arm in the other hand, or both hands empty, by his body's level
    arm,
    /// the streaks its fingers leave by its own level, on the same ticks; the arm: loose_arm_px.zig
    limb,
    /// what it leaves: five fingers thrown open, its palm in the turf, a crater, what it drags
    armfx,
    /// him with the irons in his hand, by his body's level, no px of them
    irons,
    /// the irons by their own level: padlock, ball or wall, turned and hot, and the links
    iron,
    /// what they leave: the star where they meet somebody, the hole a heavy one tears
    ironfx,
    /// him with the gallows, by his body's level, no px of it but his fists on the post
    gallows,
    /// the post by its own level: a move a way its arm points, a frame a step of its lean; what
    /// hangs on it is the pen's
    post,
    /// what it leaves: where a thrown one comes down, the nails of the one that crawls
    gallowsfx,
    /// him with the standing candelabra, by his body's level, no px of it but his fists on it
    candle,
    /// what it leaves: lumps of wax, a fire that goes up, the heavy's burst, burnt grass
    candlefx,
    /// him before the plough, by his body's level, no px of it but his fists on its rope
    plough,
    /// what it leaves, by the plough's level: a furrow in pieces, its clods, the wheat in it
    furrow,
    /// him pulling the chain of his box, by his body's level: all else he does with it is `him`
    box,
    /// the box by its own level: itself and its lid by how they lean, what a hand of nails leaves
    case,
    /// a tongue of fire by its height, for all of his that burns
    fire,
    /// his own chains in pieces: a link lying flat, one on its edge, the iron at the end of each;
    /// r1 to r5 the same as they rust away
    chain,
    /// his change in and back, by his body's level: him, his thorn, the man in each of his coats
    change,
    /// the sword in it by its own level, on the same ticks
    changesteel,
    /// what flies off and stays there, by the sword's level: it runs on past the change
    changefx,
    /// the field of crows: the wall on both sides, two dead trees, a bird in all its poses
    gate,
    /// the crows from three sides, the one that leads, what they tear off
    crows,

    /// the px of a picture's cell the feet stand on
    pub fn feet(_: Sheet) [2]i32 {
        return .{ 104, 124 };
    }

    /// it has one file: it looks alike at every level
    pub fn at_one_level(sheet: Sheet) bool {
        return sheet == .fire or sheet == .chain or sheet == .gate;
    }

    /// drawn on the lawn, whose green shows in it
    pub fn on_ground(sheet: Sheet) bool {
        return switch (sheet) {
            .himfx, .swordfx, .doorfx, .spadefx, .tellyfx, .armfx, .ironfx, .gallowsfx => true,
            .candlefx, .furrow => true,
            .him, .himsteel, .sword, .door, .doorslab, .shovel, .spade, .fire, .crows => false,
            .telly, .tube, .runner, .arm, .limb, .irons, .iron, .gallows, .post => false,
            .candle, .plough, .box, .case, .chain, .gate => false,
            .change, .changesteel, .changefx => false,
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
