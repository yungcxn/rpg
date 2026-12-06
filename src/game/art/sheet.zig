//! the baked sheet, material and menu images embedded as renderer images

const std = @import("std");
const engine = @import("engine");
const palette = @import("palette");
const Renderer = engine.Renderer;

const tile_px = Renderer.tile_px;

const sheet_blob align(@alignOf(u32)) = @embedFile("sheet").*;
const material_blob align(@alignOf(u32)) = @embedFile("material").*;
const menu_blob align(@alignOf(u32)) = @embedFile("menu").*;
const sheet_w_texels = std.mem.readInt(u32, sheet_blob[0..4], .little);

fn image_of(comptime blob: []align(@alignOf(u32)) const u8) Renderer.Image {
    const words = std.mem.bytesAsSlice(u32, blob[0 .. blob.len / 4 * 4]);
    std.debug.assert(words.len - 2 == words[0] * words[1]);
    return .{ .w = words[0], .h = words[1], .texels = words[2..] };
}

pub const sheet = image_of(&sheet_blob);
pub const material = image_of(&material_blob);
pub const menu = image_of(&menu_blob);

const elevation_shift = 7;
const elevation_bits = 7;
const elevation_mask = (1 << elevation_bits) - 1;
const bits_per_material_pixel = 16;

pub fn elevation(x: u32, y: u32) u32 {
    const word = material.texels[y * material.w + x / 2];
    return word >> @intCast(x % 2 * bits_per_material_pixel + elevation_shift) & elevation_mask;
}

pub const ramps: [palette.ramps.len]Renderer.Ramp = blk: {
    var out: [palette.ramps.len]Renderer.Ramp = undefined;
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

pub const glow_mask: u16 = blk: {
    var m: u16 = 0;
    for (palette.glowing) |c| m |= @as(u16, 1) << @backingInt(c);
    break :blk m;
};

const header_bytes = 8;
const bytes_per_word = 4;
const pixels_per_word = 8;
const bits_per_pixel = 4;

pub fn tile_empty(img: Renderer.Image, tx: usize, ty: usize) bool {
    const words_per_row = tile_px / pixels_per_word;
    for (0..tile_px) |row| for (0..words_per_row) |k| {
        if (img.texels[(ty * tile_px + row) * img.w + tx * words_per_row + k] != 0) return false;
    };
    return true;
}

pub fn pixel(x: usize, y: usize) u8 {
    const offset = header_bytes + (y * sheet_w_texels + x / pixels_per_word) * bytes_per_word;
    const word = std.mem.readInt(u32, sheet_blob[offset..][0..4], .little);
    return @intCast(word >> @intCast(x % pixels_per_word * bits_per_pixel) & 0xf);
}
