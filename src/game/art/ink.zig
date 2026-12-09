//! where the sheet has ink, per tile and per pixel column: written by tools/ink.zig, read here

// the robot tops, the glyph boxes and widths were pixel scans at comptime (12 s of every
// compile, kb/perf.txt 2026-12-06); the tool scans once per sheet change
const std = @import("std");
const blob = @import("blob");

pub const tile_px = 16;

/// ink box of the nonzero pixels (empty: x0 = y0 = tile_px, x1 = y1 = 0) and the width of
/// the pixels brighter than the outline (the font's advance)
pub const Tile = struct { x0: u8, x1: u8, y0: u8, y1: u8, bright_w: u8 };
pub const Header = struct { stamp: u64, tiles_w: u32, tiles_h: u32 };
/// the blob in order: the header, a Tile per tile row by row, then per tile row a byte per
/// pixel column: its first inked row in that tile, tile_px when none
pub const Layout = struct { header: Header, tile: Tile, column_top: u8 };
pub const header_bytes = 16;
pub const tile_bytes = 5;
pub const none = tile_px;

// a lazy decl, not a comptime block: the tool imports this file for the layout alone
const bytes = blk: {
    const b = @embedFile("ink");
    if (std.mem.readInt(u64, b[0..8], .little) != blob.stamp(Layout))
        @compileError("ink.bin was written for another layout: rebuild tools/ink.zig");
    break :blk b;
};
const tiles_w = std.mem.readInt(u32, bytes[8..12], .little);
const tiles_h = std.mem.readInt(u32, bytes[12..16], .little);
const columns_at = header_bytes + tiles_w * tiles_h * tile_bytes;

pub fn tile(tx: usize, ty: usize) Tile {
    const at = header_bytes + (ty * tiles_w + tx) * tile_bytes;
    return .{
        .x0 = bytes[at],
        .x1 = bytes[at + 1],
        .y0 = bytes[at + 2],
        .y1 = bytes[at + 3],
        .bright_w = bytes[at + 4],
    };
}

pub fn column_top(x: usize, ty: usize) u8 {
    return bytes[columns_at + ty * tiles_w * tile_px + x];
}

/// the first inked row under the top of tile row ty over the columns x0..x1, rows tile rows
/// deep; rows * tile_px when there is no ink
pub fn top_of(x0: usize, x1: usize, ty: usize, rows: usize) usize {
    for (0..rows) |r| {
        const at = columns_at + (ty + r) * tiles_w * tile_px;
        const t = std.mem.min(u8, bytes[at + x0 .. at + x1]);
        if (t != none) return r * tile_px + t;
    }
    return rows * tile_px;
}
