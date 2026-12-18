//! the material buffer the scene pass writes and the light pass reads, and its screen mapping

// the material buffer written by the scene pass and read by the light pass, rgba16 unorm: r: the
// surface bits below, g: `Place`, b: the status tint (Cell.tint). a pixel is covered when its index
// is not 0 (the scene pass blends with alpha 0 or 1, the clear is 0). the light pass rebuilds the
// art pixel center from the screen position and the quad's grid offset; the offset is floored to
// 1/16 art px and the screen point pushed `slack` forward, so a screen pixel lands in its art pixel
// or the next one, never the one before (float noise between the passes included): `back` moves it
// back (the scene pass maps the screen pixel to the world like the light pass does)
const layout = @import("engine:shader/layout.zig");
const push = @import("engine:shader/push.zig");

pub const Bits = packed struct(u16) {
    index: u4 = 0,
    normal: u5 = 0,
    height: u2 = 0,
    emissive: bool = false,
    lit: bool = false,
    // the map or a flat sprite: lies on the terrain, never part of a standing caster
    ground: bool = false,
    back_x: u1 = 0,
    back_y: u1 = 0,
};

// lift: art px rows from the quad's bottom (0 for the map: the light pass knows how high
// above its feet a pixel stands); x, y: the quad's art pixel grid offset in 1/16 art px
pub const Place = packed struct(u16) {
    lift: u7,
    x: u4,
    y: u4,
    unused: u1 = 0,
};

const unorm16 = 65535.0;
const offset_steps = 16.0;
const slack = 1.0 / 64.0;
// sprite rows above that light like the top row (map elevation fits: 7 bits)
const max_rows = (1 << @bitSizeOf(@FieldType(Place, "lift"))) - 1;

// world art px of screen point sx, sy
pub fn world_at(sx: f32, sy: f32) @Vector(2, f32) {
    return .{
        push.pc.cam[0] + (sx - push.pc.viewport_x) / push.pc.scale,
        push.pc.cam[1] + (sy - push.pc.viewport_y) / push.pc.scale,
    };
}

// `grid` is the quad's world position (only its fraction is kept), `n` the art pixel of the
// quad the screen point `fc` shows
pub fn encode(
    bits: u32,
    grid: @Vector(2, f32),
    n: @Vector(2, f32),
    lift: u32,
    tint: u32,
    coverage: f32,
    fc: @Vector(4, f32),
) @Vector(4, f32) {
    const at = world_at(fc[0], fc[1]);
    const x = axis(grid[0], n[0], at[0]);
    const y = axis(grid[1], n[1], at[1]);
    const r: f32 = @floatFromInt(bits | put("back_x", x[1]) | put("back_y", y[1]));
    const rows = @min(lift, max_rows);
    const place = layout.put(
        Place,
        "lift",
        rows,
    ) | layout.put(Place, "x", x[0]) | layout.put(Place, "y", y[0]);
    const g: f32 = @floatFromInt(place);
    // FIXME perf: the gbuf grew from rg16 to rgba16 (commit b7e48c31, 2026-12-08) only to carry the
    //   3 bit status tint in b; the light pass uses it only for tinted(tint, drawn), a ubo read on
    //   every pixel even at tint 0
    //   fix: apply the status remap in the scene pass (the lights ubo is bound to fragment shaders
    //   already; emissive from the index before the remap, as now), drop tint_of and tinted() from
    //   the light pass; then 31 bits remain (Bits 16, Place 15): R32_UINT written as uint once the
    //   blend is gone (Renderer.zig .premultiplied FIXME), no unorm round trip in word();
    //   supersedes the bit budget in the Resources.zig gbuf_format FIXME
    //   gain: half the gbuf traffic in both passes and the march (kb/perf.txt precedent: rg16 took
    //   light_fx 0.12-0.14 -> 0.09-0.11 ms); same pixels, goldens identical
    const b: f32 = @floatFromInt(tint);
    return @Vector(4, f32){ r / unorm16, g / unorm16, b / unorm16, 1.0 } *
        @as(@Vector(4, f32), @splat(coverage));
}

// one axis: the floored grid offset in steps and whether the light pass steps back
fn axis(grid: f32, n: f32, at: f32) [2]u32 {
    const whole = @floor(grid);
    const steps = @floor((grid - whole) * offset_steps);
    return .{ @intFromFloat(steps), @intFromBool(seen(at, steps) > whole + n) };
}

// the art pixel the light pass places world coordinate `at` in, before `back`
fn seen(at: f32, steps: f32) f32 {
    return @floor(at - steps / offset_steps + slack);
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

// art px rows above the quad's bottom edge, 0 for the map
pub fn lift_of(texel: @Vector(4, f32)) f32 {
    return @floatFromInt(layout.get(Place, "lift", word(texel[1])));
}

// center of the art pixel under world point `at` (a screen pixel center in world art px)
pub fn center_of(texel: @Vector(4, f32), at: @Vector(2, f32)) @Vector(2, f32) {
    const place = word(texel[1]);
    const bits = bits_of(texel);
    const sx: f32 = @floatFromInt(layout.get(Place, "x", place));
    const sy: f32 = @floatFromInt(layout.get(Place, "y", place));
    const bx: f32 = @floatFromInt(get("back_x", bits));
    const by: f32 = @floatFromInt(get("back_y", bits));
    return .{
        seen(at[0], sx) - bx + sx / offset_steps + 0.5,
        seen(at[1], sy) - by + sy / offset_steps + 0.5,
    };
}

pub fn get(comptime name: []const u8, bits: u32) u32 {
    return layout.get(Bits, name, bits);
}

pub fn put(comptime name: []const u8, v: u32) u32 {
    return layout.put(Bits, name, v);
}
