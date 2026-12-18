//! sprite art shared by the scene and shadow shaders: quad corners and words, sheet, sway, flip

const layout = @import("engine:shader/layout.zig");
const fetch = @import("engine:shader/fetch.zig");
const wind = @import("engine:shader/wind.zig");
const push = @import("engine:shader/push.zig");

pub const sheet = @extern(*addrspace(.constant) fetch.Image(u32), .{
    .name = "sheet",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_sheet } },
});

pub const buffer = @extern(*addrspace(.uniform) layout.Sprites, .{
    .name = "sprites",
    .decoration = .{ .descriptor = .{ .set = 0, .binding = layout.binding_sprites } },
});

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

/// a sprite's size in tiles and px and its animation phase (by where it stands)
pub const Shape = struct { w: u32, h: u32, px: @Vector(2, f32), phase: u32 };

pub fn shape(s: layout.Sprite) Shape {
    const w = layout.get(layout.Size, "w", s.size);
    const h = layout.get(layout.Size, "h", s.size);
    return .{
        .w = w,
        .h = h,
        .px = .{ @floatFromInt(w * layout.tile_px), @floatFromInt(h * layout.tile_px) },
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
        layout.put(layout.Quad, "feet_up", layout.get(layout.Size, "feet_up", s.size)) |
        layout.put(layout.Quad, "menu", layout.get(layout.Size, "menu", s.size));
}

fn index_in(atlas: *addrspace(.constant) fetch.Image(u32), x: u32, y: u32) u32 {
    const t = fetch.texel(u32, atlas, .{ @bitCast(x / layout.color_px), @bitCast(y) })[0];
    return t >> @intCast(x % layout.color_px * layout.color_bits) & (1 << layout.color_bits) - 1;
}

pub fn sheet_index(x: u32, y: u32) u32 {
    return index_in(sheet, x, y);
}

pub fn quad_index(quad: u32, x: u32, y: u32) u32 {
    if (layout.get(layout.Quad, "menu", quad) == 0) return index_in(sheet, x, y);
    return index_in(menu, x, y);
}

pub fn gust(wx: f32, wy: f32) f32 {
    const level: f32 = @floatFromInt(layout.get(layout.Flags, "gust", push.pc.flags));
    return wind.calm_blow(push.pc.time, wx, wy) * (1 + level / layout.gust_levels);
}

// whole art pixels a row leans now (0 with wind off)
pub fn lean(g: f32, up: f32, most: i32) i32 {
    if (layout.get(layout.Flags, "no_wind", push.pc.flags) != 0) return 0;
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
        // FIXME perf: every fragment of every swaying quad (grass, flowers, trees), transparent
        //   ones too, runs wind.calm_blow: 6 scramble hashes, 4 gust slots, ~10 divisions, ~200
        //   ops; the shadow pass too (shadow_fragment.zig); many rows can never lean: |g| <= 1.32 *
        //   (1 + gust/7) <= 2.64 and lean is 0 while |g * up| <= 0.45, so up <= 0.17 never leans
        //   (0.34 at gust level 0), and the trunk (up = 0, 40 % of a tree) never does fix (exact):
        //   compute up first; when up * 1.32 * (1 + level / gust_levels) <= lean_tip skip gust()
        //   (uniform per row); a per frame wind texture shared per column would be a look change
        //   gain: guess a third to half of sway fragments' wind work; scene pass stamp in a gusty
        //   field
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
