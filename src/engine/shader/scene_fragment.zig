//! scene pass fragment shader: the surface data of each art pixel into the gbuf

const layout = @import("engine:shader/layout.zig");
const anim = @import("engine:shader/anim.zig");
const fetch = @import("engine:shader/fetch.zig");
const gbuf = @import("engine:shader/gbuf.zig");
const lights = @import("engine:shader/lights.zig");
const sprite = @import("engine:shader/sprite.zig");
const push = @import("engine:shader/push.zig");
const dither = @import("engine:shader/dither.zig");
const water = @import("engine:shader/water.zig");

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
const gbuf_out = @extern(*addrspace(.output) u32, .{
    .name = "gbuf",
    .decoration = .{ .location = 0 },
});

const foam_index = 15;

// one art pixel as a word: palette index, layout.Material, flags
const Texel = packed struct(u32) {
    index: u4 = 0,
    material: u16 = 0,
    glow: bool = false,
    shimmer: bool = false,
    /// a map's px: water, its foam too
    wet: bool = false,
    _: u9 = 0,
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
    const index = sprite.sheet_index(px, py);
    if (index == 0) return 0;
    return texel_word(
        index,
        sheet_material(px, py),
        layout.get(layout.Quad, "glow", quad),
        0,
    );
}

// rock stands on its cliff's foot, `tiles` under its own tile (cell.lifted); ground stays ground
fn raised(packed_material: u32, tiles: u32) u32 {
    const elevation = layout.get(layout.Material, "elevation", packed_material);
    if (elevation == 0) return packed_material;
    return packed_material + layout.put(layout.Material, "elevation", tiles * layout.tile_px);
}

fn cell_texel(cell: u32, tx: u32, ty: u32, lx: u32, ly: u32) u32 {
    if (layout.get(layout.Cell, "present", cell) == 0) return 0;
    const o = anim.origin(cell, 1, 1, push.pc.time, layout.map_phase(cell, tx, ty)) +
        layout.page_origin(layout.Cell, "tint", cell);
    const px = (o & 0xffff) + lx;
    const py = (o >> 16) + ly;
    return texel_word(
        sprite.sheet_index(px, py),
        raised(sheet_material(px, py), layout.get(layout.Cell, "ticks", cell)),
        layout.get(layout.Cell, "glow", cell),
        layout.get(layout.Cell, "shimmer", cell),
    );
}

/// what is asked of a px of the map: all it shows, or its `wet` alone
const Asked = enum { shown, wet };

// overlay over ground at a world pixel
fn map_texel(comptime asked: Asked, x: i32, y: i32) u32 {
    const w: i32 = @bitCast((push.pc.map_size & 0xffff) * layout.tile_px);
    const h: i32 = @bitCast((push.pc.map_size >> 16) * layout.tile_px);
    if (x < 0 or y < 0 or x >= w or y >= h) return 0;
    const ux: u32 = @bitCast(x);
    const uy: u32 = @bitCast(y);
    const tx = ux / layout.tile_px;
    const ty = uy / layout.tile_px;
    const cells = fetch.texel(u32, map, .{ @bitCast(tx), @bitCast(ty) });
    var word = cell_texel(cells[1], tx, ty, ux % layout.tile_px, uy % layout.tile_px);
    const is_open = layout.get(Texel, "index", word) == 0;
    if (is_open) {
        word = cell_texel(cells[0], tx, ty, ux % layout.tile_px, uy % layout.tile_px);
    }
    if (layout.get(Texel, "shimmer", word) != 0) {
        const is_whole = layout.get(layout.Cell, "present", cells[1]) == 0;
        const index = layout.get(Texel, "index", word);
        if (asked == .wet and water.is_drawn(index)) return layout.put(Texel, "wet", 1);
        const drawn = water.still(index, if (is_whole) cells[1] else 0, ux, uy);
        word = (word & ~layout.put(Texel, "index", 15)) | layout.put(Texel, "index", drawn);
    }
    if (layout.get(layout.Cell, "sway", cells[0]) != 0) {
        return flooded(asked, word, water.corners_at(x, y), x, y);
    }
    const stays_dry = layout.get(layout.Cell, "sway", cells[1]) != 0 and
        layout.get(layout.Cell, "present", cells[1]) != 0;
    if (!stays_dry or !is_open) return word;
    const is_west = ux % layout.tile_px < layout.tile_px / 2;
    const beside: i32 = if (is_west) -layout.tile_px else layout.tile_px;
    return flooded(asked, word, water.corners_at(x + beside, y), x, y);
}

// the tide over a texel of the map, `corners` its ground's
fn flooded(comptime asked: Asked, word: u32, corners: u32, x: i32, y: i32) u32 {
    const index = layout.get(Texel, "index", word);
    const is_creek = layout.get(Texel, "shimmer", word) != 0;
    const shown = water.over(index, is_creek, corners, @bitCast(x), @bitCast(y));
    if (asked == .wet) return layout.put(Texel, "wet", shown / water.under);
    if (shown % water.under == index) return word;
    return layout.put(Texel, "index", shown % water.under);
}

// is this px of a flat piece of the land under water: a stone's top stands out longer
fn drowned(word: u32, x: i32, y: i32) bool {
    const above = layout.get(layout.Material, "elevation", layout.get(Texel, "material", word));
    return water.depth_at(x, y) * layout.sunk_px > @as(f32, @floatFromInt(above));
}

fn texel(x: i32, y: i32, is_map: bool, org: u32, quad: u32, base: @Vector(2, f32)) u32 {
    return if (is_map) map_texel(.shown, x, y) else sprite_texel(x, y, org, quad, base);
}

fn tinted(word: u32, tint_bits: u32) u32 {
    const tint = tint_bits & 15;
    if (tint == 0 or layout.get(Texel, "index", word) == 0) return word;
    return (word & ~layout.put(Texel, "index", 15)) | layout.put(Texel, "index", tint);
}

// the texel in the second look where the 4x4 dither of the sprite's own px keeps its `mix`, a
// stiff sprite's in its own look
fn mixed(word: u32, x: i32, y: i32, mix: u32) u32 {
    const column = @as(u32, @bitCast(x)) & 3;
    const row = @as(u32, @bitCast(y)) & 3;
    if (dither.bayer4(column, row) >= mix) return word;
    const own = layout.get(Texel, "index", word);
    const remaps = &lights.buffer.remaps;
    const index = if (mix == layout.mix_stiff) remaps.stiff.get(own) else remaps.mix.get(own);
    return (word & ~layout.put(Texel, "index", 15)) | layout.put(Texel, "index", index);
}

// what stays of a sprite's texel in shade: its darkest px, and the west edge of what is a step over
// them, as dark; `west` the px beside it
fn line_of(word: u32, west: u32) u32 {
    const index = layout.get(Texel, "index", word);
    const down = sprite.darker(index);
    if (index == 0 or down == index) return word;
    const is_dark = sprite.darker(down) == down;
    const west_down = sprite.darker(layout.get(Texel, "index", west));
    if (!is_dark or sprite.darker(west_down) == west_down) return 0;
    return (word & ~layout.put(Texel, "index", 15)) | layout.put(Texel, "index", down);
}

// foam where a sprite stands out of the water, a px wider than it on both sides
fn ringed(word: u32, x: i32, y: i32, org: u32, quad: u32, base: @Vector(2, f32)) u32 {
    const left = sprite_texel(x - 1, y, org, quad, base);
    const right = sprite_texel(x + 1, y, org, quad, base);
    if (layout.get(Texel, "index", word | left | right) == 0) return word;
    return layout.put(Texel, "index", foam_index);
}

// glow from the drawn index, the light pass sees it under the status tint (Cell.tint)
fn surface_bits(word: u32, quad: u32, status: u32) u32 {
    const index = layout.get(Texel, "index", word);
    const mat = layout.get(Texel, "material", word);
    const glows = layout.get(Texel, "glow", word) != 0 and
        layout.get(layout.Flags, "glow", push.pc.flags) >> @intCast(index) & 1 != 0;
    return gbuf.put("index", lights.tinted(status, index)) |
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
    if (is_map) p += layout.art_origin(push.pc.cam);
    const base: @Vector(2, f32) = if (is_map) .{ 0, 0 } else sprite.origin_in.*;

    // fragments are art pixel centers, every quad stands on whole art px
    const nx: i32 = @intFromFloat(@floor(p[0]));
    const ny: i32 = @intFromFloat(@floor(p[1]));
    const fades = tint_in.* >> layout.fades_shift & 1 != 0;
    const mix_bits = (1 << layout.fades_shift - layout.mix_shift) - 1;
    const mix = if (fades) 0 else tint_in.* >> layout.mix_shift & mix_bits;
    var drawn = mixed(texel(nx, ny, is_map, org, quad, base), nx, ny, mix);
    const fade = if (fades) tint_in.* >> layout.status_shift & 7 else 0;
    if (sprite.faded(tint_in.*, quad, nx, ny)) {
        const stays = layout.get(layout.Fade, "stays", fade) != 0;
        if (!stays) drawn = line_of(drawn, sprite_texel(nx - 1, ny, org, quad, base));
    }
    if (sprite.thinned(tint_in.*, quad, nx, ny)) drawn = 0;
    const flat = layout.get(layout.Quad, "flat", quad) != 0;
    const sinks = layout.get(layout.Quad, "sinks", quad) != 0;
    const of_earth = layout.get(layout.Fade, "of_earth", fade) != 0;
    // an empty px has nothing to hide
    if ((sinks or of_earth) and layout.get(Texel, "index", drawn) != 0) {
        const wx = @as(i32, @intFromFloat(base[0])) + nx;
        const wy = @as(i32, @intFromFloat(base[1])) + ny;
        if (sinks and drowned(drawn, wx, wy)) drawn = 0;
        if (of_earth and layout.get(Texel, "wet", map_texel(.wet, wx, wy)) != 0) drawn = 0;
    }
    const dip = layout.get(layout.Quad, "dip", quad);
    if (dip > 0) {
        const up = sprite.lift(ny, quad);
        if (up <= dip) drawn = 0;
        if (up == dip + 1) drawn = ringed(drawn, nx, ny, org, quad, base);
    }
    const near = tinted(drawn, tint_in.*);

    // a sprite's empty pixel leaves the gbuf as it is (no blend: alpha is only 0 or 1); the map
    // writes the clear's 0
    if (layout.get(Texel, "index", near) == 0) {
        if (is_map) gbuf_out.* = 0 else asm volatile ("OpDemoteToHelperInvocation");
        return;
    }
    // flat sprites lie on the ground: lit like it. the map stands as high as its terrain
    // (plateau tops and cliffs)
    const elevation = layout.get(layout.Material, "elevation", layout.get(Texel, "material", near));
    var lift: u32 = 0;
    if (is_map) lift = elevation;
    if (!is_map and !flat) lift = sprite.lift(ny, quad);
    const status = if (fades) 0 else tint_in.* >> layout.status_shift & 7;
    const ground = gbuf.put("ground", @intFromBool(is_map or flat));
    const drawn_in_shade = tint_in.* >> layout.shade_drawn_shift & 1;
    const shade = gbuf.put("shade_drawn", drawn_in_shade);
    gbuf_out.* = gbuf.encode(surface_bits(near, quad, status) | ground | shade, lift);
}
