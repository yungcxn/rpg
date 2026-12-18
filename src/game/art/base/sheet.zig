//! the baked sheet, material and menu images embedded as renderer images

const std = @import("std");
const engine_draw = @import("engine:draw.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const blob = @import("blob");
const palette = @import("palette");
const ink = @import("ink.zig");

const sheet_blob align(@alignOf(u32)) = @embedFile("sheet").*;
const material_blob align(@alignOf(u32)) = @embedFile("material").*;
const menu_blob align(@alignOf(u32)) = @embedFile("menu").*;
const sheet_w_texels = w_texels(&sheet_blob);
const menu_w_texels = w_texels(&menu_blob);
const material_w_texels = w_texels(&material_blob);

// tool/sheet.zig's header: the texel type's stamp, the width in texels, the height in px, the
// content hash
const header_bytes = blob.stamp_bytes + 2 * 4 + 8;
const bytes_per_word = 4;

// the header by readInt: reading it through the u32 view cost 1.3 s of every compile
fn w_texels(bytes: []const u8) u32 {
    return std.mem.readInt(u32, bytes[blob.stamp_bytes..][0..4], .little);
}

fn image_of(
    comptime bytes: []align(@alignOf(u32)) const u8,
    comptime Texel: type,
) engine_draw.Image {
    if (std.mem.readInt(u64, bytes[0..blob.stamp_bytes], .little) != blob.stamp(Texel)) {
        @compileError("a texel layout other than the one tool/sheet.zig baked");
    }
    const w = w_texels(bytes);
    const h = std.mem.readInt(u32, bytes[blob.stamp_bytes + 4 ..][0..4], .little);
    const hash = std.mem.readInt(u64, bytes[blob.stamp_bytes + 2 * 4 ..][0..8], .little);
    std.debug.assert(bytes.len == header_bytes + w * h * bytes_per_word);
    const texels = std.mem.bytesAsSlice(u32, bytes[header_bytes..]);
    return .{ .w = w, .h = h, .texels = texels, .hash = hash };
}

pub const colors = image_of(&sheet_blob, engine_shader_layout.ColorTexel);
pub const material = image_of(&material_blob, engine_shader_layout.MaterialTexel);
pub const menu = image_of(&menu_blob, engine_shader_layout.ColorTexel);

pub fn elevation(x: u32, y: u32) u32 {
    const per = engine_shader_layout.material_px;
    const offset = header_bytes + (y * material_w_texels + x / per) * bytes_per_word;
    const word = std.mem.readInt(u32, material_blob[offset..][0..4], .little);
    const half = word >> @intCast(x % per * @bitSizeOf(engine_shader_layout.Material));
    return engine_shader_layout.get(engine_shader_layout.Material, "elevation", half);
}

pub const ramps: [palette.ramps.len]engine_shader_layout.Ramp = blk: {
    var out: [palette.ramps.len]engine_shader_layout.Ramp = undefined;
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

// the renderer's status tint maps (engine_draw.Config.tints), by `palette.Tint`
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

const pixels_per_word = engine_shader_layout.color_px;
const bits_per_pixel = engine_shader_layout.color_bits;
const color_mask = (1 << bits_per_pixel) - 1;

pub fn tile_empty(tx: usize, ty: usize) bool {
    return blob_tile_empty(&sheet_blob, tx, ty);
}

pub fn menu_tile_empty(tx: usize, ty: usize) bool {
    return blob_tile_empty(&menu_blob, tx, ty);
}

// reads the blob bytes, not Image.texels: a u32 view over the blob made the comptime map 6x
// slower to compile (598 s against 98 s, kb/perf.txt 2026-12-06)
fn blob_tile_empty(bytes: []const u8, tx: usize, ty: usize) bool {
    const w = w_texels(bytes);
    const words_per_row = engine_shader_layout.tile_px / pixels_per_word;
    for (0..engine_shader_layout.tile_px) |row| for (0..words_per_row) |k| {
        const word = (ty * engine_shader_layout.tile_px + row) * w + tx * words_per_row + k;
        const offset = header_bytes + word * bytes_per_word;
        if (std.mem.readInt(u32, bytes[offset..][0..4], .little) != 0) return false;
    };
    return true;
}

pub fn pixel(x: usize, y: usize) u8 {
    return blob_pixel(&sheet_blob, sheet_w_texels, x, y);
}

pub fn menu_pixel(x: usize, y: usize) u8 {
    return blob_pixel(&menu_blob, menu_w_texels, x, y);
}

fn blob_pixel(bytes: []const u8, w: usize, x: usize, y: usize) u8 {
    const offset = header_bytes + (y * w + x / pixels_per_word) * bytes_per_word;
    const word = std.mem.readInt(u32, bytes[offset..][0..4], .little);
    return @intCast(word >> @intCast(x % pixels_per_word * bits_per_pixel) & color_mask);
}

pub fn block_drawn(tx: usize, ty: usize, w: usize, h: usize) bool {
    for (0..w) |x| for (0..h) |y| if (!tile_empty(tx + x, ty + y)) return true;
    return false;
}

test "sheet header and emptiness" {
    try std.testing.expectEqual(@as(u32, 416), colors.w);
    // the drawn 2560 rows, then the blade pack's (kb/blade-atlas.txt), in the u8 tile range
    try std.testing.expect(colors.h > 2560 and colors.h <= 256 * engine_shader_layout.tile_px);
    try std.testing.expectEqual(@as(u32, 3328 / 2), material.w);
    try std.testing.expectEqual(colors.h, material.h);
    try std.testing.expectEqual(engine_draw.content_hash(menu.w, menu.h, menu.texels), menu.hash);
    comptime {
        std.debug.assert(!tile_empty(1, 0));
        std.debug.assert(tile_empty(14, 1));
        std.debug.assert(!tile_empty(9, 45));
    }
}

test "the blob reads match the texels views: every menu pixel, every elevation" {
    for (0..menu.h) |y| for (0..menu.w * pixels_per_word) |x| {
        const word = menu.texels[y * menu.w + x / pixels_per_word];
        const want = word >> @intCast(x % pixels_per_word * bits_per_pixel) & color_mask;
        try std.testing.expectEqual(want, menu_pixel(x, y));
    };
    const per = engine_shader_layout.material_px;
    for (0..material.h) |y| for (0..material.w * per) |x| {
        const word = material.texels[y * material.w + x / per];
        const half = word >> @intCast(x % per * @bitSizeOf(engine_shader_layout.Material));
        const want = engine_shader_layout.get(engine_shader_layout.Material, "elevation", half);
        try std.testing.expectEqual(want, elevation(@intCast(x), @intCast(y)));
    };
}

test "the art_ink blob matches a pixel scan: every tile's box and width, every column top" {
    const tiles_w = colors.w * pixels_per_word / engine_shader_layout.tile_px;
    const tiles_h = colors.h / engine_shader_layout.tile_px;
    comptime std.debug.assert(ink.tile_px == engine_shader_layout.tile_px);
    for (0..tiles_h) |ty| for (0..tiles_w) |tx| {
        var want: ink.Tile = .{
            .x0 = engine_shader_layout.tile_px,
            .x1 = 0,
            .y0 = engine_shader_layout.tile_px,
            .y1 = 0,
            .bright_w = 0,
        };
        for (0..engine_shader_layout.tile_px) |y| for (0..engine_shader_layout.tile_px) |x| {
            const p = pixel(
                tx * engine_shader_layout.tile_px + x,
                ty * engine_shader_layout.tile_px + y,
            );
            const xb: u8 = @intCast(x);
            const yb: u8 = @intCast(y);
            if (p > 1) want.bright_w = @max(want.bright_w, xb + 1);
            if (p == 0) continue;
            want.x0 = @min(want.x0, xb);
            want.x1 = @max(want.x1, xb + 1);
            want.y0 = @min(want.y0, yb);
            want.y1 = @max(want.y1, yb + 1);
        };
        try std.testing.expectEqual(want, ink.tile(tx, ty));
        for (0..engine_shader_layout.tile_px) |x| {
            const col = tx * engine_shader_layout.tile_px + x;
            const top: u8 = for (0..engine_shader_layout.tile_px) |y| {
                if (pixel(col, ty * engine_shader_layout.tile_px + y) != 0) break @intCast(y);
            } else ink.none;
            try std.testing.expectEqual(top, ink.column_top(col, ty));
        }
    };
}
