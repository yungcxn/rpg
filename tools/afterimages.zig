//! build step: the cyborg dash's afterimages derived from its band in the drawn pngs

// the lean as a dithered sky blue purple ramp (the user 2026-12-06: 2 or 3 afterimages,
// dithered between the picked tints, not plain blue). The ramp runs along the whole trail,
// newest front sky, oldest back purple, each step an ordered dither of two tints; older images
// thin out and the ink outline stays. Rows 29..31, tx 0..35 are build output (age a, facing f
// at tx (a * 3 + f) * 3; src/game/art/cyborg.zig afterimage reads it the same way): the drawn
// pngs keep them empty.
// usage: afterimages <sheet.png> <normals.png> <elevation.png> then the three outputs
const std = @import("std");
const png = @import("png.zig");
const palette = @import("palette");

const tile = 16;
const cell = 3;
const side = cell * tile;
const src_row = 26;
const dst_row = 29;
const owned_tiles = 36;
const dash_tx = [3]usize{ 16, 48, 80 };
const lean = 2;
pub const ages = 3;
const keep = [ages]f32{ 1, 0.8, 0.62 };
const stops = [_]palette.Color{ .sky, .blue, .purple };
const bayer = [4][4]u8{ .{ 0, 8, 2, 10 }, .{ 12, 4, 14, 6 }, .{ 3, 11, 1, 9 }, .{ 15, 7, 13, 5 } };

const Facing = enum { down, up, right };

fn rgba(c: palette.Color) [4]u8 {
    const v = palette.rgb[@backingInt(c)];
    return .{ @truncate(v >> 16), @truncate(v >> 8), @truncate(v), 255 };
}

fn threshold(x: usize, y: usize) f32 {
    return (@as(f32, @floatFromInt(bayer[y % 4][x % 4])) + 0.5) / 16;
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

const Box = struct { x0: usize, y0: usize, x1: usize, y1: usize };

fn ink_box(img: png.Rgba, sx: usize, sy: usize) Box {
    var b: Box = .{ .x0 = side, .y0 = side, .x1 = 0, .y1 = 0 };
    for (0..side) |y| for (0..side) |x| {
        if (img.at(sx + x, sy + y)[3] == 0) continue;
        b = .{ .x0 = @min(b.x0, x), .y0 = @min(b.y0, y), .x1 = @max(b.x1, x), .y1 = @max(b.y1, y) };
    };
    return b;
}

// how far back from the moving front a pixel is, 0 to 1 over the silhouette
fn back_of(f: Facing, b: Box, x: usize, y: usize) f32 {
    const along: [2]f32 = switch (f) {
        .right => .{ @floatFromInt(b.x1 - x), @floatFromInt(b.x1 - b.x0) },
        .down => .{ @floatFromInt(b.y1 - y), @floatFromInt(b.y1 - b.y0) },
        .up => .{ @floatFromInt(y - b.y0), @floatFromInt(b.y1 - b.y0) },
    };
    return along[0] / @max(along[1], 1);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 7) return error.Usage;
    var imgs: [3]png.Rgba = undefined;
    for (&imgs, argv[1..4]) |*img, name| {
        const bytes = try std.Io.Dir.cwd().readFileAlloc(io, name, gpa, .unlimited);
        img.* = try png.decode(gpa, bytes);
    }
    for (imgs, argv[1..4]) |img, name| if (!owned_empty(img)) {
        std.log.err("{s}: rows {d}..{d} tx 0..{d} are the build's afterimages, keep them empty", .{
            name, dst_row, dst_row + cell - 1, owned_tiles - 1,
        });
        return error.AfterimageRowsDrawn;
    };
    bake(imgs);
    for (imgs, argv[4..7]) |img, name| {
        const data = try png.encode(gpa, img);
        try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = name, .data = data });
    }
}

fn owned_empty(img: png.Rgba) bool {
    for (0..cell * tile) |y| for (0..owned_tiles * tile) |x| {
        if (img.at(x, dst_row * tile + y)[3] != 0) return false;
    };
    return true;
}

// sheet, normals and elevation: the afterimages written into the owned rows
fn bake(imgs: [3]png.Rgba) void {
    const sheet = imgs[0];
    const ink = rgba(.ink);
    for (0..ages) |age| for (std.enums.values(Facing), 0..) |f, fi| {
        const sx = (dash_tx[fi] + lean * cell) * tile;
        const sy = src_row * tile;
        const dx = (age * 3 + fi) * side;
        const dy = dst_row * tile;
        const box = ink_box(sheet, sx, sy);
        for (0..side) |y| for (0..side) |x| {
            const p = sheet.at(sx + x, sy + y).*;
            if (p[3] == 0 or !kept(age, x, y)) continue;
            const is_ink = std.mem.eql(u8, p[0..3], ink[0..3]);
            const u = trail_at(age, back_of(f, box, x, y));
            sheet.at(dx + x, dy + y).* = if (is_ink) p else rgba(tint(u, x, y));
            for (imgs[1..]) |img| img.at(dx + x, dy + y).* = img.at(sx + x, sy + y).*;
        };
    };
}

test "the ramp walks sky to blue to purple along the trail, dithered between neighbours" {
    try std.testing.expectEqual(palette.Color.sky, tint(0, 0, 0));
    try std.testing.expectEqual(palette.Color.purple, tint(1, 0, 0));
    var seen: [3]usize = @splat(0);
    for (0..ages) |age| for (0..4) |y| for (0..4) |x| {
        const c = tint(trail_at(age, 0.5), x, y);
        for (stops, 0..) |s, i| seen[i] += @intFromBool(c == s);
    };
    for (seen) |n| try std.testing.expect(n > 0);
    try std.testing.expect(kept(0, 3, 3) and !kept(ages - 1, 0, 3));
}
