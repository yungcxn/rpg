//! sprite art shared by the scene and caster fragment shaders: sheet, wind sway and flip

const layout = @import("layout.zig");
const fetch = @import("fetch.zig");
const wind = @import("wind.zig");
const push = @import("push.zig");

pub const sheet = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "sheet",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_sheet } },
});

const menu = @extern(*addrspace(.constant) fetch.Image, .{
    .name = "menu",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_menu } },
});

pub const outside: u32 = 0xffff_ffff;

pub fn sheet_index(x: u32, y: u32) u32 {
    const t = fetch.texel(sheet, .{ @bitCast(x >> 3), @bitCast(y) })[0];
    return t >> @intCast((x & 7) * 4) & 15;
}

// FIXME: quad_index repeats sheet_index's fetch and 4 bit unpack for the menu atlas: pick the
// image, then one unpack
pub fn quad_index(quad: u32, x: u32, y: u32) u32 {
    if (layout.get(layout.Quad, "menu", quad) == 0) return sheet_index(x, y);
    const t = fetch.texel(menu, .{ @bitCast(x >> 3), @bitCast(y) })[0];
    return t >> @intCast((x & 7) * 4) & 15;
}

pub fn gust(wx: f32, wy: f32) f32 {
    const level: f32 = @floatFromInt(push.pc.flags >> layout.gust_shift & layout.gust_levels);
    return wind.gust(push.pc.time, wx, wy) * (1 + level / layout.gust_levels);
}

// whole art pixels a row leans now (0 with wind off)
pub fn lean(g: f32, up: f32, most: i32) i32 {
    if (push.pc.flags & layout.flag_no_wind != 0) return 0;
    return wind.lean(g, up, most);
}

// sheet pixel (x | y << 16) shown at quad pixel x, y after wind and flip, or `outside`
pub fn sheet_pos(x_in: i32, y: i32, org: u32, quad: u32, base: @Vector(2, f32)) u32 {
    const w: i32 = @bitCast(layout.get(layout.Quad, "w_tiles", quad) * layout.tile_px);
    const h: i32 = @bitCast(layout.get(layout.Quad, "h_tiles", quad) * layout.tile_px);
    if (x_in < 0 or y < 0 or x_in >= w or y >= h) return outside;
    var x = x_in;
    if (layout.get(layout.Quad, "sway", quad) != 0) {
        const up = wind.up_of(y, h);
        const most: i32 = if (h >= wind.tall) 2 else 1;
        // per column, so a gust rolls through a tuft instead of moving it in lock step
        x -= lean(gust(base[0] + @as(f32, @floatFromInt(x_in)), base[1]), up, most);
        // a shifted row repeats its edge column instead of opening a gap (dense forest)
        // plain ifs: @max against a constant narrows the type (mistyped OpStore, kb)
        if (x < 0) x = 0;
        if (x >= w) x = w - 1;
    }
    const sx = if (layout.get(layout.Quad, "flip", quad) != 0) w - 1 - x else x;
    const lx: u32 = @bitCast(sx);
    const ly: u32 = @bitCast(y);
    return ((org & 0xffff) + lx) | ((org >> 16) + ly) << 16;
}

// rows from the feet (the quad's bottom edge less `feet_up`) to art pixel row y (the bottom
// row is 1), 0 below the feet
pub fn lift(y: i32, quad: u32) u32 {
    const h_px = layout.get(layout.Quad, "h_tiles", quad) * layout.tile_px;
    const feet_up: u32 = @bitCast(layout.get_int(layout.Quad, "feet_up", quad));
    const h: i32 = @bitCast(h_px -% feet_up);
    var out: u32 = 0;
    if (y < h) out = @bitCast(h - y);
    return out;
}
