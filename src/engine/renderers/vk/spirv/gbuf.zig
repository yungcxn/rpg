// the material buffer written by the scene pass and read by the light pass, rgba16 unorm:
// r: the surface bits below, g: the art pixel grid offset of its quad (x | y << 8, 1/256
// art px; 0 for the map), b: lift, art px rows from the quad's bottom (0 for the map, so
// the light pass knows how high above its feet a pixel stands), a: coverage (0 or 1, also
// the write mask). the light pass rebuilds the art pixel center from the screen position.
const L = @import("layout.zig");

pub const Bits = packed struct(u16) {
    index: L.Index = 0,
    normal: u5 = 0,
    height: u2 = 0,
    emissive: bool = false,
    lit: bool = false,
    // the map or a flat sprite: lies on the terrain, never part of a standing caster
    ground: bool = false,
    _: @Int(.unsigned, 6 - L.index_bits) = 0,
};

const unorm16 = 65535.0;
const offset_steps = 256.0;

// `grid` is the quad's world position, only its fraction is kept
pub fn encode(bits: u32, grid: @Vector(2, f32), lift: u32, coverage: f32) @Vector(4, f32) {
    const fx = @floor((grid[0] - @floor(grid[0])) * offset_steps);
    const fy = @floor((grid[1] - @floor(grid[1])) * offset_steps);
    const r: f32 = @floatFromInt(bits);
    const g = fx + fy * offset_steps;
    const b: f32 = @floatFromInt(lift);
    return @Vector(4, f32){ r / unorm16, g / unorm16, b / unorm16, 1.0 } *
        @as(@Vector(4, f32), @splat(coverage));
}

fn word(v: f32) u32 {
    return @intFromFloat(@round(v * unorm16));
}

pub fn bits_of(texel: @Vector(4, f32)) u32 {
    return word(texel[0]);
}

// art px rows above the quad's bottom edge, 0 for the map
pub fn lift_of(texel: @Vector(4, f32)) f32 {
    return @floatFromInt(word(texel[2]));
}

// center of the art pixel under world point `at` (a screen pixel center in world art px)
pub fn center_of(texel: @Vector(4, f32), at: @Vector(2, f32)) @Vector(2, f32) {
    const g = word(texel[1]);
    const f: @Vector(2, f32) = .{
        @as(f32, @floatFromInt(g & 255)) / offset_steps,
        @as(f32, @floatFromInt(g >> 8 & 255)) / offset_steps,
    };
    return .{ @floor(at[0] - f[0]) + f[0] + 0.5, @floor(at[1] - f[1]) + f[1] + 0.5 };
}

pub fn get(comptime name: []const u8, bits: u32) u32 {
    return L.get(Bits, name, bits);
}

pub fn put(comptime name: []const u8, v: u32) u32 {
    return L.put(Bits, name, v);
}
