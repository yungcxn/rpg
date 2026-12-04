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

pub const sheet_path = "assets/sheet.png";
pub const elevation_path = "assets/elevation.png";
pub const normals_path = "assets/normals.png";

pub fn read(gpa: std.mem.Allocator, img: png.Rgba, r: Rect) !Grid {
    if (r.x + r.w > img.w or r.y + r.h > img.h) return error.OutsideSheet;
    const px = try gpa.alloc(u8, r.w * r.h);
    for (0..r.h) |y| for (0..r.w) |x| {
        px[y * r.w + x] = try palette_rgba.index_of(img.at(r.x + x, r.y + y));
    };
    return .{ .w = r.w, .h = r.h, .px = px };
}

pub fn write(img: png.Rgba, x0: usize, y0: usize, g: Grid) !void {
    if (x0 + g.w > img.w or y0 + g.h > img.h) return error.OutsideSheet;
    if (std.mem.indexOfScalar(u8, g.px, Grid.hole) != null) return error.UnfilledHole;
    for (0..g.h) |y| for (0..g.w) |x| {
        img.at(x0 + x, y0 + y).* = palette_rgba.rgba_of(@intCast(g.at(x, y)));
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
    rel: []const raster.Relief,
) !void {
    const elev, const norm = maps;
    const h = rel.len / w;
    if (x0 + w > elev.w or y0 + h > elev.h or elev.w != norm.w or elev.h != norm.h)
        return error.OutsideSheet;
    for (0..h) |y| for (0..w) |x| {
        const r = rel[y * w + x];
        const drawn = r.drawn;
        elev.at(x0 + x, y0 + y).* = if (r.lift == 0) @splat(0) else .{ r.lift, 0, 0, 255 };
        var rgb: [3]u8 = undefined;
        for (&rgb, r.normal) |*c, v| c.* = @intFromFloat(@round((v + 1) / 2 * 255));
        norm.at(x0 + x, y0 + y).* = if (drawn) .{ rgb[0], rgb[1], rgb[2], 255 } else @splat(0);
    };
}

test "relief: lifts into the elevation map, normals at full height, the rest cleared" {
    var e: [3 * 4]u8 = @splat(9);
    var m: [3 * 4]u8 = @splat(9);
    const maps = [2]png.Rgba{ .{ .w = 3, .h = 1, .px = &e }, .{ .w = 3, .h = 1, .px = &m } };
    const rel = [_]raster.Relief{ .{ .drawn = true, .lift = 7, .normal = .{ 0, 1, 0 } }, .{} };
    try write_relief(maps, 1, 0, 2, &rel);
    try std.testing.expectEqualSlices(u8, &.{ 9, 9, 9, 9, 7, 0, 0, 255, 0, 0, 0, 0 }, &e);
    try std.testing.expectEqualSlices(u8, &.{ 9, 9, 9, 9, 128, 255, 128, 255, 0, 0, 0, 0 }, &m);
}

pub fn print_legend(out: *std.Io.Writer) !void {
    try out.writeAll("# legend");
    inline for (comptime std.enums.values(palette.Color), 0..) |c, i| {
        try out.print(" {c}={s}", .{ Grid.glyphs[i], @tagName(c) });
    }
    try out.writeAll(" ?=hole\n");
}

test "glyphs cover the palette once each, then the hole" {
    try std.testing.expectEqual(palette.rgb.len + 1, Grid.glyphs.len);
    for (Grid.glyphs, 0..) |c, i| {
        try std.testing.expectEqual(@as(?u8, @intCast(i)), Grid.glyph_index(c));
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
    const g = try pad_rows(std.testing.allocator, .{ .w = 1, .h = 1, .px = &px }, 3);
    defer std.testing.allocator.free(g.px);
    try std.testing.expectEqualSlices(u8, &.{ 1, 2, 3, 4, 0, 0, 0, 0, 0, 0, 0, 0 }, g.px);
}

fn tile_clear(gpa: std.mem.Allocator, img: png.Rgba) ![]bool {
    const tw = img.w / tile_px;
    const th = img.h / tile_px;
    const out = try gpa.alloc(bool, tw * th);
    for (0..th) |ty| for (0..tw) |tx| {
        var empty = true;
        for (0..tile_px) |y| for (0..tile_px) |x| {
            const p = img.at(tx * tile_px + x, ty * tile_px + y);
            if (try palette_rgba.index_of(p) != 0) empty = false;
        };
        out[ty * tw + tx] = empty;
    };
    return out;
}

fn rect_clear(clear: []const bool, tw: usize, th: usize, r: [4]usize) bool {
    if (r[0] + r[2] > tw or r[1] + r[3] > th) return false;
    for (r[1]..r[1] + r[3]) |j| for (r[0]..r[0] + r[2]) |i| if (!clear[j * tw + i]) return false;
    return true;
}

test "free: a rect is clear only when every tile in it is" {
    const clear = [_]bool{ true, true, false, true, true, true };
    try std.testing.expect(rect_clear(&clear, 3, 2, .{ 0, 0, 2, 2 }));
    try std.testing.expect(!rect_clear(&clear, 3, 2, .{ 1, 0, 2, 2 }));
    try std.testing.expect(!rect_clear(&clear, 3, 2, .{ 2, 1, 2, 1 }));
}

fn flat_normals(sheet: png.Rgba, normals: png.Rgba, r: Rect) usize {
    var n: usize = 0;
    for (r.y..r.y + r.h) |y| for (r.x..r.x + r.w) |x| {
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
    const r: Rect = .{ .x = 0, .y = 0, .w = 2, .h = 1 };
    try std.testing.expectEqual(1, flat_normals(sheet, normals, r));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 0, 0, 128, 128, 255, 1 }, &m);
}

pub fn get_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const r = try rect_arg(a);
    try out.print("# get {s} {s} {s} {s}\n", .{ a[0], a[1], a[2], a[3] });
    try print_legend(out);
    try Grid.print(out, try read(arena, try c.sheet(), r));
}

pub fn put_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    if (a.len != 3) return args.usage(out);
    const g = try c.grid_file(a[2]);
    const x = try cli.number(usize, a[0]) * tile_px;
    try write(try c.sheet(), x, try cli.number(usize, a[1]) * tile_px, g);
    try save(io, arena, try c.sheet());
    try out.print("put {d}x{d} px at tile {s},{s}\n", .{ g.w, g.h, a[0], a[1] });
}

pub fn free_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    if (a.len != 2) return args.usage(out);
    const sheet = try c.sheet();
    const tw = sheet.w / tile_px;
    const th = sheet.h / tile_px;
    const clear = try tile_clear(arena, sheet);
    var found: usize = 0;
    for (0..th) |ty| for (0..tw) |tx| {
        if (found == 20) break;
        const need_w = try cli.number(usize, a[0]);
        const need_h = try cli.number(usize, a[1]);
        if (!rect_clear(clear, tw, th, .{ tx, ty, need_w, need_h })) continue;
        try out.print("{d} {d}\n", .{ tx, ty });
        found += 1;
    };
}

pub fn grow_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    if (a.len != 1) return args.usage(out);
    const h = try cli.number(usize, a[0]) * tile_px;
    for ([_][]const u8{ sheet_path, normals_path, elevation_path }) |path| {
        const img = try image_file.read_png(io, arena, path);
        const grown = try pad_rows(arena, img, h);
        try image_file.write_png(io, arena, path, grown);
    }
    try out.print("grew the sheet, normals and elevation to {d} px high\n", .{h});
    return;
}

pub fn flatnormals_command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const r = try rect_arg(a);
    const normals = try image_file.read_png(io, arena, normals_path);
    const n = flat_normals(try c.sheet(), normals, r);
    try image_file.write_png(io, arena, normals_path, normals);
    try out.print("flat normals on {d} px\n", .{n});
    return;
}
