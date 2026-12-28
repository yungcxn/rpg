//! the flag's crew and its flying skull: their moves, which body and marks each frame has

// assets/pirate/crew/crew_<level>.png is the source, written by agent/workfiles/art/pirate/game's
// crew.py: a row of cells a move and facing, a cell a frame; crew_<level>.txt a line a frame;
// tool/derive/crew_pack.zig puts the bodies into the store and writes the table
const std = @import("std");
const blob = @import("blob");

/// a cell of the png in px, and the px of it their feet stand on
pub const cell_px = 64;
pub const feet = [2]u8{ 32, 56 };
pub const levels = 3;

/// a man is there from level 1, 2 and 3 on
pub const Man = enum {
    sabre,
    pike,
    axe,

    pub fn from_level(man: Man) usize {
        return @as(usize, @backingInt(man)) + 1;
    }
};
pub const men = std.enums.values(Man).len;

/// they look right, left is mirrored
pub const Move = enum {
    stand,
    walk,
    rise,
    aside,
    look,
    hands,
    upright,
    back,
    cut,
    low,
    guardwalk,
    guard,
    thrust,
    chop,
    /// up out of the turf, his hand at his brow, down again: at the hedge of dead arms
    hail,

    /// the frames each man has of it
    pub fn frames(move: Move, man: Man) u8 {
        return switch (move) {
            .stand, .rise => 2,
            .walk => 6,
            .aside, .look, .hands, .upright => 1,
            .back => if (man == .sabre) 1 else 0,
            .cut => if (man == .sabre) 5 else 0,
            .low => if (man == .sabre) 4 else 0,
            .guardwalk => if (man == .pike) 6 else 0,
            .guard => if (man == .pike) 1 else 0,
            .thrust => if (man == .pike) 4 else 0,
            .chop => if (man == .axe) 5 else 0,
            .hail => if (man == .pike) 14 else 0,
        };
    }
};
pub const moves = std.enums.values(Move).len;

pub const Flight = enum {
    out,
    fly,
    bite,
    /// unlit: one set for all levels
    dark,
    /// the bone alone with no ink round it, what falls to ash: a frame a `Bare`
    bare,

    pub fn frames(flight: Flight, level: usize) u8 {
        return switch (flight) {
            .out, .fly, .bite => 8,
            .dark => if (level == 1) 7 else 0,
            .bare => if (level == 1) 4 else 3,
        };
    }
};
pub const flights = std.enums.values(Flight).len;

pub const Bare = enum { shut, open, flown, dark };

pub const Facing = enum { down, up, right };
pub const facings = std.enums.values(Facing).len;

/// px round his feet of a hand that is not seen
pub const gone: [2]i8 = @splat(std.math.minInt(i8));

/// frames `first .. first + count` of the lists; count 0: there is no such move
pub const Strip = struct { first: u16, count: u8 };

/// plain ints: a list of those is one copy at comptime (tool/blob.zig)
pub const Table = struct {
    first: [men][levels][moves]u16,
    count: [men][levels][moves]u8,
    skull_first: [levels][flights][facings]u16,
    skull_count: [levels][flights][facings]u8,
    /// the frames, every list as long: the body in the store, how its feet stand in its box
    /// (Size.feet_x, feet_up), how long it shows
    body: []const u16,
    foot: []const [2]i8,
    ticks: []const u8,
    /// a man's weapon fist and the other px round his feet, the weapon's angle in degrees on the
    /// screen (0 right, 90 down), the left and top of his 7 x 7 face
    hand: []const [2]i8,
    off: []const [2]i8,
    angle: []const i16,
    head: []const [2]i8,

    pub fn strip(t: *const Table, man: Man, level: u2, move: Move) Strip {
        const row = level - 1;
        return .{
            .first = t.first[@backingInt(man)][row][@backingInt(move)],
            .count = t.count[@backingInt(man)][row][@backingInt(move)],
        };
    }

    pub fn skull(t: *const Table, level: u2, flight: Flight, facing: Facing) Strip {
        const row = if (flight == .dark) 0 else level - 1;
        return .{
            .first = t.skull_first[row][@backingInt(flight)][@backingInt(facing)],
            .count = t.skull_count[row][@backingInt(flight)][@backingInt(facing)],
        };
    }
};

// a lazy decl: the build imports this file for the names and the layout alone
pub const table: Table = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Table, @embedFile("crew_pack"), null) catch |err|
        @compileError("crew_pack.bin: " ++ @errorName(err) ++ " (written for another layout?)");
};
