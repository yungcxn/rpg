// scene pass: sharp bilinear color into `albedo` (every art pixel a flat block, only the last
// screen pixel at its border blends), and the art pixel under the screen pixel into `gbuf`
// (palette index, normal, height, emissive, lit, lift, grid offset), shaded by the light pass.
const std = @import("std");
const L = @import("layout.zig");
const anim = @import("anim.zig");
const fetch = @import("fetch.zig");
const gbuf = @import("gbuf.zig");
const pc = @import("push.zig").pc;

const sheet = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "sheet",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_sheet } },
});
const map = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "map",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_map } },
});
const material = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "material",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_material } },
});

const uv_in = @extern(*addrspace(.input) @Vector(2, f32), .{
    .name = "uv",
    .decoration = .{ .location = 0 },
});
const org_in = @extern(*addrspace(.input) u32, .{
    .name = "org",
    .decoration = .{ .flat = 1 },
});
const quad_in = @extern(*addrspace(.input) u32, .{
    .name = "quad",
    .decoration = .{ .flat = 2 },
});
const origin_in = @extern(*addrspace(.input) @Vector(2, f32), .{
    .name = "origin",
    .decoration = .{ .flat = 3 },
});
const albedo_out = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "albedo",
    .decoration = .{ .location = 0 },
});
const gbuf_out = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "gbuf",
    .decoration = .{ .location = 1 },
});

const Rgba = @Vector(4, f32);
const clear: Rgba = .{ 0, 0, 0, 0 };
const sparkle_index = 15;
const ticks_per_second = 60.0;
// wind: a lean past this tips a row one art pixel; map cells sway above this row
const lean_tip = 0.45;
const grass_sway_rows = 8;

// one art pixel as a word: palette index, material byte (normal | height << 5), flags
const Texel = packed struct(u32) {
    index: u4 = 0,
    material: u8 = 0,
    glow: bool = false,
    shimmer: bool = false,
    _: u18 = 0,
};

fn texel_word(index: u32, mat: u32, glow: u32, shimmer: u32) u32 {
    return L.put(Texel, "index", index) | L.put(Texel, "material", mat) |
        L.put(Texel, "glow", glow) | L.put(Texel, "shimmer", shimmer);
}

fn sheet_index(x: u32, y: u32) u32 {
    const t = fetch.texel(sheet, .{ @bitCast(x >> 3), @bitCast(y) })[0];
    return t >> @intCast((x & 7) * 4) & 15;
}

fn sheet_material(x: u32, y: u32) u32 {
    const t = fetch.texel(material, .{ @bitCast(x >> 2), @bitCast(y) })[0];
    return t >> @intCast((x & 3) * 8) & 255;
}

// wind strength -1..1 at a world spot: gusts roll across the map
fn gust(wx: f32, wy: f32) f32 {
    const t = @as(f32, @floatFromInt(pc.time)) / ticks_per_second;
    return @sin(t * 1.7 - wx * 0.045 - wy * 0.02) * 0.65 + @sin(t * 0.53 + wx * 0.013) * 0.35;
}

// whole art pixels a row leans: `up` is 0 at the base, 1 at the top
fn lean(g: f32, up: f32) i32 {
    if (pc.flags & L.flag_no_wind != 0) return 0;
    const l = g * up;
    if (l > lean_tip) return 1;
    if (l < -lean_tip) return -1;
    return 0;
}

fn sprite_texel(x_in: i32, y: i32, org: u32, quad: u32, base: @Vector(2, f32)) u32 {
    const w: i32 = @bitCast(L.get(L.Quad, "w_px", quad));
    const h: i32 = @bitCast(L.get(L.Quad, "h_px", quad));
    var x = x_in;
    if (L.get(L.Quad, "sway", quad) != 0) {
        const up = @as(f32, @floatFromInt(h - y)) / @as(f32, @floatFromInt(h));
        x -= lean(gust(base[0], base[1]), up);
    }
    if (x < 0 or y < 0 or x >= w or y >= h) return 0;
    const sx = if (L.get(L.Quad, "flip", quad) != 0) w - 1 - x else x;
    const lx: u32 = @bitCast(sx);
    const ly: u32 = @bitCast(y);
    const px = (org & 0xffff) + lx;
    const py = (org >> 16) + ly;
    return texel_word(sheet_index(px, py), sheet_material(px, py), L.get(L.Quad, "glow", quad), 0);
}

fn cell_texel(cell: u32, tx: u32, ty: u32, lx_in: u32, ly: u32) u32 {
    if (L.get(L.Cell, "present", cell) == 0) return 0;
    var lx = lx_in;
    if (L.get(L.Cell, "sway", cell) != 0 and ly < grass_sway_rows) {
        const wx: f32 = @floatFromInt(tx * L.tile_px);
        const wy: f32 = @floatFromInt(ty * L.tile_px);
        const up = @as(f32, @floatFromInt(L.tile_px - ly)) / L.tile_px;
        const shift: i32 = lean(gust(wx, wy), up);
        lx = @bitCast(@mod(@as(i32, @bitCast(lx)) - shift, L.tile_px));
    }
    const o = anim.origin(cell, 1, 1, pc.time, tx + ty);
    const px = (o & 0xffff) + lx;
    const py = (o >> 16) + ly;
    return texel_word(
        sheet_index(px, py),
        sheet_material(px, py),
        L.get(L.Cell, "glow", cell),
        L.get(L.Cell, "shimmer", cell),
    );
}

// overlay over ground at a world pixel
fn map_texel(x: i32, y: i32) u32 {
    const w: i32 = @bitCast(pc.map_size[0] * L.tile_px);
    const h: i32 = @bitCast(pc.map_size[1] * L.tile_px);
    if (x < 0 or y < 0 or x >= w or y >= h) return 0;
    const ux: u32 = @bitCast(x);
    const uy: u32 = @bitCast(y);
    const tx = ux / L.tile_px;
    const ty = uy / L.tile_px;
    const cells = fetch.texel(map, .{ @bitCast(tx), @bitCast(ty) });
    const over = cell_texel(cells[1], tx, ty, ux % L.tile_px, uy % L.tile_px);
    if (L.get(Texel, "index", over) != 0) return over;
    return cell_texel(cells[0], tx, ty, ux % L.tile_px, uy % L.tile_px);
}

// moving sparkles on shimmering texels, decided per art pixel center so they step with the art
fn sparkled(word: u32, center: @Vector(2, f32)) u32 {
    if (L.get(Texel, "shimmer", word) == 0) return word;
    const t = @as(f32, @floatFromInt(pc.time)) / ticks_per_second;
    const a = @sin(center[0] * 0.9 + center[1] * 0.35 + t * 2.0);
    const b = @sin(center[1] * 1.3 - t * 1.5 + @sin(center[0] * 0.21) * 2.0);
    if (a * b < 0.9) return word;
    return (word & ~L.put(Texel, "index", 15)) | L.put(Texel, "index", sparkle_index);
}

fn texel(x: i32, y: i32, is_map: bool, org: u32, quad: u32, base: @Vector(2, f32)) u32 {
    const word = if (is_map) map_texel(x, y) else sprite_texel(x, y, org, quad, base);
    const center = base + @Vector(2, f32){
        @as(f32, @floatFromInt(x)) + 0.5,
        @as(f32, @floatFromInt(y)) + 0.5,
    };
    return sparkled(word, center);
}

// premultiplied color of a texel word, index 0 is clear
fn color(word: u32) Rgba {
    const i = L.get(Texel, "index", word);
    if (i == 0) return clear;
    const c = pc.palette[i];
    return .{
        @as(f32, @floatFromInt(c >> 16 & 255)) / 255.0,
        @as(f32, @floatFromInt(c >> 8 & 255)) / 255.0,
        @as(f32, @floatFromInt(c & 255)) / 255.0,
        1.0,
    };
}

// moves the blend into one screen pixel around the texel border
fn sharpen(f: f32) f32 {
    return std.math.clamp((f - 0.5) * pc.scale + 0.5, 0.0, 1.0);
}

fn surface_bits(word: u32, quad: u32) u32 {
    const index = L.get(Texel, "index", word);
    const mat = L.get(Texel, "material", word);
    const glows = L.get(Texel, "glow", word) != 0 and
        (pc.flags >> L.glow_mask_shift >> @intCast(index)) & 1 != 0;
    return gbuf.put("index", index) | gbuf.put("normal", mat & 31) |
        gbuf.put("height", mat >> 5 & 3) | gbuf.put("emissive", @intFromBool(glows)) |
        gbuf.put("lit", @intFromBool(L.get(L.Quad, "screen", quad) == 0));
}

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const quad = quad_in.*;
    const org = org_in.*;
    const is_map = L.get(L.Quad, "is_map", quad) != 0;
    var p = uv_in.*;
    if (is_map) p += @Vector(2, f32){ pc.cam[0], pc.cam[1] };
    const base: @Vector(2, f32) = if (is_map) .{ 0, 0 } else origin_in.*;

    const tx = p[0] - 0.5;
    const ty = p[1] - 0.5;
    const fx0 = @floor(tx);
    const fy0 = @floor(ty);
    const fx = sharpen(tx - fx0);
    const fy = sharpen(ty - fy0);
    const x: i32 = @intFromFloat(fx0);
    const y: i32 = @intFromFloat(fy0);

    // the art pixel the screen pixel center lies in owns the surface data
    const nx: i32 = @intFromFloat(@floor(p[0]));
    const ny: i32 = @intFromFloat(@floor(p[1]));
    const near = texel(nx, ny, is_map, org, quad, base);

    if (pc.flags & L.flag_palette_lock != 0) {
        // palette lock keeps pixels crisp, a blended edge would leave the palette
        albedo_out.* = color(near);
    } else {
        const c00 = color(texel(x, y, is_map, org, quad, base));
        const c10 = color(texel(x + 1, y, is_map, org, quad, base));
        const c01 = color(texel(x, y + 1, is_map, org, quad, base));
        const c11 = color(texel(x + 1, y + 1, is_map, org, quad, base));
        const top = c00 + (c10 - c00) * @as(Rgba, @splat(fx));
        const bottom = c01 + (c11 - c01) * @as(Rgba, @splat(fx));
        albedo_out.* = top + (bottom - top) * @as(Rgba, @splat(fy));
    }
    const coverage: f32 = if (L.get(Texel, "index", near) != 0) 1.0 else 0.0;
    const h: i32 = @bitCast(L.get(L.Quad, "h_px", quad));
    var lift: u32 = 0;
    if (!is_map and ny < h) lift = @bitCast(h - ny);
    gbuf_out.* = gbuf.encode(surface_bits(near, quad), base, lift, coverage);
}
