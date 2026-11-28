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

pub const flag_palette_lock: u32 = 1;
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
