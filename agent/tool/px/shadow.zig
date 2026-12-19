//! px audit: orphan pixels, colour use and baked ground shadows of a sheet area

const std = @import("std");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const px_sheet = @import("sheet.zig");
const px_args = @import("args.zig");
const art = @import("art");

const max_orphans_listed = 24;

fn audit(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    grid: art.Grid,
    cell_w: usize,
    cell_h: usize,
) !void {
    var listed: [max_orphans_listed]usize = undefined;
    const n = art.Grid.orphans(grid, &listed);
    try out.print("orphans {d}", .{n});
    for (listed[0..@min(n, listed.len)]) |i| try out.print(" {d},{d}", .{ i % grid.w, i / grid.w });
    try out.writeAll("\ncolors");
    var count: [art.Grid.glyphs.len]usize = @splat(0);
    for (grid.px) |p| count[p] += 1;
    for (count, 0..) |used, i| if (used > 0) try out.print(
        " {c}={d}",
        .{ art.Grid.glyphs[i], used },
    );
    const mask = try gpa.alloc(bool, grid.px.len);
    defer gpa.free(mask);
    const fits = grid.w % cell_w == 0 and grid.h % cell_h == 0;
    const shadows = if (fits) try art.shadow.ground(gpa, grid, cell_w, cell_h, mask) else 0;
    try out.print("\nground shadow px {d}\n", .{shadows});
}

pub fn audit_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    const cell_w = if (rest.len > 0) try art.cli.number(
        usize,
        rest[0],
    ) * art.Grid.tile_px else art.Grid.tile_px;
    const cell_h = if (rest.len > 1) try art.cli.number(
        usize,
        rest[1],
    ) * art.Grid.tile_px else 2 * art.Grid.tile_px;
    try audit(arena, out, grid, cell_w, cell_h);
}

pub fn unshadow_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    if (words.len != 6) return error.Usage;
    const rect = try px_args.rect(words);
    const grid = try px_sheet.read(arena, try ctx.read_sheet(), rect);
    const mask = try arena.alloc(bool, grid.px.len);
    const cell_w = try art.cli.number(usize, words[4]) * art.Grid.tile_px;
    const cell_h = try art.cli.number(usize, words[5]) * art.Grid.tile_px;
    const n = try art.shadow.ground(arena, grid, cell_w, cell_h, mask);
    for (grid.px, mask) |*pixel, masked| if (masked) {
        pixel.* = 0;
    };
    try px_sheet.write(try ctx.read_sheet(), rect.x, rect.y, grid);
    try ctx.save_sheet();
    try out.print("cleared {d} ground shadow px\n", .{n});
}

pub const commands = [_]PxCommand{
    .{
        .name = "audit",
        .args = "<area> [cell_w cell_h]",
        .help =
        \\orphan pixels, color use, baked ground shadows (in sprites of cell_w x cell_h tiles,
        \\default 1x2)
        ,
        .run = audit_command,
    },
    .{
        .name = "unshadow",
        .args = "<tx> <ty> <w> <h> <cell_w> <cell_h>",
        .help = "clear the baked ground shadows of those sprites",
        .run = unshadow_command,
    },
};
