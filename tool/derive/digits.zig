//! the hit numbers' digits (art/base/digits.zig): each face at each height, its outline beside

const std = @import("std");
const png = @import("png");
const art = @import("art");
const image = @import("image");
const digits = @import("digits");

pub const rect = art.Rect.tiles(digits.tx, digits.ty, digits.tiles_w, digits.rows);
const snow = 15;
const ink = 1;

pub fn draw(img: png.Rgba) void {
    for (std.enums.values(digits.Face)) |face| for (digits.shape(face).heights) |height| {
        for (0..10) |d| {
            const at = digits.tile(face, height, @intCast(d));
            const x0 = @as(usize, at[0]) * art.Grid.tile_px;
            const y0 = @as(usize, at[1]) * art.Grid.tile_px;
            for (0..height) |y| for (0..digits.shape(face).w) |x| {
                if (!digits.inked(face, @intCast(d), height, x, y)) continue;
                img.at(x0 + x + 1, y0 + y + 1).* = image.palette.rgba_of(snow);
                for (0..3) |oy| for (0..3) |ox| {
                    img.at(x0 + art.Grid.tile_px + x + ox, y0 + y + oy).* =
                        image.palette.rgba_of(ink);
                };
            };
        }
    };
}

test "a digit's glyph sits 1 px in, its outline covers it and one px round it" {
    const w = rect.x + rect.w;
    const h = rect.y + rect.h;
    const px = try std.testing.allocator.alloc(u8, w * h * 4);
    defer std.testing.allocator.free(px);
    @memset(px, 0);
    const img: png.Rgba = .{ .w = @intCast(w), .h = @intCast(h), .px = px };
    draw(img);
    const at = digits.tile(.small, 5, 1);
    const x0 = @as(usize, at[0]) * art.Grid.tile_px;
    const y0 = @as(usize, at[1]) * art.Grid.tile_px;
    try std.testing.expectEqual(image.palette.rgba_of(snow), img.at(x0 + 2, y0 + 1).*);
    try std.testing.expectEqual(@as(u8, 0), img.at(x0 + 1, y0 + 1)[3]);
    const outline = x0 + art.Grid.tile_px;
    try std.testing.expectEqual(image.palette.rgba_of(ink), img.at(outline + 2, y0 + 1).*);
    try std.testing.expectEqual(image.palette.rgba_of(ink), img.at(outline, y0).*);
    try std.testing.expectEqual(@as(u8, 0), img.at(outline + 5, y0)[3]);
}
