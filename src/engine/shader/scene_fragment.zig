//! scene pass fragment shader: the surface data of each art pixel into the gbuf

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const anim = @import("engine:shader/anim.zig");
const fetch = @import("engine:shader/fetch.zig");
const gbuf = @import("engine:shader/gbuf.zig");
const sprite = @import("engine:shader/sprite.zig");
const push = @import("engine:shader/push.zig");

const map = @extern(*addrspace(.constant) fetch.Image(u32), .{
    .name = "map",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_map } },
});
const material = @extern(*addrspace(.constant) fetch.Image(u32), .{
    .name = "material",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_material } },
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

// one art pixel as a word: palette index, layout.Material, flags
const Texel = packed struct(u32) {
    index: u4 = 0,
    material: u16 = 0,
    glow: bool = false,
    shimmer: bool = false,
    _: u10 = 0,
};

fn texel_word(index: u32, mat: u32, glow: u32, shimmer: u32) u32 {
    return layout.put(Texel, "index", index) | layout.put(Texel, "material", mat) |
        layout.put(Texel, "glow", glow) | layout.put(Texel, "shimmer", shimmer);
}

fn sheet_material(x: u32, y: u32) u32 {
    const bits = @bitSizeOf(layout.Material);
    const t = fetch.texel(u32, material, .{ @bitCast(x / layout.material_px), @bitCast(y) })[0];
    return t >> @intCast(x % layout.material_px * bits) & (1 << bits) - 1;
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
    const cells = fetch.texel(u32, map, .{ @bitCast(tx), @bitCast(ty) });
    const over = cell_texel(cells[1], tx, ty, ux % layout.tile_px, uy % layout.tile_px);
    if (layout.get(Texel, "index", over) != 0) return over;
    return cell_texel(cells[0], tx, ty, ux % layout.tile_px, uy % layout.tile_px);
}

// moving sparkles on shimmering texels, decided per art pixel center so they step with the art
fn sparkled(word: u32, center: @Vector(2, f32)) u32 {
    if (layout.get(Texel, "shimmer", word) == 0) return word;
    const t = @as(f32, @floatFromInt(push.pc.time)) / layout.ticks_per_second;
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
        layout.get(layout.Flags, "glow", push.pc.flags) >> @intCast(index) & 1 != 0;
    return gbuf.put("index", index) |
        gbuf.put("normal", layout.get(layout.Material, "normal", mat)) |
        gbuf.put("height", layout.get(layout.Material, "height", mat)) |
        gbuf.put("emissive", @intFromBool(glows)) |
        gbuf.put("lit", @intFromBool(layout.get(layout.Quad, "unlit", quad) == 0));
}

export fn main() callconv(.{ .spirv_fragment = .{} }) void {
    const quad = sprite.quad_in.*;
    const org = sprite.org_in.*;
    const is_map = layout.get(layout.Quad, "is_map", quad) != 0;
    var p = sprite.uv_in.*;
    if (is_map) p += @Vector(2, f32){ push.pc.cam[0], push.pc.cam[1] };
    const base: @Vector(2, f32) = if (is_map) .{ 0, 0 } else sprite.origin_in.*;

    // the art pixel the screen pixel center lies in owns the surface data
    const nx: i32 = @intFromFloat(@floor(p[0]));
    const ny: i32 = @intFromFloat(@floor(p[1]));
    const near = tinted(texel(nx, ny, is_map, org, quad, base), tint_in.*);

    // FIXME perf: coverage is only 0 or 1, yet transparent fragments run the full encode, the
    //   material fetch (sheet_material above, fetched before the index is known) and surface_bits
    //   only to be multiplied by 0, and the blend reads and writes 8 B a fragment; discard works
    //   now: `asm volatile ("OpDemoteToHelperInvocation")` inside an if compiles
    //   (probe/shader/demote, -mcpu vulkan_v1_2+demote_to_helper_invocation emits the capability
    //   and the extension, spirv 1.6 under our vulkan 1.3 api); @ctz is not implemented for spirv
    //   fix: fetch the index first; at index 0 demote and return; then the material; the pipeline's
    //   blend goes to .none (Renderer.zig FIXME); tool/shader.zig cpu_model gains
    //   .demote_to_helper_invocation, Base.zig enables vk13 shaderDemoteToHelperInvocation; the
    //   validation layer checks the module in debug (no local spirv-val); update kb/zig-spirv.txt
    //   (its "no discard" line is wrong now)
    //   gain: transparent fragments do no rop and fetch work, opaque ones write 4 B instead of
    //   reading and writing 16; the scene pass stamp at stress 8 layers (the scene pass is ~2 of
    //   the 3.27 ms there)
    const coverage: f32 = if (layout.get(Texel, "index", near) != 0) 1.0 else 0.0;
    // flat sprites lie on the ground: lit like it. the map stands as high as its terrain
    // (plateau tops and cliffs)
    const flat = layout.get(layout.Quad, "flat", quad) != 0;
    const elevation = layout.get(layout.Material, "elevation", layout.get(Texel, "material", near));
    var lift: u32 = 0;
    if (is_map) lift = elevation;
    if (!is_map and !flat) lift = sprite.lift(ny, quad);
    const bits = surface_bits(near, quad) | gbuf.put("ground", @intFromBool(is_map or flat));
    const n: @Vector(2, f32) = .{ @floatFromInt(nx), @floatFromInt(ny) };
    const status = tint_in.* >> layout.status_shift & 7;
    gbuf_out.* = gbuf.encode(bits, base, n, lift, status, coverage, std.spirv.frag_coord);
}
