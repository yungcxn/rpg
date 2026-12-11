//! px argument types shared by the commands: tile size and rects

const std = @import("std");
const Grid = @import("art").Grid;
const cli = @import("art").cli;

pub const tile_px = Grid.tile_px;

// FIXME: Rect and tiles() are tools/derive.zig's Rect and tiles again (and churn, pair have
// theirs): one rect the art tools share
pub const Rect = struct { x: usize, y: usize, w: usize, h: usize };

pub fn tiles(tx: usize, ty: usize, w: usize, h: usize) Rect {
    return .{ .x = tx * tile_px, .y = ty * tile_px, .w = w * tile_px, .h = h * tile_px };
}

/// A px rect written x,y,w,h.
pub fn comma_rect(comptime T: type, text: []const u8) ![4]T {
    var it = std.mem.tokenizeScalar(u8, text, ',');
    var v: [4]T = undefined;
    for (&v) |*n| n.* = try cli.number(T, it.next() orelse return error.Usage);
    return v;
}

pub fn rect(words: []const []const u8) !Rect {
    if (words.len < 4) return error.Usage;
    const x = try cli.number(usize, words[0]);
    const y = try cli.number(usize, words[1]);
    return tiles(x, y, try cli.number(usize, words[2]), try cli.number(usize, words[3]));
}
