//! px smear: a slash smear crescent along the blade tip's path

const std = @import("std");
const cli = @import("../cli.zig");
const draw = @import("../draw.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");

const default_peak = 0.7;
const default_lead = 0.6;
const default_bands = "Wyb";
const number_args = 10;

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 8) return error.Usage;
    var f: [number_args]f32 = undefined;
    for (words[0..@min(words.len, number_args)], 0..) |s, i| f[i] = try cli.float(f32, s);
    var bands: std.ArrayList(u8) = .empty;
    for (if (words.len > number_args) words[number_args] else default_bands) |ch| {
        try bands.append(ctx.arena, Grid.glyph_index(ch) orelse return error.Usage);
    }
    const grid = try draw.smear(ctx.arena, .{
        .w = @intFromFloat(f[0]),
        .h = @intFromFloat(f[1]),
        .cx = f[2],
        .cy = f[3],
        .radius = f[4],
        .from = f[5],
        .to = f[6],
        .thick = f[7],
        .peak = if (words.len > 8) f[8] else default_peak,
        .lead = if (words.len > 9) f[9] else default_lead,
        .bands = bands.items,
    });
    try Grid.print(out, grid);
}
