// data layout shared by the cpu side and the shaders (separate compilations).

pub const tile_px = 16;
pub const max_sprites = 4096;
pub const max_lights = 32;

// the palette's size (src/game/palette.zig) and its index type
pub const colors: u32 = 32;
pub const index_bits: u16 = 5;
pub const Index = @Int(.unsigned, index_bits);
// palette indices that glow in glowing cells (bit i = index i)
pub const GlowMask = @Int(.unsigned, colors);
// a sheet pixel takes `index_bits` of its u32 texel: 6 pixels a texel (30 bits used); a
// pixel never straddles two texels
pub const sheet_bits = index_bits;
pub const sheet_px_per_texel = 32 / sheet_bits;
// light level (luma, capped at 1) under each of which a pixel steps one more down its ramp
pub const ramp_levels = [_]f32{ 0.75, 0.45, 0.22 };

pub const binding_sheet = 0;
pub const binding_map = 1;
pub const binding_sprites = 2;
pub const binding_lights = 3;
pub const binding_material = 4;
pub const binding_gbuf = 5;
pub const binding_shadow_map = 6;

// the sun's shadow map (r, g of rgba16 unorm, one texel per world art px from `shadow_origin`
// on): every sprite is drawn as its silhouette projected onto the ground along the sun,
// turned to face the sun (sprites count as round, like trees and people); a texel keeps the
// highest point that throws shadow onto it and its sprite's feet row (max blend, `sun.key`),
// in g the nearest one (`sun.near`).
// it covers the view plus how far a shadow can reach: sprites stand up to `max_lift` px, a
// shadow falls at most `max_sun_shadow` px sideways per px of height
pub const max_lift = 80;
pub const max_sun_shadow = 2.5;
pub const shadow_margin = [2]u32{ 200, 64 };
// the widest view: 180 art px high at 21:9
pub const max_view = [2]u32{ 420, 180 };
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
// `axis_y` (step = sprite size in tiles), each frame lasts `ticks` ticks.
pub const Cell = packed struct(u32) {
    tx: u8,
    ty: u8,
    frames_minus1: u2 = 0,
    axis_y: bool = false,
    flip: bool = false,
    ticks: u8 = 0,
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
    w: u8 = 1,
    h: u8 = 1,
    screen: bool = false,
    // lies flat on the ground (grass, flowers): drawn before standing sprites by the game,
    // lit like the ground, throws only a short shadow
    flat: bool = false,
    // a terrain block (`Block` in `cell`, footprint top left at x, y): never drawn, throws
    // its sun shadow
    block: bool = false,
    // its feet stand this many px above the quad's bottom (an overlay hanging below its
    // holder's feet): heights and shadows count from there
    feet_up: u4 = 0,
    _: u9 = 0,
};

// a terrain block's footprint size in art px and its top `top` px above the ground
pub const Block = packed struct(u32) {
    w: u12,
    h: u12,
    top: u8,
};

// x, y in art pixels, fractional positions are drawn between art pixels
pub const Sprite = extern struct {
    x: f32,
    y: f32,
    cell: u32,
    size: u32,
};

pub const Sprites = extern struct {
    items: [max_sprites]Sprite,
};

// x, y, radius in world art pixels, color 0xRRGGBB, brightness falls off smoothly to 0
// a light standing on the ground at x, y (world art px) and shining from `height` px above
// it: brightness falls off with the distance between ground points (a streetlamp lights the
// ground under its pole), normals and short shadows aim at the light itself. 32 bytes, so
// std140 strides like the cpu
pub const Light = extern struct {
    x: f32,
    y: f32,
    radius: f32,
    color: u32,
    height: f32 = 16,
    // plain fields: an array member would need 16 byte alignment in a uniform block
    pad_a: f32 = 0,
    pad_b: f32 = 0,
    pad_c: f32 = 0,
};

// the palette for the shaders, two colors in one 16 byte std140 array slot: per color its
// word (0xRRGGBB, its darker ramp neighbour at `down_shift`, `glows_bit` set when it glows
// in glowing cells) and its warm counterpart. light only steps colors down their ramps, so
// the lighter neighbour stays on the cpu
pub const Pair = extern struct {
    a: u32,
    a_warm: u32,
    b: u32,
    b_warm: u32,
};
pub const down_shift = 24;
pub const glows_bit = 29;

pub fn color_word(rgb: u32, down: u32, glows: bool) u32 {
    return rgb & 0xffffff | down << down_shift | @as(u32, @intFromBool(glows)) << glows_bit;
}

pub const Lights = extern struct {
    items: [max_lights]Light,
    palette: [colors / 2]Pair,
};

// an impact frame: the whole frame in ink and snow (a big hit's flash)
pub const flag_impact: u32 = 1;
pub const flag_no_shadows: u32 = 2;
pub const flag_no_normals: u32 = 4;
pub const flag_no_clouds: u32 = 8;
pub const flag_no_wind: u32 = 16;
// bits 16..20 of `Push.flags`: the palette index shown where nothing is drawn
pub const clear_shift = 16;
pub const clear_mask = (1 << index_bits) - 1;
// bits 5..7: wind strength over the usual, 0..7 = 1x..2x gusts
pub const gust_shift = 5;
pub const gust_levels = 7;
// bits 12..15: fog, 0..15 = none..thick
pub const fog_shift = 12;
pub const fog_levels = 15;

// a palette index's darker and lighter neighbour
pub const Ramp = packed struct(u16) {
    down: Index,
    up: Index,
    _: @Int(.unsigned, 16 - 2 * index_bits) = 0,
};

// cam and view in art pixels, `scale` screen pixels per art pixel, the art starts at
// screen point `viewport_x`, `viewport_y`. the palette lives in `Lights`. vulkan only
// promises 128 bytes of push constants.
pub const Push = extern struct {
    cam: [2]f32,
    view: [2]f32,
    map_size: [2]u32,
    time: u32,
    scale: f32,
    // sky light everywhere before sun and point lights, 0xRRGGBB, 255 is unshaded
    ambient: u32,
    light_count: u32,
    flags: u32,
    viewport_x: f32,
    // sunlight 0xRRGGBB where the sun reaches, 0 at night
    sun: u32,
    // ground offset of a shadow per art px of height (x, y), the sun shines the other way
    sun_shadow: [2]f32,
    viewport_y: f32,
};

comptime {
    if (@sizeOf(Push) > 128) @compileError("push constants over the 128 bytes vulkan promises");
}

// per quad data for the fragment shader: sheet origin of the quad and its kind
pub const Quad = packed struct(u32) {
    w_px: u10 = 0,
    h_px: u10 = 0,
    flip: bool = false,
    is_map: bool = false,
    screen: bool = false,
    glow: bool = false,
    sway: bool = false,
    flat: bool = false,
    block: bool = false,
    feet_up: u4 = 0,
    _: u1 = 0,
};

// the widest and tallest sprite in tiles (`Quad` sizes in art px)
pub const max_sprite_tiles = (1 << @bitSizeOf(@FieldType(Quad, "w_px"))) / tile_px - 1;

// field access on packed u32s by shifts: the spir-v backend can neither read packed fields
// nor build packed structs from runtime values yet
pub fn get(comptime T: type, comptime name: []const u8, v: u32) u32 {
    const bits = @bitSizeOf(@FieldType(T, name));
    return v >> @bitOffsetOf(T, name) & ((1 << bits) - 1);
}

pub fn put(comptime T: type, comptime name: []const u8, v: u32) u32 {
    const bits = @bitSizeOf(@FieldType(T, name));
    return (v & ((1 << bits) - 1)) << @bitOffsetOf(T, name);
}

comptime {
    if (@sizeOf(Pair) != 16) @compileError("palette pairs must stride 16 bytes (std140)");
    if (down_shift + index_bits > glows_bit) @compileError("a palette word overflows");
    if (clear_shift + index_bits > 32) @compileError("the clear color leaves the flags");
}
