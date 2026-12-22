//! the fx layer's flat runs (src/game/art/base/run.zig): a row of 1 to 16 px, a cell a length

const std = @import("std");
const png = @import("png");
const art = @import("art");
const image = @import("image");
const run = @import("run");

pub const rect = art.Rect.tiles(run.tx, run.ty, run.lengths, 1);

pub fn draw(sheet: png.Rgba) void {
    for (0..run.lengths) |cell| for (0..cell + 1) |x| {
        const at = [2]usize{ rect.x + cell * art.Grid.tile_px + x, rect.y + run.row };
        sheet.at(at[0], at[1]).* = image.palette.rgba_of(run.color);
    };
}

test "run cells: cell k holds a row of k + 1 px, nothing else" {
    const w = rect.x + rect.w;
    const px = try std.testing.allocator.alloc(u8, w * rect.h * 4);
    defer std.testing.allocator.free(px);
    @memset(px, 0);
    const sheet: png.Rgba = .{ .w = @intCast(w), .h = @intCast(rect.h), .px = px };
    draw(sheet);
    for (0..run.lengths) |cell| for (0..art.Grid.tile_px) |y| for (0..art.Grid.tile_px) |x| {
        const inked = sheet.at(rect.x + cell * art.Grid.tile_px + x, y)[3] != 0;
        try std.testing.expectEqual(y == run.row and x <= cell, inked);
    };
}
