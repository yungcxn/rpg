//! build step: the menu atlas png and the land's map to a palette index texel file

// usage: menu <menu.png> <picture.bin> <menu.bin>
// the picture: a palette index a px, written by tool/overworld.zig
const std = @import("std");
const tool_sheet = @import("sheet.zig");
const image = @import("image");
const art = @import("art");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const map_page = @import("map_page");

const tile = art.Grid.tile_px;

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 4) return error.Usage;
    const gpa = init.gpa;
    const img = try image.file.read_png(init.io, gpa, argv[1]);
    defer gpa.free(img.px);
    const cwd = std.Io.Dir.cwd();
    const picture = try cwd.readFileAlloc(init.io, argv[2], gpa, .unlimited);
    defer gpa.free(picture);
    lay_map(img, picture) catch |err| {
        std.log.err("the land's map in the menu atlas: {t}", .{err});
        return err;
    };
    const colors = tool_sheet.pack_colors(gpa, img) catch |err| {
        std.log.err("{s}: {s}", .{ argv[1], @errorName(err) });
        return err;
    };
    defer gpa.free(colors.texels);
    try tool_sheet.write(init.io, argv[3], layout.ColorTexel, colors);
}

fn lay_map(atlas: image.png.Rgba, picture: []const u8) !void {
    const w, const h = map_page.size;
    if (picture.len != w * h) return error.PictureSize;
    for ([_]map_page.Place{ map_page.land, map_page.black }) |place| {
        for (0..@as(usize, place.h) * tile) |y| for (0..@as(usize, place.w) * tile) |x| {
            try put(atlas, place, x, y, @backingInt(palette.Color.ink));
        };
    }
    for (picture, 0..) |color, i| {
        const x, const y = .{ i % w, i / w };
        atlas.at(map_page.land.tx * tile + x, map_page.top(map_page.land) * tile + y).* =
            image.palette.rgba_of(color);
    }
    const last = map_page.dot_px - 1;
    for (0..map_page.dot_px) |y| for (0..map_page.dot_px) |x| {
        const rim = x == 0 or y == 0 or x == last or y == last;
        const color: palette.Color = if (rim) .ink else .snow;
        try put(atlas, map_page.dot, x, y, @backingInt(color));
    };
}

fn put(atlas: image.png.Rgba, place: map_page.Place, x: usize, y: usize, color: u8) !void {
    const px = atlas.at(place.tx * tile + x, map_page.top(place) * tile + y);
    if (px[3] != 0) return error.AtlasPxDrawn;
    px.* = image.palette.rgba_of(color);
}

test "the menu atlas is in the palette and fits a sprite" {
    const gpa = std.testing.allocator;
    const bytes = @embedFile("menu_png");
    const img = try image.png.decode(gpa, bytes);
    defer gpa.free(img.px);
    const colors = try tool_sheet.pack_colors(gpa, img);
    defer gpa.free(colors.texels);
    try std.testing.expectEqual(img.w / layout.color_px, colors.w_texels);
    try std.testing.expect(img.w % art.Grid.tile_px == 0 and img.h % art.Grid.tile_px == 0);
    var seen: u16 = 0;
    for (colors.texels) |t| for (0..layout.color_px) |k| {
        seen |= @as(u16, 1) << @intCast(t >> @intCast(k * layout.color_bits) & 15);
    };
    try std.testing.expect(seen & 1 != 0 and @popCount(seen) > 8);
}
