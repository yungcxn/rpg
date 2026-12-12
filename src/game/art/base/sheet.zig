//! the baked sheet, material and menu images embedded as renderer images

const std = @import("std");
const engine = @import("engine");
const palette = @import("palette");
const art_ink = @import("ink.zig");

const sheet_blob align(@alignOf(u32)) = @embedFile("sheet").*;
const material_blob align(@alignOf(u32)) = @embedFile("material").*;
const menu_blob align(@alignOf(u32)) = @embedFile("menu").*;
const sheet_w_texels = std.mem.readInt(u32, sheet_blob[0..4], .little);
const menu_w_texels = std.mem.readInt(u32, menu_blob[0..4], .little);
const material_w_texels = std.mem.readInt(u32, material_blob[0..4], .little);

// the header by readInt: reading it through the u32 view cost 1.3 s of every compile
fn image_of(comptime blob: []align(@alignOf(u32)) const u8) engine.frame.Image {
    const w = std.mem.readInt(u32, blob[0..4], .little);
    const h = std.mem.readInt(u32, blob[4..8], .little);
    std.debug.assert(blob.len == header_bytes + w * h * bytes_per_word);
    return .{ .w = w, .h = h, .texels = std.mem.bytesAsSlice(u32, blob[header_bytes..]) };
}

pub const colors = image_of(&sheet_blob);
pub const material = image_of(&material_blob);
pub const menu = image_of(&menu_blob);

const elevation_shift = 7;
const elevation_bits = 7;
const elevation_mask = (1 << elevation_bits) - 1;
const bits_per_material_pixel = 16;

pub fn elevation(x: u32, y: u32) u32 {
    const offset = header_bytes + (y * material_w_texels + x / 2) * bytes_per_word;
    const word = std.mem.readInt(u32, material_blob[offset..][0..4], .little);
    return word >> @intCast(x % 2 * bits_per_material_pixel + elevation_shift) & elevation_mask;
}

pub const ramps: [palette.ramps.len]engine.layout.Ramp = blk: {
    var out: [palette.ramps.len]engine.layout.Ramp = undefined;
    for (&out, palette.ramps) |*o, r| {
        o.* = .{ .down = @backingInt(r.down), .up = @backingInt(r.up) };
    }
    break :blk out;
};

pub const warm: [palette.warm.len]u4 = blk: {
    var out: [16]u4 = undefined;
    for (&out, palette.warm) |*o, c| o.* = @backingInt(c);
    break :blk out;
};

// the renderer's status tint maps (engine.frame.Config.tints), by `palette.Tint`
pub const tints: [1 << @bitSizeOf(palette.Tint)][16]u4 = blk: {
    var out: [1 << @bitSizeOf(palette.Tint)][16]u4 = @splat(std.simd.iota(u4, 16));
    for (std.enums.values(palette.Tint)) |t| {
        for (&out[@backingInt(t)], palette.map_of(t)) |*o, c| o.* = @backingInt(c);
    }
    break :blk out;
};

pub const glow_mask: u16 = blk: {
    var m: u16 = 0;
    for (palette.glowing) |c| m |= @as(u16, 1) << @backingInt(c);
    break :blk m;
};

const header_bytes = 8;
const bytes_per_word = 4;
const pixels_per_word = 8;
const bits_per_pixel = 4;

pub fn tile_empty(tx: usize, ty: usize) bool {
    return blob_tile_empty(&sheet_blob, tx, ty);
}

pub fn menu_tile_empty(tx: usize, ty: usize) bool {
    return blob_tile_empty(&menu_blob, tx, ty);
}

// reads the blob bytes, not Image.texels: a u32 view over the blob made the comptime map 6x
// slower to compile (598 s against 98 s, kb/perf.txt 2026-12-06)
fn blob_tile_empty(blob: []const u8, tx: usize, ty: usize) bool {
    const w = std.mem.readInt(u32, blob[0..4], .little);
    const words_per_row = engine.layout.tile_px / pixels_per_word;
    for (0..engine.layout.tile_px) |row| for (0..words_per_row) |k| {
        const word = (ty * engine.layout.tile_px + row) * w + tx * words_per_row + k;
        const offset = header_bytes + word * bytes_per_word;
        if (std.mem.readInt(u32, blob[offset..][0..4], .little) != 0) return false;
    };
    return true;
}

pub fn pixel(x: usize, y: usize) u8 {
    return blob_pixel(&sheet_blob, sheet_w_texels, x, y);
}

pub fn menu_pixel(x: usize, y: usize) u8 {
    return blob_pixel(&menu_blob, menu_w_texels, x, y);
}

fn blob_pixel(blob: []const u8, w_texels: usize, x: usize, y: usize) u8 {
    const offset = header_bytes + (y * w_texels + x / pixels_per_word) * bytes_per_word;
    const word = std.mem.readInt(u32, blob[offset..][0..4], .little);
    return @intCast(word >> @intCast(x % pixels_per_word * bits_per_pixel) & 0xf);
}

/// a block of tiles has a drawn pixel
pub fn block_drawn(tx: usize, ty: usize, w: usize, h: usize) bool {
    for (0..w) |x| for (0..h) |y| if (!tile_empty(tx + x, ty + y)) return true;
    return false;
}

test "sheet header and emptiness" {
    try std.testing.expectEqual(@as(u32, 416), colors.w);
    // the drawn 2560 rows, then the blade pack's (kb/blade-atlas.txt), in the u8 tile range
    try std.testing.expect(colors.h > 2560 and colors.h <= 256 * engine.layout.tile_px);
    try std.testing.expectEqual(@as(u32, 3328 / 2), material.w);
    try std.testing.expectEqual(colors.h, material.h);
    comptime {
        std.debug.assert(!tile_empty(1, 0));
        std.debug.assert(tile_empty(14, 1));
        std.debug.assert(!tile_empty(9, 45));
    }
}

test "the blob reads match the texels views: every menu pixel, every elevation" {
    for (0..menu.h) |y| for (0..menu.w * 8) |x| {
        const word = menu.texels[y * menu.w + x / 8];
        try std.testing.expectEqual(word >> @intCast(x % 8 * 4) & 0xf, menu_pixel(x, y));
    };
    for (0..material.h) |y| for (0..material.w * 2) |x| {
        const word = material.texels[y * material.w + x / 2];
        const want = word >> @intCast(x % 2 * 16 + 7) & 0x7f;
        try std.testing.expectEqual(want, elevation(@intCast(x), @intCast(y)));
    };
}

test "the art_ink blob matches a pixel scan: every tile's box and width, every column top" {
    const tiles_w = colors.w * 8 / engine.layout.tile_px;
    const tiles_h = colors.h / engine.layout.tile_px;
    comptime std.debug.assert(art_ink.tile_px == engine.layout.tile_px);
    for (0..tiles_h) |ty| for (0..tiles_w) |tx| {
        var want: art_ink.Tile = .{
            .x0 = engine.layout.tile_px,
            .x1 = 0,
            .y0 = engine.layout.tile_px,
            .y1 = 0,
            .bright_w = 0,
        };
        for (0..engine.layout.tile_px) |y| for (0..engine.layout.tile_px) |x| {
            const p = pixel(tx * engine.layout.tile_px + x, ty * engine.layout.tile_px + y);
            const xb: u8 = @intCast(x);
            const yb: u8 = @intCast(y);
            if (p > 1) want.bright_w = @max(want.bright_w, xb + 1);
            if (p == 0) continue;
            want.x0 = @min(want.x0, xb);
            want.x1 = @max(want.x1, xb + 1);
            want.y0 = @min(want.y0, yb);
            want.y1 = @max(want.y1, yb + 1);
        };
        try std.testing.expectEqual(want, art_ink.tile(tx, ty));
        for (0..engine.layout.tile_px) |x| {
            const col = tx * engine.layout.tile_px + x;
            const top: u8 = for (0..engine.layout.tile_px) |y| {
                if (pixel(col, ty * engine.layout.tile_px + y) != 0) break @intCast(y);
            } else art_ink.none;
            try std.testing.expectEqual(top, art_ink.column_top(col, ty));
        }
    };
}
