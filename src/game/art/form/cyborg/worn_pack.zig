//! the cyborg's bodies of levels 2 and 3: which body stands for a frame of the sheet

// assets/cyborg/worn is the source, written by agent/workfiles/art/cyborg/levels.py: base_<n>.png
// the drawn band, <arm>_<n>.png an arm's or the change's (arm_band.zig), the same cells as at
// level 1. the rules, the hands and the beats go by the sheet's frame, only its picture is
// another; tool/derive/cyborg_pack.zig puts the bodies into the store and writes the table
//
// <name>_<n>_burning.png beside each: only the px of it that shine by themselves (px bodies), the
// fire of his chest in peach, drawn over him by view/form/cyborg/furnace.zig
const std = @import("std");
const blob = @import("blob");
pub const arm_band = @import("arm_band.zig");

/// level 1 is the sheet's own
pub const first = 2;
pub const levels = 3;
pub const drawn = levels - first + 1;

/// the tiles a frame's cell starts at, as one number: the table is sorted by it
pub fn key(tile: [2]u8) u16 {
    return @as(u16, tile[1]) << 8 | tile[0];
}

pub const Shown = struct { body: u32, foot: [2]i8 };

/// one at level 2, two at level 3
pub const pipes_most = levels - 1;
/// where his exhausts open, the upper first: px from the point he stands on, x ahead in a cell as
/// the sheet has it
pub const Mouths = [pipes_most][2]i8;
/// a mouth the pose hides, or the level has not
pub const shut = [2]i8{ 0, 0 };

/// plain ints: a list of those is one copy at comptime (tool/blob.zig)
pub const Table = struct {
    tile: []const u16,
    /// level 2's in the order of `tile`, then level 3's
    body: []const u32,
    foot: []const [2]i8,
    /// what shines of each, in the same order; `cold`: nothing does
    burning: []const u32,
    burning_foot: []const [2]i8,
    /// in the same order
    mouths: []const Mouths,

    pub const cold = std.math.maxInt(u32);

    /// null: the tile starts none of his frames
    pub fn shown(t: *const Table, level: u8, tile: [2]u8) ?Shown {
        const frame = t.frame_of(level, tile) orelse return null;
        return .{ .body = t.body[frame], .foot = t.foot[frame] };
    }

    /// what shines of that body; null: nothing, or the tile starts none of his frames
    pub fn shining(t: *const Table, level: u8, tile: [2]u8) ?Shown {
        const frame = t.frame_of(level, tile) orelse return null;
        if (t.burning[frame] == cold) return null;
        return .{ .body = t.burning[frame], .foot = t.burning_foot[frame] };
    }

    /// null: the tile starts none of his frames
    pub fn mouths_of(t: *const Table, level: u8, tile: [2]u8) ?Mouths {
        return t.mouths[t.frame_of(level, tile) orelse return null];
    }

    fn frame_of(t: *const Table, level: u8, tile: [2]u8) ?usize {
        const at = std.sort.binarySearch(u16, t.tile, key(tile), order) orelse return null;
        return t.tile.len * (level - first) + at;
    }

    fn order(wanted: u16, tile: u16) std.math.Order {
        return std.math.order(wanted, tile);
    }
};

// a lazy decl: the build imports this file for the names and the layout alone
pub const table: Table = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Table, @embedFile("cyborg_pack"), null) catch |err|
        @compileError("cyborg_pack.bin: " ++ @errorName(err) ++ " (written for another layout?)");
};
