//! reading, writing and listing the sheet's tiles and rects for px

const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const raster = @import("../raster.zig");
const Grid = @import("../Grid.zig");
const image_file = @import("../image_file.zig");
const palette_rgba = @import("../palette_rgba.zig");
const cli = @import("../cli.zig");
const Ctx = @import("Ctx.zig");
const args = @import("args.zig");
const Rect = args.Rect;
const rect_arg = args.rect;
const tile_px = args.tile_px;

const max_free_listed = 20;

pub const sheet_path = "assets/sheet.png";
pub const elevation_path = "assets/elevation.png";
pub const normals_path = "assets/normals.png";

pub fn read(gpa: std.mem.Allocator, img: png.Rgba, rect: Rect) !Grid {
    if (rect.x + rect.w > img.w or rect.y + rect.h > img.h) return error.OutsideSheet;
    const px = try gpa.alloc(u8, rect.w * rect.h);
    for (0..rect.h) |y| for (0..rect.w) |x| {
        px[y * rect.w + x] = try palette_rgba.index_of(img.at(rect.x + x, rect.y + y));
    };
    return .{ .w = rect.w, .h = rect.h, .px = px };
}

pub fn write(img: png.Rgba, x0: usize, y0: usize, grid: Grid) !void {
    if (x0 + grid.w > img.w or y0 + grid.h > img.h) return error.OutsideSheet;
    if (std.mem.indexOfScalar(u8, grid.px, Grid.hole) != null) return error.UnfilledHole;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        img.at(x0 + x, y0 + y).* = palette_rgba.rgba_of(@intCast(grid.at(x, y)));
    };
}

pub fn save(io: std.Io, gpa: std.mem.Allocator, img: png.Rgba) !void {
    try image_file.write_png(io, gpa, sheet_path, img);
}

pub fn write_relief(
    maps: [2]png.Rgba,
    x0: usize,
    y0: usize,
    w: usize,
    relief: []const raster.Relief,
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
        var rgb: [3]u8 = undefined;
        for (&rgb, cell.normal) |*channel, v| channel.* = @intFromFloat(@round((v + 1) / 2 * 255));
        const normal: [4]u8 = if (drawn) .{ rgb[0], rgb[1], rgb[2], 255 } else @splat(0);
        normal_map.at(x0 + x, y0 + y).* = normal;
    };
}

test "relief: lifts into the elevation map, normals at full height, the rest cleared" {
    var e: [3 * 4]u8 = @splat(9);
    var m: [3 * 4]u8 = @splat(9);
    const maps = [2]png.Rgba{ .{ .w = 3, .h = 1, .px = &e }, .{ .w = 3, .h = 1, .px = &m } };
    const lifts = [_]raster.Relief{ .{ .drawn = true, .lift = 7, .normal = .{ 0, 1, 0 } }, .{} };
    try write_relief(maps, 1, 0, 2, &lifts);
    try std.testing.expectEqualSlices(u8, &.{ 9, 9, 9, 9, 7, 0, 0, 255, 0, 0, 0, 0 }, &e);
    try std.testing.expectEqualSlices(u8, &.{ 9, 9, 9, 9, 128, 255, 128, 255, 0, 0, 0, 0 }, &m);
}

pub fn print_legend(out: *std.Io.Writer) !void {
    try out.writeAll("# legend");
    inline for (comptime std.enums.values(palette.Color), 0..) |color, i| {
        try out.print(" {c}={s}", .{ Grid.glyphs[i], @tagName(color) });
    }
    try out.writeAll(" ?=hole\n");
}

test "glyphs cover the palette once each, then the hole" {
    try std.testing.expectEqual(palette.rgb.len + 1, Grid.glyphs.len);
    for (Grid.glyphs, 0..) |glyph, i| {
        try std.testing.expectEqual(@as(?u8, @intCast(i)), Grid.glyph_index(glyph));
    }
    try std.testing.expectEqual(@as(?u8, Grid.hole), Grid.glyph_index('?'));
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
    const tiles_w = img.w / tile_px;
    const tiles_h = img.h / tile_px;
    const out = try gpa.alloc(bool, tiles_w * tiles_h);
    for (0..tiles_h) |ty| for (0..tiles_w) |tx| {
        var empty = true;
        for (0..tile_px) |y| for (0..tile_px) |x| {
            const p = img.at(tx * tile_px + x, ty * tile_px + y);
            if (try palette_rgba.index_of(p) != 0) empty = false;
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

fn flat_normals(sheet: png.Rgba, normals: png.Rgba, rect: Rect) usize {
    var n: usize = 0;
    for (rect.y..rect.y + rect.h) |y| for (rect.x..rect.x + rect.w) |x| {
        if (sheet.at(x, y)[3] == 0) continue;
        normals.at(x, y).* = .{ 128, 128, 255, 1 };
        n += 1;
    };
    return n;
}

test "flatnormals: only under drawn pixels" {
    var s = [_]u8{ 0, 0, 0, 0, 9, 9, 9, 255 };
    var m: [8]u8 = @splat(0);
    const sheet: png.Rgba = .{ .w = 2, .h = 1, .px = &s };
    const normals: png.Rgba = .{ .w = 2, .h = 1, .px = &m };
    const rect: Rect = .{ .x = 0, .y = 0, .w = 2, .h = 1 };
    try std.testing.expectEqual(1, flat_normals(sheet, normals, rect));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 0, 0, 128, 128, 255, 1 }, &m);
}

pub fn get_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const rect = try rect_arg(words);
    try out.print("# get {s} {s} {s} {s}\n", .{ words[0], words[1], words[2], words[3] });
    try print_legend(out);
    try Grid.print(out, try read(arena, try ctx.sheet(), rect));
}

pub fn put_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    if (words.len != 3) return error.Usage;
    const grid = try ctx.grid_file(words[2]);
    const x = try cli.number(usize, words[0]) * tile_px;
    try write(try ctx.sheet(), x, try cli.number(usize, words[1]) * tile_px, grid);
    try save(io, arena, try ctx.sheet());
    try out.print("put {d}x{d} px at tile {s},{s}\n", .{ grid.w, grid.h, words[0], words[1] });
}

pub fn free_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    if (words.len != 2) return error.Usage;
    const sheet = try ctx.sheet();
    const tiles_w = sheet.w / tile_px;
    const tiles_h = sheet.h / tile_px;
    const clear = try tile_clear(arena, sheet);
    var found: usize = 0;
    for (0..tiles_h) |ty| for (0..tiles_w) |tx| {
        if (found == max_free_listed) break;
        const need_w = try cli.number(usize, words[0]);
        const need_h = try cli.number(usize, words[1]);
        if (!rect_clear(clear, tiles_w, tiles_h, .{ tx, ty, need_w, need_h })) continue;
        try out.print("{d} {d}\n", .{ tx, ty });
        found += 1;
    };
}

pub fn grow_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    if (words.len != 1) return error.Usage;
    const h = try cli.number(usize, words[0]) * tile_px;
    for ([_][]const u8{ sheet_path, normals_path, elevation_path }) |path| {
        const img = try image_file.read_png(io, arena, path);
        const grown = try pad_rows(arena, img, h);
        try image_file.write_png(io, arena, path, grown);
    }
    try out.print("grew the sheet, normals and elevation to {d} px high\n", .{h});
}

pub fn flatnormals_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const rect = try rect_arg(words);
    const normals = try image_file.read_png(io, arena, normals_path);
    const n = flat_normals(try ctx.sheet(), normals, rect);
    try image_file.write_png(io, arena, normals_path, normals);
    try out.print("flat normals on {d} px\n", .{n});
}
