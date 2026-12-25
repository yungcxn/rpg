//! sprite art shared by the scene and shadow shaders: quad corners and words, sheet, sway, flip

const layout = @import("engine:shader/layout.zig");
const anim = @import("engine:shader/anim.zig");
const fetch = @import("engine:shader/fetch.zig");
const wind = @import("engine:shader/wind.zig");
const push = @import("engine:shader/push.zig");
const dither = @import("engine:shader/dither.zig");

pub const sheet = @extern(*addrspace(.constant) fetch.Image(u32), .{
    .name = "sheet",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_sheet } },
});

const place_in = @extern(*addrspace(.input) @Vector(2, f32), .{
    .name = "place",
    .decoration = .{ .location = layout.location_place },
});
const words_in = @extern(*addrspace(.input) @Vector(2, u32), .{
    .name = "words",
    .decoration = .{ .location = layout.location_words },
});

/// the sprite of this instance; the map's, instance 0, holds nothing
pub fn given() layout.Sprite {
    const place = place_in.*;
    const words = words_in.*;
    return .{ .x = place[0], .y = place[1], .cell = words[0], .size = words[1] };
}

// what both vertex shaders hand their fragment shaders; location 4 is each pass's own
pub const uv_out = @extern(*addrspace(.output) @Vector(2, f32), .{
    .name = "uv",
    .decoration = .{ .location = 0 },
});
pub const org_out = @extern(*addrspace(.output) u32, .{
    .name = "org",
    .decoration = .{ .location = 1 },
});
pub const quad_out = @extern(*addrspace(.output) u32, .{
    .name = "quad",
    .decoration = .{ .location = 2 },
});
// world position of the quad's top left art pixel corner (0 for the map), exact per quad
pub const origin_out = @extern(*addrspace(.output) @Vector(2, f32), .{
    .name = "origin",
    .decoration = .{ .location = 3 },
});
pub const uv_in = @extern(*addrspace(.input) @Vector(2, f32), .{
    .name = "uv",
    .decoration = .{ .location = 0 },
});
pub const org_in = @extern(*addrspace(.input) u32, .{
    .name = "org",
    .decoration = .{ .flat = 1 },
});
pub const quad_in = @extern(*addrspace(.input) u32, .{
    .name = "quad",
    .decoration = .{ .flat = 2 },
});
pub const origin_in = @extern(*addrspace(.input) @Vector(2, f32), .{
    .name = "origin",
    .decoration = .{ .flat = 3 },
});

const menu = @extern(*addrspace(.constant) fetch.Image(u32), .{
    .name = "menu",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_menu } },
});

pub const outside: u32 = 0xffff_ffff;

/// this vertex's corner of a quad drawn as two triangles: 0 or 1 on each axis
pub fn corner(vertex: u32) @Vector(2, f32) {
    return .{
        @floatFromInt(@intFromBool(vertex == 1 or vertex == 4 or vertex == 5)),
        @floatFromInt(@intFromBool(vertex == 2 or vertex == 3 or vertex == 5)),
    };
}

/// where a sprite's top left is drawn: on whole art px
pub fn at(s: layout.Sprite) @Vector(2, f32) {
    return .{ @floor(s.x), @floor(s.y) };
}

/// a sprite's size in tiles and px, the px drawn of it from its top left on (a buried one's end at
/// its feet) and its animation phase (by where it stands)
pub const Shape = struct {
    w: u32,
    h: u32,
    px: @Vector(2, f32),
    drawn: @Vector(2, f32),
    phase: u32,
};

pub fn shape(s: layout.Sprite) Shape {
    const w = layout.get(layout.Size, "w", s.size);
    const h = layout.get(layout.Size, "h", s.size);
    const still = layout.get(layout.Cell, "frames_minus1", s.cell) == 0;
    const buried = still and layout.get(layout.Cell, "axis_y", s.cell) != 0;
    const w_px: f32 = @floatFromInt(w * layout.tile_px);
    const h_px: f32 = @floatFromInt(h * layout.tile_px);
    const under: f32 = if (buried) layout.get_float(layout.Size, "feet_up", s.size) else 0;
    return .{
        .w = w,
        .h = h,
        .px = .{ w_px, h_px },
        .drawn = .{ w_px, h_px - under },
        .phase = @intFromFloat(@abs(s.x + s.y) / layout.tile_px),
    };
}

/// the Quad bits both passes hand their fragment shader; each pass adds its own
pub fn quad_of(s: layout.Sprite, w: u32, h: u32) u32 {
    return layout.put(layout.Quad, "w_tiles", w) |
        layout.put(layout.Quad, "h_tiles", h) |
        layout.put(layout.Quad, "flip", layout.get(layout.Cell, "flip", s.cell)) |
        layout.put(layout.Quad, "sway", layout.get(layout.Cell, "sway", s.cell)) |
        layout.put(layout.Quad, "flat", layout.get(layout.Size, "flat", s.size)) |
        layout.put(layout.Quad, "feet_up", layout.get(layout.Size, "feet_up", s.size));
}

/// the sheet px (x | y << 16) of a world sprite's top left in its current frame, on either page
pub fn world_origin(s: layout.Sprite, w: u32, h: u32, phase: u32) u32 {
    return anim.origin(s.cell, w, h, push.pc.time, phase) +
        layout.page_origin(layout.Size, "second_page", s.size);
}

fn index_in(atlas: *addrspace(.constant) fetch.Image(u32), x: u32, y: u32) u32 {
    const t = fetch.texel(u32, atlas, .{ @bitCast(x / layout.color_px), @bitCast(y) })[0];
    return t >> @intCast(x % layout.color_px * layout.color_bits) & (1 << layout.color_bits) - 1;
}

pub fn sheet_index(x: u32, y: u32) u32 {
    return index_in(sheet, x, y);
}

/// the bits a cell gives the tint varying: its status or `layout.Fade`, a still one's mix and
/// whether it fades
pub fn look_of(cell: u32) u32 {
    const status = layout.get(layout.Cell, "tint", cell) << layout.status_shift;
    if (layout.get(layout.Cell, "frames_minus1", cell) != 0) return status;
    return status | layout.get(layout.Cell, "ticks", cell) << layout.mix_shift |
        layout.get(layout.Cell, "shimmer", cell) << layout.fades_shift;
}

/// is this px of a sprite that thins not drawn, `tint` the tint varying
pub fn thinned(tint: u32, quad: u32, x: i32, y: i32) bool {
    const fades = tint >> layout.fades_shift & 1 != 0;
    const thins = layout.get(layout.Fade, "thins", tint >> layout.status_shift) != 0;
    return fades and thins and !faded(tint, quad, x, y);
}

/// has this px of a sprite turned into shade, `tint` the tint varying
pub fn faded(tint: u32, quad: u32, x: i32, y: i32) bool {
    if (tint >> layout.fades_shift & 1 == 0) return false;
    const lowest = tint >> layout.mix_shift & (1 << layout.fades_shift - layout.mix_shift) - 1;
    const row: u32 = @bitCast(y);
    const up = layout.get(layout.Quad, "h_tiles", quad) * layout.tile_px - 1 - row;
    const rank = dither.bayer4(@as(u32, @bitCast(x)) & 3, row & 3);
    return rank + up / layout.fade_rows < lowest;
}

/// the next darker color
pub fn darker(index: u32) u32 {
    return push.pc.palette[index] >> layout.ramp_shift & 15;
}

pub fn menu_index(x: u32, y: u32) u32 {
    return index_in(menu, x, y);
}

// whole art pixels the row at world wx, wy leans now (0 with wind off); a row too low to tip
// in the strongest wind skips the wind math
fn lean(wx: f32, wy: f32, up: f32, most: i32) i32 {
    if (layout.get(layout.Flags, "no_wind", push.pc.flags) != 0) return 0;
    const level: f32 = @floatFromInt(layout.get(layout.Flags, "gust", push.pc.flags));
    const strength = 1 + level / layout.gust_levels;
    if (!wind.may_tip(up, strength)) return 0;
    return wind.lean(wind.calm_blow(push.pc.time, wx, wy) * strength, up, most);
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
        x -= lean(base[0] + @as(f32, @floatFromInt(x_in)), base[1], up, most);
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
