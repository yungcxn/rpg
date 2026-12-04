const std = @import("std");
const Grid = @import("../Grid.zig");
const cli = @import("../cli.zig");

pub const tile_px = Grid.tile_px;

pub const Rect = struct { x: usize, y: usize, w: usize, h: usize };

pub fn tiles(tx: usize, ty: usize, w: usize, h: usize) Rect {
    return .{ .x = tx * tile_px, .y = ty * tile_px, .w = w * tile_px, .h = h * tile_px };
}

pub fn rect(words: []const []const u8) !Rect {
    if (words.len < 4) return error.Usage;
    const x = try cli.number(usize, words[0]);
    const y = try cli.number(usize, words[1]);
    return tiles(x, y, try cli.number(usize, words[2]), try cli.number(usize, words[3]));
}

pub fn usage(out: *std.Io.Writer) !void {
    return cli.usage(out, "usage: zig build px -- get|put|view|lint|turn|shape|synth\n");
}
