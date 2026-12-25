//! the player's bodies in the open coat, a level each: which body stands for a frame of the sheet

// assets/player/level_<n>.png is the source, written by agent/workfiles/art/player/levels/game.py:
// a cell a frame of every strip art/player.zig names; bodies.txt a line a cell, the same for every
// level. tool/derive/player_pack.zig puts the bodies into the store and writes the table
const std = @import("std");
const blob = @import("blob");

/// a cell of the png in px, and the px of it his feet stand on
pub const cell_px = [2]usize{ 48, 32 };
pub const feet = [2]u8{ 24, 32 };
pub const levels = 5;
/// the tile rows of the sheet his strips lie in, and the tiles of one
pub const sheet_rows = 128;
const sheet_columns = std.math.maxInt(u8) + 1;
/// a tile of the sheet no frame of his starts at
pub const none = std.math.maxInt(u16);

/// px round where his hands are at level 1: how far each hand and its blade move out
pub const Reach = struct { hand: [2]i8 = .{ 0, 0 }, off: [2]i8 = .{ 0, 0 } };

/// a frame at one level: the body in the store, how its feet stand in its box (Size.feet_x,
/// feet_up), how far his hands reach out
pub const Shown = struct { body: u16, foot: [2]i8, reach: Reach };

/// plain ints: a list of those is one copy at comptime (tool/blob.zig)
pub const Table = struct {
    /// the frame whose cell starts at a tile of the sheet's first page
    frame_at: [sheet_rows][sheet_columns]u16,
    /// every level's frames, one level after the other
    body: []const u16,
    foot: []const [2]i8,
    hand: []const [2]i8,
    off: []const [2]i8,

    /// null: the tile is none of his
    pub fn shown(t: *const Table, level: u3, tile: [2]u8) ?Shown {
        if (tile[1] >= sheet_rows) return null;
        const frame = t.frame_at[tile[1]][tile[0]];
        if (frame == none) return null;
        const at = t.body.len / levels * (level - 1) + frame;
        return .{
            .body = t.body[at],
            .foot = t.foot[at],
            .reach = .{ .hand = t.hand[at], .off = t.off[at] },
        };
    }
};

// a lazy decl: the build imports this file for the names and the layout alone
pub const table: Table = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Table, @embedFile("player_pack"), null) catch |err|
        @compileError("player_pack.bin: " ++ @errorName(err) ++ " (written for another layout?)");
};
