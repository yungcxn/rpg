//! the beam chunks (src/game/art/base/chunk.zig): a beam's pixel steps, a cell per rise

const std = @import("std");
const png = @import("png");
const art = @import("art");
const image = @import("image");
const chunk = @import("chunk");
const Rect = @import("Rect.zig");

pub const rect = Rect.tiles(chunk.tx, chunk.ty, chunk.rises, chunk.colors.len * 2);

// one px per step along the major axis, a flat and a steep row per color, a cell per rise
pub fn draw(img: png.Rgba) void {
    for (chunk.colors, 0..) |color, row| for (0..2) |steep| for (0..chunk.rises) |rise| {
        const cx = rect.x + rise * art.Grid.tile_px;
        const cy = rect.y + (2 * row + steep) * art.Grid.tile_px;
        for (0..chunk.len) |k| {
            const o = chunk.offset(@intCast(k), @intCast(rise));
            const x, const y = if (steep == 1) .{ o, k } else .{ k, o };
            img.at(cx + x, cy + y).* = image.palette.rgba_of(color);
        }
    };
}

test "beam cells: one px per step along the major axis, all in the chunk's color" {
    const w = rect.x + rect.w;
    const h = rect.y + rect.h;
    const px = try std.testing.allocator.alloc(u8, w * h * 4);
    defer std.testing.allocator.free(px);
    @memset(px, 0);
    const img: png.Rgba = .{ .w = @intCast(w), .h = @intCast(h), .px = px };
    draw(img);
    for (chunk.colors, 0..) |color, row| for (0..2) |steep| for (0..chunk.rises) |rise| {
        const cx = rect.x + rise * art.Grid.tile_px;
        const cy = rect.y + (2 * row + steep) * art.Grid.tile_px;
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
