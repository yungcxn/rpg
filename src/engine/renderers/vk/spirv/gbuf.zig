// the material buffer written by the scene pass and read by the light pass, rgba16 unorm:
// r: the surface bits below, g, b: world position of the art pixel's center in 1/16 px,
// shifted by `origin` so it stays positive, a: coverage (0 or 1, also the write mask).
const L = @import("layout.zig");

pub const Bits = packed struct(u16) {
    index: u4 = 0,
    normal: u5 = 0,
    height: u2 = 0,
    emissive: bool = false,
    lit: bool = false,
    _: u3 = 0,
};

pub const origin = 1024.0;
pub const subpixels = 16.0;
const unorm16 = 65535.0;

pub fn encode(bits: u32, world_x: f32, world_y: f32, coverage: f32) @Vector(4, f32) {
    const r: f32 = @floatFromInt(bits);
    const g = @round((world_x + origin) * subpixels);
    const b = @round((world_y + origin) * subpixels);
    return @Vector(4, f32){ r / unorm16, g / unorm16, b / unorm16, 1.0 } *
        @as(@Vector(4, f32), @splat(coverage));
}

pub fn bits_of(texel: @Vector(4, f32)) u32 {
    return @intFromFloat(@round(texel[0] * unorm16));
}

pub fn world_of(texel: @Vector(4, f32)) @Vector(2, f32) {
    return .{
        @round(texel[1] * unorm16) / subpixels - origin,
        @round(texel[2] * unorm16) / subpixels - origin,
    };
}

pub fn get(comptime name: []const u8, bits: u32) u32 {
    return L.get(Bits, name, bits);
}

pub fn put(comptime name: []const u8, v: u32) u32 {
    return L.put(Bits, name, v);
}
