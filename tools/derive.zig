//! build step: the art derived from the drawn pngs and from code, before anything reads them

// beam chunks (src/game/art/base/chunk.zig), the cyborg's afterimages (derive/afterimages.zig),
// flat normals under the rects of assets/derived.txt, the plateau stamps' elevation
// (src/game/art/base/stamps.zig), the card binder (derive/cards.zig) under the menu's drawn rows
// and
// the blade pack (derive/blade_pack.zig, assets/blades) under the sheet's. Each region is build
// output: the drawn pngs keep it empty, a drawn px there fails the build.
// usage: derive <sheet> <normals> <elevation> <menu> <derived.txt> <out sheet> <out normals>
//   <out elevation> <out menu> <out blade_pack.bin> then the blade specs (blade_pack order)
// FIXME: argv positions 1..11 must match build.zig's addArg order by hand (a swapped pair
// writes normals into the sheet): parse the paths once into a struct with named fields
// FIXME: four derivations inline (beam, flatten, flat_rects, the plateau elevation) while
// afterimages, blade_pack, cards and elevate are derive/ files: one
// derive/<region>.zig per derived region, derive.zig only the order and the keep_empty checks
const std = @import("std");
const png = @import("png");
const art = @import("art");
const chunk = @import("chunk");
const stamps = @import("stamps");
const cyborg_band = @import("cyborg_band");
const afterimages = @import("derive/afterimages.zig");
const blade_pack = @import("derive/blade_pack.zig");
const derive_cards = @import("derive/cards.zig");
const derive_elevate = @import("derive/elevate.zig");
const image = @import("image");

const flat_normal = [4]u8{ 128, 128, 255, 1 };

const Rect = struct { x: usize, y: usize, w: usize, h: usize };

fn tiles(tx: usize, ty: usize, w: usize, h: usize) Rect {
    return .{
        .x = tx * art.Grid.tile_px,
        .y = ty * art.Grid.tile_px,
        .w = w * art.Grid.tile_px,
        .h = h * art.Grid.tile_px,
    };
}

const beam_rect = tiles(chunk.tx, chunk.ty, chunk.rises, chunk.colors.len * 2);
const afterimage_rect = tiles(
    0,
    cyborg_band.afterimage_row,
    cyborg_band.afterimage_tiles,
    cyborg_band.cell_h,
);

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(arena);
    if (argv.len < 11) return error.Usage;
    const cwd = std.Io.Dir.cwd();
    var imgs: [4]png.Rgba = undefined;
    for (&imgs, argv[1..5]) |*img, path| {
        img.* = try png.decode(arena, try cwd.readFileAlloc(io, path, arena, .unlimited));
    }
    const sheet, const normals, const elevation, const menu = imgs;
    const flats = try flat_rects(arena, try cwd.readFileAlloc(io, argv[5], arena, .unlimited));

    for ([_]png.Rgba{ sheet, normals, elevation }, argv[1..4]) |img, path| {
        try keep_empty(img, afterimage_rect, path, "the cyborg's afterimages");
    }
    try keep_empty(sheet, beam_rect, argv[1], "the beam chunks");
    for (flats) |r| try keep_empty(normals, r, argv[2], "flat normals (assets/derived.txt)");
    inline for (comptime std.meta.declarations(stamps)) |name| {
        if (comptime std.mem.startsWith(u8, name, "plateau")) {
            try keep_empty(elevation, stamp_rect(@field(stamps, name)), argv[3], name);
        }
    }

    // FIXME: the same inline for over stamps filtered by "plateau" runs twice (keep_empty, then
    // elevate): one comptime list of the plateau stamps both loops walk
    beam(sheet);
    try afterimages.bake(arena, .{ sheet, normals, elevation });
    for (flats) |r| flatten(sheet, normals, r);
    inline for (comptime std.meta.declarations(stamps)) |name| {
        if (comptime std.mem.startsWith(u8, name, "plateau")) {
            try elevate(arena, sheet, elevation, stamp_rect(@field(stamps, name)));
        }
    }
    const cards = try derive_cards.draw(arena, menu);
    const blades = try blade_pack.pack_blades(arena, io, sheet.w, sheet.h, argv[11..]);
    const full = try blade_pack.under(arena, sheet, blades.img);

    try cwd.writeFile(io, .{ .sub_path = argv[10], .data = blades.bin });
    for ([_]png.Rgba{ full, normals, elevation, cards }, argv[6..10]) |img, path| {
        try cwd.writeFile(io, .{ .sub_path = path, .data = try png.encode(arena, img) });
    }
}

fn stamp_rect(s: anytype) Rect {
    return tiles(s.tx, s.ty, s.w, s.h);
}

fn keep_empty(img: png.Rgba, r: Rect, path: []const u8, what: []const u8) !void {
    const drawn = first_drawn(img, r) orelse return;
    const t = [4]usize{
        r.x / art.Grid.tile_px,
        r.y / art.Grid.tile_px,
        r.w / art.Grid.tile_px,
        r.h / art.Grid.tile_px,
    };
    std.log.err("{s}: px {d},{d} is drawn where the build derives {s}: keep tiles {d},{d} " ++
        "{d}x{d} empty", .{ path, drawn[0], drawn[1], what, t[0], t[1], t[2], t[3] });
    return error.DerivedRegionDrawn;
}

fn first_drawn(img: png.Rgba, r: Rect) ?[2]usize {
    for (r.y..r.y + r.h) |y| for (r.x..r.x + r.w) |x| {
        if (img.at(x, y)[3] != 0) return .{ x, y };
    };
    return null;
}

// `flatnormals <tx> <ty> <w> <h>` lines, # comments
fn flat_rects(arena: std.mem.Allocator, text: []const u8) ![]Rect {
    var list: std.ArrayList(Rect) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (line.len == 0 or line[0] == '#') continue;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        if (!std.mem.eql(u8, words.next().?, "flatnormals")) return error.BadDerivedLine;
        var n: [4]usize = undefined;
        for (&n) |*v| v.* = try std.fmt.parseInt(usize, words.next() orelse
            return error.BadDerivedLine, 10);
        try list.append(arena, tiles(n[0], n[1], n[2], n[3]));
    }
    return list.toOwnedSlice(arena);
}

// one px per step along the major axis, a flat and a steep row per color, a cell per rise
fn beam(img: png.Rgba) void {
    for (chunk.colors, 0..) |color, row| for (0..2) |steep| for (0..chunk.rises) |rise| {
        const cx = beam_rect.x + rise * art.Grid.tile_px;
        const cy = beam_rect.y + (2 * row + steep) * art.Grid.tile_px;
        for (0..chunk.len) |k| {
            const o = chunk.offset(@intCast(k), @intCast(rise));
            const x, const y = if (steep == 1) .{ o, k } else .{ k, o };
            img.at(cx + x, cy + y).* = image.palette.rgba_of(color);
        }
    };
}

// flat normals at height 0 under the drawn px: particles and tiny art cast no shadow
fn flatten(sheet: png.Rgba, normals: png.Rgba, r: Rect) void {
    for (r.y..r.y + r.h) |y| for (r.x..r.x + r.w) |x| {
        if (sheet.at(x, y)[3] != 0) normals.at(x, y).* = flat_normal;
    };
}

fn elevate(arena: std.mem.Allocator, sheet: png.Rgba, map: png.Rgba, r: Rect) !void {
    const grid = try art.Grid.of_image(arena, sheet, .{ r.x, r.y, r.w, r.h });
    const result = try derive_elevate.elevate(arena, grid);
    for (0..r.h) |y| for (0..r.w) |x| {
        const v = result.lift[y * r.w + x];
        map.at(r.x + x, r.y + y).* = if (v == 0) .{ 0, 0, 0, 0 } else .{ v, 0, 0, 255 };
    };
}

test "beam cells: one px per step along the major axis, all in the chunk's color" {
    const w = beam_rect.x + beam_rect.w;
    const h = beam_rect.y + beam_rect.h;
    const px = try std.testing.allocator.alloc(u8, w * h * 4);
    defer std.testing.allocator.free(px);
    @memset(px, 0);
    const img: png.Rgba = .{ .w = @intCast(w), .h = @intCast(h), .px = px };
    beam(img);
    for (chunk.colors, 0..) |color, row| for (0..2) |steep| for (0..chunk.rises) |rise| {
        const cx = beam_rect.x + rise * art.Grid.tile_px;
        const cy = beam_rect.y + (2 * row + steep) * art.Grid.tile_px;
        for (0..art.Grid.tile_px) |major| {
            var on: usize = 0;
            for (0..art.Grid.tile_px) |minor| {
                const x, const y = if (steep == 1) .{ minor, major } else .{ major, minor };
                const p = img.at(cx + x, cy + y).*;
                if (p[3] == 0) continue;
                on += 1;
                try std.testing.expectEqual(image.palette.rgba_of(color), p);
            }
            try std.testing.expectEqual(@as(usize, 1), on);
        }
    };
}

test "flat normals only under drawn px; a drawn px in a derived region is refused" {
    var s = [_]u8{ 0, 0, 0, 0, 9, 9, 9, 255 };
    var m: [8]u8 = @splat(0);
    const sheet: png.Rgba = .{ .w = 2, .h = 1, .px = &s };
    const normals: png.Rgba = .{ .w = 2, .h = 1, .px = &m };
    const r: Rect = .{ .x = 0, .y = 0, .w = 2, .h = 1 };
    flatten(sheet, normals, r);
    try std.testing.expectEqualSlices(u8, &(.{ 0, 0, 0, 0 } ++ flat_normal), &m);
    try std.testing.expectEqual([2]usize{ 1, 0 }, first_drawn(sheet, r).?);
    const rects = try flat_rects(std.testing.allocator, "# c\nflatnormals 1 2 3 4\n");
    defer std.testing.allocator.free(rects);
    try std.testing.expectEqual(tiles(1, 2, 3, 4), rects[0]);
}

test {
    _ = afterimages;
    _ = blade_pack;
}
