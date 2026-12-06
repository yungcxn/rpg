//! px film: the film strips command

const std = @import("std");
const cli = @import("../cli.zig");
const film_lib = @import("../film.zig");
const image_file = @import("../image_file.zig");
const Ctx = @import("Ctx.zig");
const Sheet = @import("Sheet.zig");
const args = @import("args.zig");

const default_scale = 6;

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    if (rest.len < 3) return error.Usage;
    const ground = try Sheet.read(ctx.arena, try ctx.sheet(), args.tiles(1, 0, 1, 1));
    const scale = if (rest.len > 3) try cli.number(usize, rest[3]) else default_scale;
    const cell_w = try cli.number(usize, rest[0]);
    const cell_h = try cli.number(usize, rest[1]);
    const p = try film_lib.film(ctx.arena, grid, cell_w, cell_h, ground.px, scale);
    try image_file.write_png(ctx.io, ctx.arena, rest[2], p);
    try out.print("wrote {s} {d}x{d}\n", .{ rest[2], p.w, p.h });
}
