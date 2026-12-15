//! reading, writing and listing the sheet's tiles and rects for px

const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const args = @import("args.zig");
const art = @import("art");
const image = @import("image");
const raster_render = @import("raster/render.zig");

const max_free_listed = 20;

pub const sheet_path = "assets/sheet.png";
pub const elevation_path = "assets/elevation.png";
pub const normals_path = "assets/normals.png";

pub fn read(gpa: std.mem.Allocator, img: png.Rgba, rect: art.Rect) !art.Grid {
    return art.Grid.of_image(gpa, img, .{ rect.x, rect.y, rect.w, rect.h });
}

pub fn write(img: png.Rgba, x0: usize, y0: usize, grid: art.Grid) !void {
    if (x0 + grid.w > img.w or y0 + grid.h > img.h) return error.OutsideSheet;
    if (std.mem.indexOfScalar(u8, grid.px, art.Grid.hole) != null) return error.UnfilledHole;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        img.at(x0 + x, y0 + y).* = image.palette.rgba_of(@intCast(grid.at(x, y)));
    };
}

pub fn write_relief(
    maps: [2]png.Rgba,
    x0: usize,
    y0: usize,
    w: usize,
    relief: []const raster_render.Relief,
) !void {
    const elevation, const normal_map = maps;
    const h = relief.len / w;
    const same_size = elevation.w == normal_map.w and elevation.h == normal_map.h;
    if (x0 + w > elevation.w or y0 + h > elevation.h or !same_size) return error.OutsideSheet;
    for (0..h) |y| for (0..w) |x| {
        const cell = relief[y * w + x];
        const drawn = cell.drawn;
        const lift: [4]u8 = if (cell.lift == 0) @splat(0) else .{ cell.lift, 0, 0, 255 };
        elevation.at(x0 + x, y0 + y).* = lift;
        const rgb = art.normal_rgb.encode(cell.normal);
        const normal: [4]u8 = if (drawn) .{ rgb[0], rgb[1], rgb[2], 255 } else @splat(0);
        normal_map.at(x0 + x, y0 + y).* = normal;
    };
}

test "relief: lifts into the elevation map, normals at full height, the rest cleared" {
    var e: [3 * 4]u8 = @splat(9);
    var m: [3 * 4]u8 = @splat(9);
    const maps = [2]png.Rgba{ .{ .w = 3, .h = 1, .px = &e }, .{ .w = 3, .h = 1, .px = &m } };
    const lifts = [_]raster_render.Relief{
        .{ .drawn = true, .lift = 7, .normal = .{ 0, 1, 0 } },
        .{},
    };
    try write_relief(maps, 1, 0, 2, &lifts);
    try std.testing.expectEqualSlices(u8, &.{ 9, 9, 9, 9, 7, 0, 0, 255, 0, 0, 0, 0 }, &e);
    try std.testing.expectEqualSlices(u8, &.{ 9, 9, 9, 9, 128, 255, 128, 255, 0, 0, 0, 0 }, &m);
}

pub fn print_legend(out: *std.Io.Writer) !void {
    try out.writeAll("# legend");
    inline for (comptime std.enums.values(palette.Color), 0..) |color, i| {
        try out.print(" {c}={s}", .{ art.Grid.glyphs[i], @tagName(color) });
    }
    try out.writeAll(" ?=hole\n");
}

fn pad_rows(gpa: std.mem.Allocator, img: png.Rgba, h: usize) !png.Rgba {
    if (h <= img.h) return img;
    const px = try gpa.alloc(u8, img.w * h * 4);
    @memset(px, 0);
    @memcpy(px[0 .. img.w * img.h * 4], img.px[0 .. img.w * img.h * 4]);
    return .{ .w = img.w, .h = @intCast(h), .px = px };
}

test "pad_rows keeps the image and clears the new rows" {
    var px = [_]u8{ 1, 2, 3, 4 };
    const grid = try pad_rows(std.testing.allocator, .{ .w = 1, .h = 1, .px = &px }, 3);
    defer std.testing.allocator.free(grid.px);
    try std.testing.expectEqualSlices(u8, &.{ 1, 2, 3, 4, 0, 0, 0, 0, 0, 0, 0, 0 }, grid.px);
}

fn tile_clear(gpa: std.mem.Allocator, img: png.Rgba) ![]bool {
    const tiles_w = img.w / art.Grid.tile_px;
    const tiles_h = img.h / art.Grid.tile_px;
    const out = try gpa.alloc(bool, tiles_w * tiles_h);
    for (0..tiles_h) |ty| for (0..tiles_w) |tx| {
        var empty = true;
        for (0..art.Grid.tile_px) |y| for (0..art.Grid.tile_px) |x| {
            const p = img.at(tx * art.Grid.tile_px + x, ty * art.Grid.tile_px + y);
            if (try image.palette.index_of(p) != 0) empty = false;
        };
        out[ty * tiles_w + tx] = empty;
    };
    return out;
}

fn rect_clear(clear: []const bool, tiles_w: usize, tiles_h: usize, box: [4]usize) bool {
    if (box[0] + box[2] > tiles_w or box[1] + box[3] > tiles_h) return false;
    for (box[1]..box[1] + box[3]) |j| for (box[0]..box[0] + box[2]) |i| {
        if (!clear[j * tiles_w + i]) return false;
    };
    return true;
}

test "free: a rect is clear only when every tile in it is" {
    const clear = [_]bool{ true, true, false, true, true, true };
    try std.testing.expect(rect_clear(&clear, 3, 2, .{ 0, 0, 2, 2 }));
    try std.testing.expect(!rect_clear(&clear, 3, 2, .{ 1, 0, 2, 2 }));
    try std.testing.expect(!rect_clear(&clear, 3, 2, .{ 2, 1, 2, 1 }));
}

pub fn get_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const rect = try args.rect(words);
    try out.print("# get {s} {s} {s} {s}\n", .{ words[0], words[1], words[2], words[3] });
    try print_legend(out);
    try art.Grid.print(out, try read(arena, try ctx.read_sheet(), rect));
}

pub fn put_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 3) return error.Usage;
    const grid = try ctx.grid_file(words[2]);
    const x = try art.cli.number(usize, words[0]) * art.Grid.tile_px;
    try write(
        try ctx.read_sheet(),
        x,
        try art.cli.number(usize, words[1]) * art.Grid.tile_px,
        grid,
    );
    try ctx.save_sheet();
    try out.print("put {d}x{d} px at tile {s},{s}\n", .{ grid.w, grid.h, words[0], words[1] });
}

pub fn free_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    if (words.len != 2) return error.Usage;
    const sheet = try ctx.read_sheet();
    const tiles_w = sheet.w / art.Grid.tile_px;
    const tiles_h = sheet.h / art.Grid.tile_px;
    const clear = try tile_clear(arena, sheet);
    const need_w = try art.cli.number(usize, words[0]);
    const need_h = try art.cli.number(usize, words[1]);
    var found: usize = 0;
    for (0..tiles_h) |ty| for (0..tiles_w) |tx| {
        if (found == max_free_listed) break;
        if (!rect_clear(clear, tiles_w, tiles_h, .{ tx, ty, need_w, need_h })) continue;
        try out.print("{d} {d}\n", .{ tx, ty });
        found += 1;
    };
}

pub fn grow_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    if (words.len != 1) return error.Usage;
    if (!std.mem.eql(u8, ctx.sheet_path, sheet_path)) return error.NeedsRealSheet;
    const h = try art.cli.number(usize, words[0]) * art.Grid.tile_px;
    for ([_][]const u8{ sheet_path, normals_path, elevation_path }) |path| {
        const img = try image.file.read_png(io, arena, path);
        const grown = try pad_rows(arena, img, h);
        try image.file.write_png(io, arena, path, grown);
    }
    try out.print("grew the sheet, normals and elevation to {d} px high\n", .{h});
}

pub const commands = [_]Command{
    .{
        .name = "get",
        .args = "<tx> <ty> <w> <h>",
        .help = "print tiles as a glyph grid (legend in the header)",
        .run = get_command,
    },
    .{
        .name = "put",
        .args = "<tx> <ty> <grid>",
        .help = "write a grid into the sheet at a tile corner",
        .run = put_command,
    },
    .{
        .name = "grow",
        .args = "<tiles high>",
        .help =
        \\pad the sheet, its normals and elevation with clear rows to that height (they must
        \\stay one size)
        ,
        .run = grow_command,
    },
    .{
        .name = "free",
        .args = "<w> <h>",
        .help = "tile corners where a w x h tile rect is all clear (row by row, the first 20)",
        .run = free_command,
    },
};
