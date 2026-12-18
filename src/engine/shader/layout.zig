//! data layout shared by the cpu side and the shaders

pub const tile_px = 16;
pub const max_sprites = 4096;
pub const max_lights = 32;

pub const binding_sheet = 0;
pub const binding_map = 1;
pub const binding_sprites = 2;
pub const binding_lights = 3;
pub const binding_material = 4;
pub const binding_gbuf = 5;
pub const binding_shadow_map = 6;
pub const binding_menu = 7;

// the sun's shadow map (rg16 unorm, one texel per world art px from `shadow_origin`
// on): every sprite is drawn as its silhouette projected onto the ground along the sun,
// turned to face the sun (sprites count as round, like trees and people); a texel keeps the
// highest point that throws shadow onto it and its sprite's feet row (max blend, `sun.key`),
// in g the nearest one (`sun.near_texel`)
// it covers the view plus how far a shadow can reach: sprites stand up to `max_lift` px, a
// shadow falls at most `max_sun_shadow` px sideways per px of height
pub const max_lift = 80;
pub const max_sun_shadow = 2.5;
const shadow_margin = [2]u32{ 200, 64 };
// the sim's fixed rate: Push.time counts these ticks
pub const ticks_per_second = 60;

// the biggest view (frame.fit): 420 wide at 21:9, 240 high at 4:3
pub const max_view = [2]u32{ 420, 240 };
pub const shadow_w = max_view[0] + 2 * shadow_margin[0];
pub const shadow_h = max_view[1] + 2 * shadow_margin[1];
// how far beyond the view a sprite may stand and still shadow the map (cpu culling)
pub const cast_reach = [2]f32{ 2 * shadow_margin[0], 2 * shadow_margin[1] };

comptime {
    if (max_lift * max_sun_shadow > shadow_margin[0]) @compileError("shadow margin too small");
}

// world art px of the shadow map's top left texel: whole pixels, so texels are art pixels
pub fn shadow_origin(cam: [2]f32) @Vector(2, f32) {
    return .{
        @floor(cam[0]) - @as(f32, shadow_margin[0]),
        @floor(cam[1]) - @as(f32, shadow_margin[1]),
    };
}

// one sheet tile reference. animation runs on the gpu: frame f shows the tile f steps along
// `axis_y` (step = sprite size in tiles), each frame lasts `ticks` ticks
pub const Cell = packed struct(u32) {
    tx: u8,
    ty: u8,
    frames_minus1: u2 = 0,
    axis_y: bool = false,
    flip: bool = false,
    ticks: u5 = 0,
    // its colors swapped by a status tint map (`Remaps.tints`), 0 none
    tint: u3 = 0,
    // animated art pixel sparkles, for water
    shimmer: bool = false,
    // pixels of glowing palette colors (push `flags` glow mask) shine regardless of light
    glow: bool = false,
    // upper rows of a sprite lean with the wind by whole art pixels (grass, flowers, trees)
    sway: bool = false,
    present: bool = true,

    pub const empty: Cell = .{ .tx = 0, .ty = 0, .present = false };
};

pub const Size = packed struct(u32) {
    // in tiles, as wide as `Quad` carries them
    w: u6 = 1,
    h: u6 = 1,
    screen: bool = false,
    // lies flat on the ground (grass, flowers, particles): lit like the ground, throws only a
    // short shadow; its place in the draw order is the game's (Sorted: ground or keyed)
    flat: bool = false,
    // a terrain block (`Block` in `cell`, footprint top left at x, y): never drawn, throws
    // its sun shadow
    block: bool = false,
    // its feet stand this many px above the quad's bottom, below it when negative (an overlay
    // hanging below or packed above its holder's feet): heights and shadows count from there
    feet_up: i6 = 0,
    // its feet stand this many px right of the quad's middle (an overlay reaching further to
    // one side, or packed off it): its shadow turns about them
    feet_x: i5 = 0,
    // its art is in the menu atlas (own image, no material), not the world sheet
    menu: bool = false,
    // every inked pixel in this palette color (0: its own colors), throwing no shadow: an
    // afterimage
    tint: u4 = 0,
    // a world sprite in its palette colors whatever the light (glows: the vampire's eyes),
    // throwing no shadow
    unlit: bool = false,
};

// a terrain block's footprint size in art px and its top `top` px above the ground
pub const Block = packed struct(u32) {
    w: u12,
    h: u12,
    top: u8,
};

// FIXME perf: decision (the user 2026-12-18: render at the original art resolution and stretch all
//   at the end; the whole game on full pixels, the camera may keep its offset): today the scene and
//   light passes run per screen pixel and repeat one answer 9x (720p), 36x (1440p), 64x (scale 8):
//   every light_at (normals sin/cos, cloud_open 8 hashes, sun_open 9-19 taps, every light and its
//   12 step march, ramp, warm) and the whole scene surface lookup
//   fix: the scene pass draws into a gbuf of view art size plus a 1 px margin (view_w + 1, view_h +
//   1), world sprites at floor(s.x) - floor(cam) (scene_vertex.zig: whole art px; the screen ui
//   sprites already are), the light pass runs per art px into an art size target (R8_UINT palette
//   index, palette lock makes every px one of 16), then one new stretch pass: a fullscreen triangle
//   into the swap image, texelFetch of the art target at floor((frag - viewport) / scale +
//   fract(cam)), the palette push constants expand the index, the bars keep their clear;
//   light_fragment shadowed() marches art px (the screen conversions at its sx, sy go); fogged()
//   takes p instead of fc; the gbuf back bits seam code (gbuf.zig center_of, world_at) has no job
//   left and goes; Probe and same_frame read the stretched image as now; first: the per pass gpu
//   stamps (Renderer.zig FIXME) and a before number; a review page (LEFT today, RIGHT art
//   resolution, moving sprites at 1x and 8x) before re-blessing every golden image
//   gain: scene and light fragments /9 to /64; the gbuf drops to ~60-230 KB and stays in l2, so the
//   shadow march's fetches stop costing; most light_fragment FIXMEs shrink with it: re-measure each
//   after this lands and drop those inside the noise
// x, y in art pixels, fractional positions are drawn between art pixels
pub const Sprite = extern struct {
    x: f32,
    y: f32,
    cell: u32,
    size: u32,
};

// FIXME perf: the sprites are a 64 KB dynamic ubo: exactly nvidia's maxUniformBufferRange (65536),
//   the vulkan minimum is 16 KB and nothing checks it, so a smaller device fails at bind; every
//   vertex reads items[instance_index - 1], ~6 addresses a warp: divergent constant reads (nvidia,
//   arm); a storage buffer is blocked: zig's spirv backend gives addrspace(.storage_buffer)
//   structs no Block decoration (kb/zig-spirv.txt)
//   fix: now only the check: Base.zig fails init with a clear error when maxUniformBufferRange is
//   below @sizeOf(Sprites); if a device needs more, a uniform texel buffer (rgba32ui, fetched
//   like the images in fetch.zig) lifts the cap
//   gain: below noise at today's counts (uploads copy only the live count, ~0.6 us); portability
pub const Sprites = extern struct {
    items: [max_sprites]Sprite,
};

// a light standing on the ground at x, y (world art px) and shining from `height` px above
// it, color 0xRRGGBB: brightness falls off smoothly to 0 at `radius` with the distance between
// ground points (a streetlamp lights the ground under its pole), normals and short shadows aim
// at the light itself. the frame's input as games and captures hold it (the pads keep the
// capture format)
pub const Light = extern struct {
    x: f32,
    y: f32,
    radius: f32,
    color: u32,
    height: f32 = 16,
};

// a light as the light pass reads it: light only steps colors along their ramps, so a color
// counts by its luma alone, and a warm light (red over blue) tints what it lights
pub const PackedLight = extern struct {
    x: f32,
    y: f32,
    luma: f32,
    shape: u32,

    pub fn of(l: Light) PackedLight {
        const shape: Shape = .{
            .radius = fixed(u15, l.radius, radius_unit),
            .height = fixed(u16, l.height, height_unit),
            .warm = l.color >> 16 & 255 > l.color & 255,
        };
        return .{ .x = l.x, .y = l.y, .luma = luma_of(l.color), .shape = @bitCast(shape) };
    }
};

// radius and height in fixed point, steps of 1 / unit px
pub const Shape = packed struct(u32) {
    radius: u15,
    height: u16,
    warm: bool,
};
pub const radius_unit = 32.0;
pub const height_unit = 64.0;

fn fixed(comptime T: type, v: f32, unit: f32) T {
    const most: f32 = @floatFromInt(@import("std").math.maxInt(T));
    return @intFromFloat(@round(@max(0, @min(v * unit, most))));
}

// 0..1 brightness of a 0xRRGGBB color
pub fn luma_of(c: u32) f32 {
    const r: f32 = @floatFromInt(c >> 16 & 255);
    const g: f32 = @floatFromInt(c >> 8 & 255);
    const b: f32 = @floatFromInt(c & 255);
    return r / 255.0 * 0.3 + g / 255.0 * 0.59 + b / 255.0 * 0.11;
}

// a sprite's status tints (`Cell.tint`), 0 none
pub const tints_max = 8;

// a palette swap: index i's counterpart in 4 bits of word i / 8 (16 bytes: std140 strides
// arrays by 16, so the cpu lays it out alike)
pub const Remap = extern struct {
    // plain fields: an array member would need 16 byte alignment in a uniform block
    lo: u32 = 0,
    hi: u32 = 0,
    pad0: u32 = 0,
    pad1: u32 = 0,

    pub fn of(to: *const [16]u4) Remap {
        var r: Remap = .{};
        for (to, 0..) |v, i| {
            const shift: u5 = @intCast(i % 8 * 4);
            if (i < 8) r.lo |= @as(u32, v) << shift else r.hi |= @as(u32, v) << shift;
        }
        return r;
    }

    /// the inverse of of()
    pub fn get(self: Remap, index: u32) u32 {
        const word = if (index < 8) self.lo else self.hi;
        return word >> @intCast(index % 8 * 4) & 15;
    }
};

// each palette index's warm counterpart (lit by a warm light), and its counterpart under each
// status tint (tint 0 maps every index to itself)
pub const Remaps = extern struct {
    warm: Remap,
    tints: [tints_max]Remap,

    // FIXME perf: Remaps (144 B) is rebuilt every frame (Renderer.zig) from the constant warm map
    //   and tints fixed at init, then written into the ubo
    //   fix: build it at init and at a tint change and write it into both flight slots once
    //   gain: ~0.4 us a debug frame (probe/micro-engine/remaps.zig), 9 ns release
    pub fn of(warm: *const [16]u4, tints: *const [tints_max][16]u4) Remaps {
        var r: Remaps = .{ .warm = .of(warm), .tints = undefined };
        for (&r.tints, tints) |*t, to| t.* = .of(&to);
        return r;
    }
};

pub const Lights = extern struct {
    items: [max_lights]PackedLight,
    remaps: Remaps,
};

// `Push.flags`, read in the shaders with get()
pub const Flags = packed struct(u32) {
    // an impact frame: the whole frame in ink and snow (a big hit's flash)
    impact: bool = false,
    no_shadows: bool = false,
    no_normals: bool = false,
    no_clouds: bool = false,
    no_wind: bool = false,
    // wind strength over the usual, 0..`gust_levels` = 1x..2x gusts
    gust: u3 = 0,
    // the palette index shown where nothing is drawn
    clear: u4 = 0,
    // fog, 0..`fog_levels` = none..thick
    fog: u4 = 0,
    // the palette indices that glow in glowing cells
    glow: u16 = 0,
};
pub const gust_levels = (1 << @bitSizeOf(@FieldType(Flags, "gust"))) - 1;
pub const fog_levels = (1 << @bitSizeOf(@FieldType(Flags, "fog"))) - 1;

// a palette entry's ramp neighbours live in its unused top byte: down << 24 | up << 28
pub const Ramp = packed struct(u8) {
    down: u4,
    up: u4,
};
pub const ramp_shift = 24;

// cam and view in art pixels, `scale` screen pixels per art pixel, the art starts at
// screen point `viewport_x`, `viewport_y`. palette entries are 0xRRGGBB with the ramp in the
// top byte. vulkan only promises 128 bytes of push constants: this block is exactly that
pub const Push = extern struct {
    palette: [16]u32,
    cam: [2]f32,
    view: [2]f32,
    map_size: [2]u32,
    time: u32,
    scale: f32,
    // sky light everywhere before sun and point lights, `luma_of` its color, 1 is unshaded
    ambient: f32,
    light_count: u32,
    flags: u32,
    viewport_x: f32,
    // sunlight `luma_of` its color where the sun reaches, 0 at night
    sun: f32,
    // ground offset of a shadow per art px of height (x, y), the sun shines the other way
    sun_shadow: [2]f32,
    viewport_y: f32,
};

comptime {
    if (@sizeOf(Push) > 128) @compileError("push constants over the 128 bytes vulkan promises");
}

// per quad data for the fragment shader: its size in tiles and its kind
pub const Quad = packed struct(u32) {
    w_tiles: u6 = 0,
    h_tiles: u6 = 0,
    flip: bool = false,
    is_map: bool = false,
    unlit: bool = false,
    glow: bool = false,
    sway: bool = false,
    flat: bool = false,
    block: bool = false,
    feet_up: i6 = 0,
    menu: bool = false,
    _: u6 = 0,
};

// the widest and tallest sprite in tiles
pub const max_sprite_tiles = (1 << @bitSizeOf(@FieldType(Quad, "w_tiles"))) - 1;

// the scene's tint varying: the sprite's solid tint (Size.tint) in the low 4 bits, its status
// tint (Cell.tint) from this bit up
pub const status_shift = 4;

// a sheet pixel's 16 bit material (tool/sheet.zig bakes it): the normal's index in the normal
// table, the bevel height, and the art px a terrain pixel stands above its ground point
pub const Material = packed struct(u16) {
    normal: u5 = 0,
    height: u2 = 0,
    elevation: u9 = 0,
};

// the sheet, menu and material atlases as u32 texels, a row's leftmost pixel in the low bits:
// a texel holds `color_px` 4 bit palette indices or `material_px` Materials
pub const color_bits = 4;
pub const color_px = 32 / color_bits;
pub const material_px = 32 / @bitSizeOf(Material);
pub const ColorTexel = [color_px]u4;
pub const MaterialTexel = [material_px]Material;

// field access on packed u32s by shifts: the spir-v backend can neither read packed fields
// nor build packed structs from runtime values yet
pub fn get(comptime T: type, comptime name: []const u8, v: u32) u32 {
    const bits = @bitSizeOf(@FieldType(T, name));
    return v >> @bitOffsetOf(T, name) & ((1 << bits) - 1);
}

// a signed field's value (two's complement in its bits), sign extended in u32 math: the spir-v
// backend stores a u32 to i32 @intCast with the wrong type, a @bitCast it keeps
pub fn get_int(comptime T: type, comptime name: []const u8, v: u32) i32 {
    const bits = @bitSizeOf(@FieldType(T, name));
    var raw = get(T, name, v);
    if (raw >= 1 << (bits - 1)) raw -%= 1 << bits;
    return @bitCast(raw);
}

// get_int as a float
pub fn get_float(comptime T: type, comptime name: []const u8, v: u32) f32 {
    const bits = @bitSizeOf(@FieldType(T, name));
    const raw: f32 = @floatFromInt(get(T, name, v));
    if (raw >= 1 << (bits - 1)) return raw - (1 << bits);
    return raw;
}

test "get_float reads a signed field back whole" {
    const std = @import("std");
    for ([_]i5{ -16, -6, -1, 0, 2, 15 }) |x| {
        const size: u32 = @bitCast(Size{ .feet_x = x, .feet_up = -32, .menu = true });
        try std.testing.expectEqual(@as(f32, @floatFromInt(x)), get_float(Size, "feet_x", size));
        try std.testing.expectEqual(@as(i32, -32), get_int(Size, "feet_up", size));
    }
}

pub fn put(comptime T: type, comptime name: []const u8, v: u32) u32 {
    const bits = @bitSizeOf(@FieldType(T, name));
    return (v & ((1 << bits) - 1)) << @bitOffsetOf(T, name);
}

test "packed light keeps whole and half px, luma and warm" {
    const std = @import("std");
    const lantern: Light = .{ .x = 3.25, .y = 9, .radius = 21.5, .color = 0xffb060, .height = 41 };
    const p = PackedLight.of(lantern);
    const s: Shape = @bitCast(p.shape);
    try std.testing.expectEqual(@as(f32, 21.5), @as(f32, @floatFromInt(s.radius)) / radius_unit);
    try std.testing.expectEqual(@as(f32, 41), @as(f32, @floatFromInt(s.height)) / height_unit);
    try std.testing.expect(s.warm);
    try std.testing.expectEqual(@as(f32, 3.25), p.x);
    try std.testing.expectApproxEqAbs(@as(f32, 0.7486), p.luma, 0.0001);
    const cold = PackedLight.of(.{ .x = 0, .y = 0, .radius = 1, .color = 0x4060ff });
    try std.testing.expect(!@as(Shape, @bitCast(cold.shape)).warm);
    try std.testing.expectEqual(16, @sizeOf(PackedLight));
}

test "the warm and tint maps pack 4 bits per index, 16 bytes a map" {
    const std = @import("std");
    var t: [16]u4 = undefined;
    for (&t, 0..) |*v, i| v.* = @intCast(15 - i);
    var tints: [tints_max][16]u4 = @splat(std.simd.iota(u4, 16));
    tints[2] = t;
    const r = Remaps.of(&t, &tints);
    for (0..16) |i| {
        const shift: u5 = @intCast(i % 8 * 4);
        const want: u32 = 15 - @as(u32, @intCast(i));
        const warm = if (i < 8) r.warm.lo else r.warm.hi;
        const same = if (i < 8) r.tints[0].lo else r.tints[0].hi;
        const swapped = if (i < 8) r.tints[2].lo else r.tints[2].hi;
        try std.testing.expectEqual(want, warm >> shift & 15);
        try std.testing.expectEqual(@as(u32, @intCast(i)), same >> shift & 15);
        try std.testing.expectEqual(want, swapped >> shift & 15);
    }
    try std.testing.expectEqual(16 * (1 + tints_max), @sizeOf(Remaps));
}
