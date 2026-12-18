//! the material buffer the scene pass writes and the light pass reads, one texel per art px

// rgba16 unorm, one texel per pixel of the art image (layout.art_origin on): r: the surface bits
// below, g: the lift, b: the status tint (Cell.tint). a pixel is covered when its index is not 0
// (the scene pass blends with alpha 0 or 1, the clear is 0)
const layout = @import("engine:shader/layout.zig");

pub const Bits = packed struct(u16) {
    index: u4 = 0,
    normal: u5 = 0,
    height: u2 = 0,
    emissive: bool = false,
    lit: bool = false,
    // the map or a flat sprite: lies on the terrain, never part of a standing caster
    ground: bool = false,
    _: u2 = 0,
};

const unorm16 = 65535.0;
// sprite rows above that light like the top row (map elevation fits)
const max_rows = 127;

// lift: art px rows from the quad's bottom (for the map its elevation: the light pass knows how
// high above its feet a pixel stands)
pub fn encode(bits: u32, lift: u32, tint: u32, coverage: f32) @Vector(4, f32) {
    const r: f32 = @floatFromInt(bits);
    const g: f32 = @floatFromInt(@min(lift, max_rows));
    // FIXME perf: the gbuf grew from rg16 to rgba16 (commit b7e48c31, 2026-12-08) only to carry the
    //   3 bit status tint in b; the light pass uses it only for tinted(tint, drawn), a ubo read on
    //   every pixel even at tint 0
    //   fix: apply the status remap in the scene pass (the lights ubo is bound to fragment shaders
    //   already; emissive from the index before the remap, as now), drop tint_of and tinted() from
    //   the light pass; then 21 bits remain (Bits 14, lift 7): R32_UINT written as uint once the
    //   blend is gone (Renderer.zig .premultiplied FIXME), no unorm round trip in word();
    //   supersedes the bit budget in the Resources.zig gbuf_format FIXME
    //   gain: half the gbuf traffic in both passes and the march (kb/perf.txt precedent: rg16 took
    //   light_fx 0.12-0.14 -> 0.09-0.11 ms); same pixels, goldens identical
    const b: f32 = @floatFromInt(tint);
    return @Vector(4, f32){ r / unorm16, g / unorm16, b / unorm16, 1.0 } *
        @as(@Vector(4, f32), @splat(coverage));
}

fn word(v: f32) u32 {
    return @intFromFloat(@round(v * unorm16));
}

pub fn bits_of(texel: @Vector(4, f32)) u32 {
    return word(texel[0]);
}

// the status tint (Cell.tint) of the sprite the texel shows, 0 none
pub fn tint_of(texel: @Vector(4, f32)) u32 {
    return word(texel[2]);
}

// art px rows above the quad's bottom edge, the elevation for the map
pub fn lift_of(texel: @Vector(4, f32)) f32 {
    return @floatFromInt(word(texel[1]));
}

pub fn get(comptime name: []const u8, bits: u32) u32 {
    return layout.get(Bits, name, bits);
}

pub fn put(comptime name: []const u8, v: u32) u32 {
    return layout.put(Bits, name, v);
}
