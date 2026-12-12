//! scene pass fragment shader: the surface data of each art pixel into the gbuf

const std = @import("std");
const layout = @import("layout.zig");
const anim = @import("anim.zig");
const fetch = @import("fetch.zig");
const gbuf = @import("gbuf.zig");
const sprite = @import("sprite.zig");
const push = @import("push.zig");

const map = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "map",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_map } },
});
const material = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "material",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_material } },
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
const tint_in = @extern(*addrspace(.input) u32, .{
    .name = "tint",
    .decoration = .{ .flat = 4 },
});
const gbuf_out = @extern(*addrspace(.output) @Vector(4, f32), .{
    .name = "gbuf",
    .decoration = .{ .location = 0 },
});

const sparkle_index = 15;
const ticks_per_second = 60.0;

// FIXME: the material word (normal 5 bits, height 2, elevation from bit 7) is hand shifted here
// (mat & 31, mat >> 5 & 3, elevation_shift) and in tools/sheet.zig (its own height_shift,
// elevation_shift): one packed Material in layout.zig both read; the status tint's `>> 4`
// in main restates scene_vertex.status_shift
// one art pixel as a word: palette index, material (normal | height << 5 | elevation << 7),
// flags
const Texel = packed struct(u32) {
    index: u4 = 0,
    material: u16 = 0,
    glow: bool = false,
    shimmer: bool = false,
    _: u10 = 0,
};
const elevation_shift = 7;

fn texel_word(index: u32, mat: u32, glow: u32, shimmer: u32) u32 {
    return layout.put(Texel, "index", index) | layout.put(Texel, "material", mat) |
        layout.put(Texel, "glow", glow) | layout.put(Texel, "shimmer", shimmer);
}

fn sheet_material(x: u32, y: u32) u32 {
    const t = fetch.texel(material, .{ @bitCast(x >> 1), @bitCast(y) })[0];
    return t >> @intCast((x & 1) * 16) & 0xffff;
}

fn sprite_texel(x: i32, y: i32, org: u32, quad: u32, base: @Vector(2, f32)) u32 {
    const at = sprite.sheet_pos(x, y, org, quad, base);
    if (at == sprite.outside) return 0;
    const px = at & 0xffff;
    const py = at >> 16;
    const menu = layout.get(layout.Quad, "menu", quad) != 0;
    const mat: u32 = if (menu) 0 else sheet_material(px, py);
    return texel_word(
        sprite.quad_index(quad, px, py),
        mat,
        layout.get(layout.Quad, "glow", quad),
        0,
    );
}

fn cell_texel(cell: u32, tx: u32, ty: u32, lx: u32, ly: u32) u32 {
    if (layout.get(layout.Cell, "present", cell) == 0) return 0;
    const o = anim.origin(cell, 1, 1, push.pc.time, tx + ty);
    const px = (o & 0xffff) + lx;
    const py = (o >> 16) + ly;
    return texel_word(
        sprite.sheet_index(px, py),
        sheet_material(px, py),
        layout.get(layout.Cell, "glow", cell),
        layout.get(layout.Cell, "shimmer", cell),
    );
}

// overlay over ground at a world pixel
fn map_texel(x: i32, y: i32) u32 {
    const w: i32 = @bitCast(push.pc.map_size[0] * layout.tile_px);
    const h: i32 = @bitCast(push.pc.map_size[1] * layout.tile_px);
    if (x < 0 or y < 0 or x >= w or y >= h) return 0;
    const ux: u32 = @bitCast(x);
    const uy: u32 = @bitCast(y);
    const tx = ux / layout.tile_px;
    const ty = uy / layout.tile_px;
    const cells = fetch.texel(map, .{ @bitCast(tx), @bitCast(ty) });
    const over = cell_texel(cells[1], tx, ty, ux % layout.tile_px, uy % layout.tile_px);
    if (layout.get(Texel, "index", over) != 0) return over;
    return cell_texel(cells[0], tx, ty, ux % layout.tile_px, uy % layout.tile_px);
}

// moving sparkles on shimmering texels, decided per art pixel center so they step with the art
fn sparkled(word: u32, center: @Vector(2, f32)) u32 {
    if (layout.get(Texel, "shimmer", word) == 0) return word;
    const t = @as(f32, @floatFromInt(push.pc.time)) / ticks_per_second;
    const a = @sin(center[0] * 0.9 + center[1] * 0.35 + t * 2.0);
    const b = @sin(center[1] * 1.3 - t * 1.5 + @sin(center[0] * 0.21) * 2.0);
    if (a * b < 0.9) return word;
    return (word & ~layout.put(Texel, "index", 15)) | layout.put(Texel, "index", sparkle_index);
}

fn texel(x: i32, y: i32, is_map: bool, org: u32, quad: u32, base: @Vector(2, f32)) u32 {
    const word = if (is_map) map_texel(x, y) else sprite_texel(x, y, org, quad, base);
    const center = base + @Vector(2, f32){
        @as(f32, @floatFromInt(x)) + 0.5,
        @as(f32, @floatFromInt(y)) + 0.5,
    };
    return sparkled(word, center);
}

fn tinted(word: u32, tint_bits: u32) u32 {
    const tint = tint_bits & 15;
    if (tint == 0 or layout.get(Texel, "index", word) == 0) return word;
    return (word & ~layout.put(Texel, "index", 15)) | layout.put(Texel, "index", tint);
}

fn surface_bits(word: u32, quad: u32) u32 {
    const index = layout.get(Texel, "index", word);
    const mat = layout.get(Texel, "material", word);
    const glows = layout.get(Texel, "glow", word) != 0 and
        (push.pc.flags >> layout.glow_mask_shift >> @intCast(index)) & 1 != 0;
    return gbuf.put("index", index) | gbuf.put("normal", mat & 31) |
        gbuf.put("height", mat >> 5 & 3) | gbuf.put("emissive", @intFromBool(glows)) |
        gbuf.put("lit", @intFromBool(layout.get(layout.Quad, "unlit", quad) == 0));
}

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const quad = quad_in.*;
    const org = org_in.*;
    const is_map = layout.get(layout.Quad, "is_map", quad) != 0;
    var p = uv_in.*;
    if (is_map) p += @Vector(2, f32){ push.pc.cam[0], push.pc.cam[1] };
    const base: @Vector(2, f32) = if (is_map) .{ 0, 0 } else origin_in.*;

    // the art pixel the screen pixel center lies in owns the surface data
    const nx: i32 = @intFromFloat(@floor(p[0]));
    const ny: i32 = @intFromFloat(@floor(p[1]));
    const near = tinted(texel(nx, ny, is_map, org, quad, base), tint_in.*);

    const coverage: f32 = if (layout.get(Texel, "index", near) != 0) 1.0 else 0.0;
    // flat sprites lie on the ground: lit like it. the map stands as high as its terrain
    // (plateau tops and cliffs)
    const flat = layout.get(layout.Quad, "flat", quad) != 0;
    const elevation = layout.get(Texel, "material", near) >> elevation_shift;
    var lift: u32 = 0;
    if (is_map) lift = elevation;
    if (!is_map and !flat) lift = sprite.lift(ny, quad);
    const bits = surface_bits(near, quad) | gbuf.put("ground", @intFromBool(is_map or flat));
    const n: @Vector(2, f32) = .{ @floatFromInt(nx), @floatFromInt(ny) };
    const status = tint_in.* >> 4 & 7;
    gbuf_out.* = gbuf.encode(bits, base, n, lift, status, coverage, std.spirv.frag_coord);
}
