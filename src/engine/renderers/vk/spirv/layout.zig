// data layout shared by the cpu side and the shaders (separate compilations).

pub const tile_px = 16;
pub const max_sprites = 4096;
pub const max_lights = 32;

pub const binding_sheet = 0;
pub const binding_map = 1;
pub const binding_sprites = 2;
pub const binding_lights = 3;
pub const binding_material = 4;
pub const binding_albedo = 5;
pub const binding_gbuf = 6;
pub const binding_shadow_map = 7;

// the sun's shadow map (r8 unorm, one texel per world art px from `shadow_origin` on): every
// sprite is drawn as its silhouette projected onto the ground along the sun, turned to face
// the sun (sprites count as round, like trees and people); a texel keeps the highest point
// that throws shadow onto it (max blend, in art px / 255). it covers the view plus how far
// a shadow can reach: sprites stand up to `max_lift` px, a shadow falls at most
// `max_sun_shadow` px sideways per px of height
pub const max_lift = 64;
pub const max_sun_shadow = 2.5;
pub const shadow_margin = [2]u32{ 160, 64 };
// the widest view: 180 art px high at 21:9
pub const max_view = [2]u32{ 420, 180 };
pub const shadow_w = max_view[0] + 2 * shadow_margin[0];
pub const shadow_h = max_view[1] + 2 * shadow_margin[1];
// how far beyond the view a sprite may stand and still shadow the map (cpu culling)
pub const cast_reach = [2]f32{ 2 * shadow_margin[0], 2 * shadow_margin[1] };
pub const shadow_scale = 255.0;

comptime {
    if (max_lift * max_sun_shadow > shadow_margin[0]) @compileError("shadow margin too small");
    if (max_lift > shadow_scale) @compileError("lift does not fit the shadow map");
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
    // upper rows lean with the wind by whole art pixels (grass, flowers, tree tops)
    sway: bool = false,
    present: bool = true,

    pub const empty: Cell = .{ .tx = 0, .ty = 0, .present = false };
};

pub const Size = packed struct(u32) {
    w: u8 = 1,
    h: u8 = 1,
    screen: bool = false,
    _: u15 = 0,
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
pub const Light = extern struct {
    x: f32,
    y: f32,
    radius: f32,
    color: u32,
};

pub const Lights = extern struct {
    items: [max_lights]Light,
};

pub const flag_no_shadows: u32 = 2;
pub const flag_no_normals: u32 = 4;
pub const flag_no_clouds: u32 = 8;
pub const flag_no_wind: u32 = 16;
// bits 16..31 of `Push.flags`: palette indices that glow in glowing cells
pub const glow_mask_shift = 16;

// a palette entry's ramp neighbours live in its unused top byte: down << 24 | up << 28
pub const Ramp = packed struct(u8) {
    down: u4,
    up: u4,
};
pub const ramp_shift = 24;

// cam and view in art pixels, `scale` screen pixels per art pixel, the art starts at
// screen x `viewport_x`. palette entries are 0xRRGGBB with the ramp in the top byte.
pub const Push = extern struct {
    palette: [16]u32,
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
};

// per quad data for the fragment shader: sheet origin of the quad and its kind
pub const Quad = packed struct(u32) {
    w_px: u12 = 0,
    h_px: u12 = 0,
    flip: bool = false,
    is_map: bool = false,
    screen: bool = false,
    glow: bool = false,
    sway: bool = false,
    _: u3 = 0,
};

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
