//! sheet art measured at compile time: the run of one colour around a seed, a sprite's ink

const std = @import("std");
const engine = @import("engine");
const art_sheet = @import("sheet.zig");
const art_hud = @import("../hud.zig");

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
    const origin: engine.layout.Cell = @bitCast(cell);
    const Pixels = struct {
        left: usize,
        top: usize,

        fn at(self: @This(), x: usize, y: usize) u8 {
            return atlas_pixel(atlas, self.left + x, self.top + y);
        }
    };
    const pixels: Pixels = .{
        .left = @as(usize, origin.tx) * engine.layout.tile_px,
        .top = @as(usize, origin.ty) * engine.layout.tile_px,
    };
    return runs_around(pixels, seed_x, seed_y);
}

pub fn px_bounds(s: engine.layout.Sprite) [4]f32 {
    const at: engine.layout.Cell = @bitCast(s.cell);
    var b = [4]f32{ engine.layout.tile_px, engine.layout.tile_px, 0, 0 };
    for (0..engine.layout.tile_px) |y| for (0..engine.layout.tile_px) |x| {
        const left = @as(usize, at.tx) * engine.layout.tile_px;
        const top = @as(usize, at.ty) * engine.layout.tile_px;
        if (art_sheet.pixel(left + x, top + y) == 0) continue;
        const fx: f32 = @floatFromInt(x);
        const fy: f32 = @floatFromInt(y);
        b = .{ @min(b[0], fx), @min(b[1], fy), @max(b[2], fx + 1), @max(b[3], fy + 1) };
    };
    return .{ s.x + b[0], s.y + b[1], s.x + b[2], s.y + b[3] };
}

test "flat_rect: the run of one color around a seed, in sprite px" {
    const P = art_hud.plate;
    const left = comptime flat_rect(.sheet, P.middle[0][0], 15, 8);
    try std.testing.expectEqual(@as(u16, 5), left.x);
}
