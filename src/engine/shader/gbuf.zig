//! the material buffer the scene pass writes and the light pass reads, one texel per art px

// r32 uint, one word per pixel of the art image (layout.art_origin on): the surface bits below,
// the lift above them; the index is after the status tint. a pixel is covered when its index is
// not 0 (the clear is 0)
const layout = @import("engine:shader/layout.zig");

pub const Bits = packed struct(u16) {
    index: u4 = 0,
    normal: u5 = 0,
    height: u2 = 0,
    emissive: bool = false,
    lit: bool = false,
    // the map or a flat sprite: lies on the terrain, never part of a standing caster
    ground: bool = false,
    // under a sprite that turned into shade: no sun gets there (layout.Cell.shimmer)
    shade: bool = false,
    // its colour is the one it has in shade: no shadow and no cloud darkens it once more
    shade_drawn: bool = false,
};

// sprite rows above that light like the top row (map elevation fits)
const max_rows = 127;
const lift_shift = @bitSizeOf(Bits);

// lift: art px rows from the quad's bottom (for the map its elevation: the light pass knows how
// high above its feet a pixel stands)
pub fn encode(bits: u32, lift: u32) u32 {
    // a plain if: @min against a constant narrows the type (mistyped OpStore, kb/zig-spirv.txt)
    var rows = lift;
    if (rows > max_rows) rows = max_rows;
    return bits | rows << lift_shift;
}

pub fn bits_of(word: u32) u32 {
    return word & (1 << lift_shift) - 1;
}

// art px rows above the quad's bottom edge, the elevation for the map
pub fn lift_of(word: u32) f32 {
    return @floatFromInt(word >> lift_shift);
}

pub fn get(comptime name: []const u8, bits: u32) u32 {
    return layout.get(Bits, name, bits);
}

pub fn put(comptime name: []const u8, v: u32) u32 {
    return layout.put(Bits, name, v);
}
