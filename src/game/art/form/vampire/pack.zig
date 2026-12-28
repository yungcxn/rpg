//! the vampire's bodies: each level's png, its moves and marks, and where the build put every frame

// assets/vampire/<level>.png is the source, drawn as he looks at night: a row of cells a move and
// facing (left mirrors right), a cell a frame; marks.txt a line a frame, the same at every level;
// tool/derive/vampire_pack.zig cuts each frame to a box round its cell's middle, adds the white
// flashes and lays equal ones once
const std = @import("std");
const blob = @import("blob");

pub const levels = 3;
/// a cell of the png in tiles, and the rows at its bottom that hold the ink
pub const cell = 3;
pub const box_h = 2;

pub const Facing = enum { down, up, right };
pub const facings = std.enums.values(Facing).len;

pub const Move = enum {
    idle,
    walk,
    hurt,
    change,
    rake1,
    rake2,
    rake3,
    bite,
    drain,
    drain2,
    grip,
    flick,
    cloud,
    ward,
    lash,
    haul,
    tear,
    reel,
    jaws,
    jaws_hold,
    wings,
    sword,
    whirl,
};
pub const moves = std.enums.values(Move).len;
pub const rows = moves * facings;

/// the frames a move has, drawn ones first, then the white flashes the build makes
pub fn frames(move: Move) u8 {
    return drawn(move) + @as(u8, @intCast(flashes(move).len));
}

pub fn drawn(move: Move) u8 {
    return switch (move) {
        .hurt => 1,
        .idle => 2,
        .jaws, .jaws_hold => 3,
        .rake1, .rake2, .rake3, .drain, .drain2, .grip, .flick, .lash => 4,
        .reel, .sword, .whirl => 5,
        .walk, .bite, .cloud, .haul => 6,
        .change, .ward => 7,
        .tear => 8,
        .wings => 19,
    };
}

/// the drawn frames a move also shows in white
pub fn flashes(move: Move) []const u8 {
    if (move == .hurt) return &.{0};
    // the deep curl, the rise, the flare
    return if (move == .change) &.{ 1, 2, 3 } else &.{};
}

/// the change is only seen from the front
pub fn faces(move: Move, facing: Facing) bool {
    return move != .change or facing == .down;
}

pub const max_frames = blk: {
    var most: u8 = 0;
    for (std.enums.values(Move)) |move| most = @max(most, frames(move));
    break :blk most;
};

pub fn row(move: Move, facing: Facing) usize {
    return @as(usize, @backingInt(move)) * facings + @backingInt(facing);
}

/// where a frame lies on the sheet, `box_h` tiles high round the middle of its cell; w 0: none
pub const Spot = extern struct { tx: u8, ty: u8, w: u8 };
/// px in the cell: the right hand, the left, under the head, between the eyes, the lips
pub const Marks = struct {
    hand: [2]u8,
    hand_l: [2]u8,
    neck: [2]u8,
    eyes: [2]u8,
    mouth: [2]u8,
};
pub const Table = struct {
    spots: [levels][rows][max_frames]Spot,
    marks: [rows][max_frames]Marks,
};

// a lazy decl: the build imports this file for the cells and the layout alone
pub const table: Table = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Table, @embedFile("vampire_pack"), null) catch |err|
        @compileError("vampire_pack.bin: " ++ @errorName(err) ++ " (written for another layout?)");
};
