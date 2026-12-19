//! where the sheet has ink, per tile and per pixel column: written by tool/ink.zig, read here

// the mob tops, the glyph boxes and widths were pixel scans at comptime (12 s of every
// compile, kb/perf.txt 2026-12-06); the tool scans once per sheet change
const std = @import("std");
const blob = @import("blob");

pub const tile_px = 16;
pub const none = tile_px;

/// ink box of the nonzero pixels (empty: x0 = y0 = tile_px, x1 = y1 = 0) and the width of
/// the pixels brighter than the outline (the font's advance)
pub const Tile = struct { x0: u8, x1: u8, y0: u8, y1: u8, bright_w: u8 };

/// the blob: each Tile field a byte per tile, row by row; per tile row a byte per pixel
/// column, its first inked row in that tile (none when none is)
pub const Blob = struct {
    tiles_w: u32,
    x0: []const u8,
    x1: []const u8,
    y0: []const u8,
    y1: []const u8,
    bright_w: []const u8,
    column_top: []const u8,
};

// a lazy decl, not a comptime block: the tool imports this file for the layout alone
const ink: Blob = blk: {
    @setEvalBranchQuota(100_000);
    break :blk blob.read(Blob, @embedFile("ink"), null) catch |e|
        @compileError("ink.bin: " ++ @errorName(e) ++ ", rebuild tool/ink.zig");
};

pub fn tile(tx: usize, ty: usize) Tile {
    const at = ty * ink.tiles_w + tx;
    return .{
        .x0 = ink.x0[at],
        .x1 = ink.x1[at],
        .y0 = ink.y0[at],
        .y1 = ink.y1[at],
        .bright_w = ink.bright_w[at],
    };
}

pub fn column_top(x: usize, ty: usize) u8 {
    return ink.column_top[ty * ink.tiles_w * tile_px + x];
}

/// the first inked row under the top of tile row ty over the columns x0..x1, rows tile rows
/// deep; rows * tile_px when there is no ink
pub fn top_of(x0: usize, x1: usize, ty: usize, rows: usize) usize {
    for (0..rows) |r| {
        const at = (ty + r) * ink.tiles_w * tile_px;
        const top = std.mem.min(u8, ink.column_top[at + x0 .. at + x1]);
        if (top != none) return r * tile_px + top;
    }
    return rows * tile_px;
}
