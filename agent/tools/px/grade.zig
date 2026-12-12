//! px grade: the strip grades command

const std = @import("std");
const film = @import("film.zig");
const Ctx = @import("Ctx.zig");
const art = @import("art");

// FIXME: grass is palette index 6 by hand (palette.Color.green), and px film takes its ground
// from sheet tile 1,0 instead: one ground the critic tools share
const grass = 6;

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    if (rest.len < 2) return error.Usage;
    const ground: u8 = if (rest.len > 2) try art.cli.number(u8, rest[2]) else grass;
    const min: u8 = if (rest.len > 3) try art.cli.number(u8, rest[3]) else 0;
    const cell_w = try art.cli.number(usize, rest[0]);
    const cell_h = try art.cli.number(usize, rest[1]);
    const mode = if (rest.len > 4) try art.cli.choice(film.Mode, rest[4]) else .anim;
    const lowest = try film.report(ctx.arena, out, grid, cell_w, cell_h, ground, mode);
    if (lowest < min) {
        out.flush() catch {};
        std.process.exit(1);
    }
}
