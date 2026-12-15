//! the cyborg dash's afterimages derived from its band (the build's derive step)

// the lean as a dithered sky blue purple ramp (the user 2026-12-06: 2 or 3 afterimages,
// dithered between the picked tints, not plain blue); the ramp runs along the whole trail,
// newest front sky, oldest back purple, each step an ordered dither of two tints; older images
// thin out and the ink outline stays; rows 29..31, tx 0..35 are build output (age a, facing f
// at tx (a * 3 + f) * 3; src/game/art/forms/cyborg.zig afterimage reads it the same way): the drawn
// pngs keep them empty
const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const art = @import("art");
const image = @import("image");
const engine_shaders_dither = @import("engine:shaders/dither.zig");
const cyborg_band = @import("cyborg_band");

const ages = cyborg_band.afterimage_ages;
const side = cyborg_band.dash_w * art.Grid.tile_px;
// the dash frame the afterimages copy, the lean
const lean = 2;
const keep = [ages]f32{ 1, 0.8, 0.62 };
const stops = [_]palette.Color{ .sky, .blue, .purple };

const Facing = enum { down, up, right };

fn threshold(x: usize, y: usize) f32 {
    return (@as(
        f32,
        @floatFromInt(engine_shaders_dither.bayer4(@intCast(x), @intCast(y))),
    ) + 0.5) / 16;
}

// where along the whole trail a pixel sits, 0 the newest image's front, 1 the oldest's back
pub fn trail_at(age: usize, back: f32) f32 {
    return (@as(f32, @floatFromInt(age)) + back) / ages;
}

// the tint at a trail spot: the two stops around it, ordered dither between them
pub fn tint(u: f32, x: usize, y: usize) palette.Color {
    const span = u * (stops.len - 1);
    const lower: usize = @min(@as(usize, @intFromFloat(span)), stops.len - 2);
    const mix = span - @as(f32, @floatFromInt(lower));
    const shifted = threshold(x + 1, y + 2);
    return if (mix > shifted) stops[lower + 1] else stops[lower];
}

pub fn kept(age: usize, x: usize, y: usize) bool {
    return threshold(x, y) < keep[age];
}

// how far back from the moving front a pixel is, 0 to 1 over the silhouette (its inked box)
fn back_of(facing: Facing, box: art.Grid.Box, x: usize, y: usize) f32 {
    const right = box.x1 - 1;
    const bottom = box.y1 - 1;
    const along: [2]f32 = switch (facing) {
        .right => .{ @floatFromInt(right - x), @floatFromInt(right - box.x0) },
        .down => .{ @floatFromInt(bottom - y), @floatFromInt(bottom - box.y0) },
        .up => .{ @floatFromInt(y - box.y0), @floatFromInt(bottom - box.y0) },
    };
    return along[0] / @max(along[1], 1);
}

// sheet, normals and elevation: the afterimages written into the owned rows
pub fn bake(arena: std.mem.Allocator, imgs: [3]png.Rgba) !void {
    const sheet = imgs[0];
    const ink = image.palette.rgba_of(@backingInt(palette.Color.ink));
    for (0..ages) |age| for (std.enums.values(Facing), 0..) |facing, facing_index| {
        const tx = facing_index * cyborg_band.facing_tiles + cyborg_band.dash_tx +
            lean * cyborg_band.dash_w;
        const sx = tx * art.Grid.tile_px;
        const sy = cyborg_band.band_row * art.Grid.tile_px;
        const dx = (age * 3 + facing_index) * side;
        const dy = cyborg_band.afterimage_row * art.Grid.tile_px;
        const band = try art.Grid.of_image(arena, sheet, .{ sx, sy, side, side });
        const box = band.inked(.{ 0, 0, side, side }) orelse continue;
        for (0..side) |y| for (0..side) |x| {
            const pixel = sheet.at(sx + x, sy + y).*;
            if (pixel[3] == 0 or !kept(age, x, y)) continue;
            const is_ink = std.mem.eql(u8, pixel[0..3], ink[0..3]);
            const u = trail_at(age, back_of(facing, box, x, y));
            const tinted = image.palette.rgba_of(@backingInt(tint(u, x, y)));
            sheet.at(dx + x, dy + y).* = if (is_ink) pixel else tinted;
            for (imgs[1..]) |img| img.at(dx + x, dy + y).* = img.at(sx + x, sy + y).*;
        };
    };
}

test "the ramp walks sky to blue to purple along the trail, dithered between neighbours" {
    try std.testing.expectEqual(palette.Color.sky, tint(0, 0, 0));
    try std.testing.expectEqual(palette.Color.purple, tint(1, 0, 0));
    var seen: [3]usize = @splat(0);
    for (0..ages) |age| for (0..4) |y| for (0..4) |x| {
        const color = tint(trail_at(age, 0.5), x, y);
        for (stops, 0..) |stop, i| seen[i] += @intFromBool(color == stop);
    };
    for (seen) |count| try std.testing.expect(count > 0);
    try std.testing.expect(kept(0, 3, 3) and !kept(ages - 1, 0, 3));
}
