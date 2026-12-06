//! px beam: writes the beam's 1 px chunk cells into the sheet

const std = @import("std");
const png = @import("png");
const chunk = @import("chunk");
const palette_rgba = @import("../palette_rgba.zig");
const Ctx = @import("Ctx.zig");
const Sheet = @import("Sheet.zig");
const args = @import("args.zig");
const tile_px = args.tile_px;

fn beam_cells(img: png.Rgba) !void {
    const w = chunk.rises * tile_px;
    const h = chunk.colors.len * 2 * tile_px;
    const x0 = chunk.tx * tile_px;
    const y0 = chunk.ty * tile_px;
    if (x0 + w > img.w or y0 + h > img.h) return error.OutsideSheet;
    for (0..h) |y| for (0..w) |x| {
        img.at(x0 + x, y0 + y).* = palette_rgba.rgba_of(0);
    };
    for (chunk.colors, 0..) |color, row| for (0..2) |steep| for (0..chunk.rises) |rise| {
        const cx = x0 + rise * tile_px;
        const cy = y0 + (2 * row + steep) * tile_px;
        for (0..chunk.len) |k| {
            const o = chunk.offset(@intCast(k), @intCast(rise));
            const x, const y = if (steep == 1) .{ o, k } else .{ k, o };
            img.at(cx + x, cy + y).* = palette_rgba.rgba_of(color);
        }
    };
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 0) return error.Usage;
    try beam_cells(try ctx.sheet());
    try Sheet.save(ctx.io, ctx.arena, try ctx.sheet());
    try out.print("beam chunks at tile {d},{d}\n", .{ chunk.tx, chunk.ty });
}

test "beam cells: one px per step along the major axis, all in the chunk's color" {
    const w = (chunk.tx + chunk.rises) * tile_px;
    const h = (chunk.ty + chunk.colors.len * 2) * tile_px;
    const px = try std.testing.allocator.alloc(u8, w * h * 4);
    defer std.testing.allocator.free(px);
    const img: png.Rgba = .{ .w = w, .h = h, .px = px };
    try beam_cells(img);
    for (chunk.colors, 0..) |color, row| for (0..2) |steep| for (0..chunk.rises) |rise| {
        const cx = (chunk.tx + rise) * tile_px;
        const cy = (chunk.ty + 2 * row + steep) * tile_px;
        for (0..tile_px) |major| {
            var on: usize = 0;
            for (0..tile_px) |minor| {
                const x, const y = if (steep == 1) .{ minor, major } else .{ major, minor };
                const p = img.at(cx + x, cy + y).*;
                if (p[3] == 0) continue;
                on += 1;
                try std.testing.expectEqual(palette_rgba.rgba_of(color), p);
            }
            try std.testing.expectEqual(@as(usize, 1), on);
        }
    };
}
