//! sheet art measured at compile time: the run of one colour around a seed, a sprite's ink

const std = @import("std");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const art_sheet = @import("sheet.zig");

pub const Rect = struct { x: u16, y: u16, w: u16, h: u16 };

pub const Atlas = enum { sheet, menu };

fn atlas_pixel(comptime atlas: Atlas, x: usize, y: usize) u8 {
    if (atlas == .sheet) return art_sheet.pixel(x, y);
    return art_sheet.menu_pixel(x, y);
}

pub fn runs_around(pixels: anytype, seed_x: usize, seed_y: usize) Rect {
    const color = pixels.at(seed_x, seed_y);
    var x0: usize = seed_x;
    while (x0 > 0 and pixels.at(x0 - 1, seed_y) == color) x0 -= 1;

    var x1: usize = seed_x + 1;
    while (pixels.at(x1, seed_y) == color) x1 += 1;

    var y0: usize = seed_y;
    while (y0 > 0 and pixels.at(seed_x, y0 - 1) == color) y0 -= 1;

    var y1: usize = seed_y + 1;
    while (pixels.at(seed_x, y1) == color) y1 += 1;

    return .{
        .x = @intCast(x0),
        .y = @intCast(y0),
        .w = @intCast(x1 - x0),
        .h = @intCast(y1 - y0),
    };
}

pub fn flat_rect(
    comptime atlas: Atlas,
    comptime cell: u32,
    comptime seed_x: u16,
    comptime seed_y: u16,
) Rect {
    @setEvalBranchQuota(1_000_000);
    const origin: engine_shaders_layout.Cell = @bitCast(cell);
    const Pixels = struct {
        left: usize,
        top: usize,

        fn at(self: @This(), x: usize, y: usize) u8 {
            return atlas_pixel(atlas, self.left + x, self.top + y);
        }
    };
    const pixels: Pixels = .{
        .left = @as(usize, origin.tx) * engine_shaders_layout.tile_px,
        .top = @as(usize, origin.ty) * engine_shaders_layout.tile_px,
    };
    return runs_around(pixels, seed_x, seed_y);
}

pub fn px_bounds(sprite: engine_shaders_layout.Sprite) [4]f32 {
    const cell: engine_shaders_layout.Cell = @bitCast(sprite.cell);
    const left = @as(usize, cell.tx) * engine_shaders_layout.tile_px;
    const top = @as(usize, cell.ty) * engine_shaders_layout.tile_px;
    var bounds = [4]f32{ engine_shaders_layout.tile_px, engine_shaders_layout.tile_px, 0, 0 };
    for (0..engine_shaders_layout.tile_px) |y| for (0..engine_shaders_layout.tile_px) |x| {
        if (art_sheet.pixel(left + x, top + y) == 0) continue;
        const fx: f32 = @floatFromInt(x);
        const fy: f32 = @floatFromInt(y);
        bounds = .{
            @min(bounds[0], fx),
            @min(bounds[1], fy),
            @max(bounds[2], fx + 1),
            @max(bounds[3], fy + 1),
        };
    };
    return .{
        sprite.x + bounds[0],
        sprite.y + bounds[1],
        sprite.x + bounds[2],
        sprite.y + bounds[3],
    };
}

test "flat_rect: the run of one color around a seed, in sprite px" {
    const P = @import("../hud.zig").plate;
    const left = comptime flat_rect(.sheet, P.middle[0][0], 15, 8);
    try std.testing.expectEqual(@as(u16, 5), left.x);
}
