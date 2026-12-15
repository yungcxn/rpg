//! px smear: a slash smear crescent along the blade tip's path (the bake's claw rake sweep)

const std = @import("std");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const art = @import("art");
const palette = @import("palette");

const default_peak = 0.7;
const default_lead = 0.6;
const default_bands = "Wyb";
const number_args = 10;

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 8) return error.Usage;
    var f: [number_args]f64 = undefined;
    for (words[0..@min(words.len, number_args)], 0..) |s, i| f[i] = try art.cli.float(f64, s);
    const names = if (words.len > number_args) words[number_args] else default_bands;
    const bands = try ctx.arena.alloc(palette.Color, names.len);
    for (names, bands) |glyph, *color| {
        const index = art.Grid.glyph_index(glyph) orelse return error.Usage;
        if (index == art.Grid.hole) return error.Usage;
        color.* = @fromBackingInt(@intCast(index));
    }
    const grid = try art.Grid.init(ctx.arena, @intFromFloat(f[0]), @intFromFloat(f[1]));
    art.blade_paint.crescent(grid, .{
        .cx = f[2],
        .cy = f[3],
        .radius = f[4],
        .from = f[5],
        .span = f[6] - f[5],
        .thick = f[7],
        .peak = if (words.len > 8) f[8] else default_peak,
        .head = if (words.len > 9) f[9] else default_lead,
        .bands = bands,
    });
    try art.Grid.print(out, grid);
}

test "smear: thick in the middle, thin at the trailing end, rim bright" {
    const gpa = std.testing.allocator;
    const grid = try art.Grid.init(gpa, 32, 32);
    defer gpa.free(grid.px);
    art.blade_paint.crescent(grid, .{
        .cx = 16,
        .cy = 16,
        .radius = 15,
        .from = -90,
        .span = 180,
        .thick = 5,
        .peak = default_peak,
        .head = default_lead,
        .bands = &.{ .snow, .sky, .blue },
    });
    var middle: usize = 0;
    var tail: usize = 0;
    for (16..32) |x| middle += @intFromBool(grid.px[16 * 32 + x] != 0);
    for (0..32) |y| tail += @intFromBool(grid.px[y * 32 + 17] != 0 and y < 8);
    try std.testing.expect(middle >= 4);
    try std.testing.expect(tail <= 2);
    try std.testing.expectEqual(@backingInt(palette.Color.snow), grid.px[16 * 32 + 30]);
}

pub const commands = [_]Command{
    .{
        .name = "smear",
        .args = "<w> <h> <cx> <cy> <radius> <from> <to> <thick> [peak] [lead] [bands]",
        .help =
        \\print a slash smear: a crescent on the blade tip's path from `from` to `to` degrees
        \\(clockwise from the right), widest at `peak` (0..1, 0.7), `lead` of it left at the
        \\blade (0.6), bands of glyphs from the rim inward (`Wyb`)
        ,
        .run = command,
    },
};
