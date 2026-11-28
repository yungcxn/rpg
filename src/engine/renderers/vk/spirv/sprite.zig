// art of sprite quads, shared by the scene and caster fragment shaders: the sheet, wind sway
// and flip, so both passes see the same pixels.
const L = @import("layout.zig");
const fetch = @import("fetch.zig");
const pc = @import("push.zig").pc;

pub const sheet = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "sheet",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = L.binding_sheet } },
});

const ticks_per_second = 60.0;
// wind: a lean past this tips a row one art pixel
const lean_tip = 0.45;
pub const outside: u32 = 0xffff_ffff;

pub fn sheet_index(x: u32, y: u32) u32 {
    const t = fetch.texel(sheet, .{ @bitCast(x >> 3), @bitCast(y) })[0];
    return t >> @intCast((x & 7) * 4) & 15;
}

// wind strength -1..1 at a world spot: gusts roll across the map
pub fn gust(wx: f32, wy: f32) f32 {
    const t = @as(f32, @floatFromInt(pc.time)) / ticks_per_second;
    return @sin(t * 1.7 - wx * 0.045 - wy * 0.02) * 0.65 + @sin(t * 0.53 + wx * 0.013) * 0.35;
}

// whole art pixels a row leans: `up` is 0 at the base, 1 at the top
pub fn lean(g: f32, up: f32) i32 {
    if (pc.flags & L.flag_no_wind != 0) return 0;
    const l = g * up;
    if (l > lean_tip) return 1;
    if (l < -lean_tip) return -1;
    return 0;
}

// sheet pixel (x | y << 16) shown at quad pixel x, y after wind and flip, or `outside`
pub fn sheet_pos(x_in: i32, y: i32, org: u32, quad: u32, base: @Vector(2, f32)) u32 {
    const w: i32 = @bitCast(L.get(L.Quad, "w_px", quad));
    const h: i32 = @bitCast(L.get(L.Quad, "h_px", quad));
    var x = x_in;
    if (L.get(L.Quad, "sway", quad) != 0) {
        const up = @as(f32, @floatFromInt(h - y)) / @as(f32, @floatFromInt(h));
        x -= lean(gust(base[0], base[1]), up);
    }
    if (x < 0 or y < 0 or x >= w or y >= h) return outside;
    const sx = if (L.get(L.Quad, "flip", quad) != 0) w - 1 - x else x;
    const lx: u32 = @bitCast(sx);
    const ly: u32 = @bitCast(y);
    return ((org & 0xffff) + lx) | ((org >> 16) + ly) << 16;
}

// rows from the quad's bottom edge to art pixel row y (the bottom row is 1)
pub fn lift(y: i32, quad: u32) u32 {
    const h: i32 = @bitCast(L.get(L.Quad, "h_px", quad));
    var out: u32 = 0;
    if (y < h) out = @bitCast(h - y);
    return out;
}
