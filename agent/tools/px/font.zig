//! px font: the letter grid font as cells command

const std = @import("std");
const cli = @import("../cli.zig");
const font_lib = @import("../font.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");
const Sheet = @import("Sheet.zig");
const tile_px = @import("args.zig").tile_px;

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 2) return error.Usage;
    const font = try ctx.font_file(words[0]);
    const style = try cli.choice(font_lib.Style, words[1]);
    const redrawn: ?font_lib.Font = if (words.len > 2) try ctx.font_file(words[2]) else null;
    const grid: Grid = .{
        .w = font.glyphs.len * tile_px,
        .h = tile_px,
        .px = try ctx.arena.alloc(u8, font.glyphs.len * tile_px * tile_px),
    };
    for (font.glyphs, 0..) |glyph, i| {
        const own = if (redrawn) |r| r.find(glyph.ch) else null;
        const shape = if (own) |o| o.* else font_lib.shape(glyph, style, font.shear);
        const baked = font_lib.bake(shape, style);
        for (0..tile_px) |y| {
            const dest = grid.px[y * grid.w + i * tile_px ..][0..tile_px];
            @memcpy(dest, baked[y * tile_px ..][0..tile_px]);
        }
    }
    try Sheet.print_legend(out);
    try Grid.print(out, grid);
}
