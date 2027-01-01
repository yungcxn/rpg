//! data layout shared by the cpu side and the shaders

pub const tile_px = 16;
/// a frame's sprites; past it the list's tail is not drawn: a game keeps room for what comes last
pub const max_sprites = 24576;
pub const max_lights = 32;

pub const binding_sheet = 0;
pub const binding_map = 1;
pub const binding_lights = 3;
pub const binding_material = 4;
pub const binding_gbuf = 5;
pub const binding_shadow_map = 6;
pub const binding_menu = 7;
pub const binding_lit = 8;
pub const binding_floor = 9;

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
// the scene and light passes' art image: the view and one px more, filled when the camera stands
// between two art px
pub const max_art = [2]u32{ max_view[0] + 1, max_view[1] + 1 };
pub const shadow_w = max_view[0] + 2 * shadow_margin[0];
pub const shadow_h = max_view[1] + 2 * shadow_margin[1];
// how far beyond the view a sprite may stand and still shadow the map (cpu culling)
pub const cast_reach = [2]f32{ 2 * shadow_margin[0], 2 * shadow_margin[1] };

comptime {
    if (max_lift * max_sun_shadow > shadow_margin[0]) @compileError("shadow margin too small");
}

// world art px of the art image's top left pixel: the camera's whole part
pub fn art_origin(cam: [2]f32) @Vector(2, f32) {
    return .{ @floor(cam[0]), @floor(cam[1]) };
}

// world art px of the shadow map's top left texel: whole pixels, so texels are art pixels
pub fn shadow_origin(cam: [2]f32) @Vector(2, f32) {
    return art_origin(cam) - @Vector(2, f32){ shadow_margin[0], shadow_margin[1] };
}

/// what a cell that fades (`Cell.shimmer`) does with its px, by its share of them
pub const Fade = packed struct(u3) {
    /// the px past its share are not drawn
    thins: bool = false,
    /// the px of its share stay in their colours and lay no shade
    stays: bool = false,
    /// it is of the ground: none of it is drawn where water stands
    of_earth: bool = false,
};

// one sheet tile reference. animation runs on the gpu: frame f shows the tile f steps along
// `axis_y` (step = sprite size in tiles), each frame lasts `ticks` ticks; a still cell (one frame)
// has no use for its ticks: there they are its mix, the 16ths of its px drawn in `Remaps.mix`;
// a still map cell's are the tiles it stands over its cliff's foot;
// nor for its axis: there it says buried, no row under its feet (`Size.feet_up`) is drawn
pub const Cell = packed struct(u32) {
    tx: u8,
    ty: u8,
    frames_minus1: u2 = 0,
    axis_y: bool = false,
    flip: bool = false,
    ticks: u5 = 0,
    // a sprite's colors swapped by a status tint map (`Remaps.tints`), 0 none; a map cell has no
    // status: there its lowest bit says its tile is on the sheet's second page, the two over it
    // how many frames it runs ahead of its place (`map_phase`); nor has one that fades
    // (`shimmer`): there it is a `Fade`
    tint: u3 = 0,
    // a map cell: water, the shader draws its strokes. a still sprite: it turns into shade over
    // what is drawn before it, its dark lines stay; its ticks are the 16ths of its lowest row's
    // px, one less every `fade_rows` up
    shimmer: bool = false,
    // pixels of glowing palette colors (push `flags` glow mask) shine regardless of light
    glow: bool = false,
    // upper rows of a sprite lean with the wind by whole art pixels (grass, flowers, trees); a map
    // tile's lower cell: the tide may reach it (`Floor`); its upper cell: what is drawn there stays
    // dry, the water beside the tile comes up to it; a body of the store: its number (`body_of`)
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
    // hanging below or packed above its holder's feet): heights and shadows count from there; on a
    // flat piece of the land it says that it lies on something built, over any water
    feet_up: i6 = 0,
    // its feet stand this many px right of the quad's middle (an overlay reaching further to
    // one side, or packed off it): its shadow turns about them; with `shade_drawn` here no shade
    // falls on it: the land drawn as it looks in shade, what flies high (`gbuf.Bits.shade_drawn`)
    feet_x: i5 = 0,
    // its art is not on the sheet's first page: a world sprite's is on the second, a screen
    // sprite's in the menu atlas (own image, no material)
    second_page: bool = false,
    // every inked pixel in this palette color (0: its own colors), throwing no shadow: an
    // afterimage
    tint: u4 = 0,
    // a world sprite in its palette colors whatever the light (glows: the vampire's eyes),
    // throwing no shadow
    unlit: bool = false,
};

/// as `Size.feet_x`: further off than any feet stand
pub const shade_drawn: i5 = -16;

/// `Size.feet_x` of feet `px` off the middle, the nearest it can say, never `shade_drawn`
pub fn feet_across(px: i32) i5 {
    return @intCast(@min(@max(px, shade_drawn + 1), 15));
}

test "feet far off the middle are never taken for the sign that no shade falls there" {
    const std = @import("std");
    const cases = [_][2]i32{ .{ -40, -15 }, .{ -16, -15 }, .{ -15, -15 }, .{ 3, 3 }, .{ 16, 15 } };
    for (cases) |case| try std.testing.expectEqual(case[1], feet_across(case[0]));
}

// a terrain block's footprint size in art px and its top `top` px above the ground
pub const Block = packed struct(u32) {
    w: u12,
    h: u12,
    top: u8,
};

// the sheet's rows from here on are its second page: a tile's `Cell.ty` counts from there
pub const second_page_row = 256;

/// how many frames a map cell at tile tx, ty is ahead of the clock
pub fn map_phase(cell: u32, tx: u32, ty: u32) u32 {
    return tx + ty + (get(Cell, "tint", cell) >> 1);
}

/// the sheet px (y << 16) down to the page `v` is on: its field's lowest bit moved to the page's
/// place, so nothing is unpacked per px
pub fn page_origin(comptime T: type, comptime name: []const u8, v: u32) u32 {
    const bit = @bitOffsetOf(T, name);
    const page = @ctz(@as(u32, second_page_row * tile_px << 16));
    return (v & 1 << bit) << (page - bit);
}

test "a set page bit moves the origin 256 rows of tiles down, a clear one leaves it" {
    const std = @import("std");
    const below = second_page_row * tile_px << 16;
    const all: u32 = ~@as(u32, 0);
    const tile: u32 = @bitCast(Cell{ .tx = 255, .ty = 255, .tint = 1 });
    const no_page: u32 = @bitCast(Cell{ .tx = 255, .ty = 255, .tint = 6, .flip = true });
    try std.testing.expectEqual(below, page_origin(Cell, "tint", tile));
    try std.testing.expectEqual(0, page_origin(Cell, "tint", no_page));
    try std.testing.expectEqual(below, page_origin(Size, "second_page", all));
    const first: u32 = @bitCast(Size{ .w = 63, .screen = true, .tint = 15, .feet_x = -1 });
    try std.testing.expectEqual(0, page_origin(Size, "second_page", first));
}

test "a map cell's own frames come on top of its place, its page does not" {
    const std = @import("std");
    const plain: u32 = @bitCast(Cell{ .tx = 9, .ty = 9, .tint = 1 });
    const ahead: u32 = @bitCast(Cell{ .tx = 9, .ty = 9, .tint = 1 | 3 << 1 });
    try std.testing.expectEqual(7, map_phase(plain, 3, 4));
    try std.testing.expectEqual(10, map_phase(ahead, 3, 4));
    try std.testing.expectEqual(page_origin(Cell, "tint", plain), page_origin(Cell, "tint", ahead));
}

// x, y in art pixels; drawn at whole art pixels (floored), the world's camera fraction shifts
// the whole art image at the end (stretch_fragment.zig)
pub const Sprite = extern struct {
    x: f32,
    y: f32,
    cell: u32,
    size: u32,
};

/// where the vertex shaders get a sprite's two halves, a sprite an instance (Pipeline.zig)
pub const location_place = 0;
pub const location_words = 1;

// a light standing on the ground at x, y (world art px) and shining from `height` px above
// it, color 0xRRGGBB: brightness falls off smoothly to 0 at `radius` with the distance between
// ground points (a streetlamp lights the ground under its pole), normals and short shadows aim
// at the light itself. the frame's input as games and captures hold it (the pads keep the
// capture format). a color with `raises` also lifts the flat ground round it a step up its ramp,
// by day too: a light otherwise only counts against darkness
pub const Light = extern struct {
    x: f32,
    y: f32,
    radius: f32,
    color: u32,
    height: f32 = 16,
};

pub const raises = 1 << 24;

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
            .height = fixed(u15, l.height, height_unit),
            .raises = l.color & raises != 0,
            .warm = l.color >> 16 & 255 > l.color & 255,
        };
        return .{ .x = l.x, .y = l.y, .luma = luma_of(l.color), .shape = @bitCast(shape) };
    }
};

// radius and height in fixed point, steps of 1 / unit px
pub const Shape = packed struct(u32) {
    radius: u15,
    height: u15,
    raises: bool,
    warm: bool,
};
pub const radius_unit = 32.0;
pub const height_unit = 64.0;

/// a light of no radius is a shaft of light: x, y its foot, `height` half its width. it has no end
/// up there, it comes out of the crowns over any view; px it leans left for each px up
pub const shaft_lean = 0.45;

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
const Remap = extern struct {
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
    // a second look dithered into a still sprite by its cell's mix
    mix: Remap,
    // the look a still sprite takes on whole at the mix `mix_stiff`
    stiff: Remap,

    pub fn of(
        warm: *const [16]u4,
        tints: *const [tints_max][16]u4,
        mix: *const [16]u4,
        stiff: *const [16]u4,
    ) Remaps {
        var r: Remaps = .{
            .warm = .of(warm),
            .tints = undefined,
            .mix = .of(mix),
            .stiff = .of(stiff),
        };
        for (&r.tints, tints) |*t, to| t.* = .of(&to);
        return r;
    }
};

/// the lit world dithered into dark colors outside a clear ring round a point (a screen focus);
/// `keep` 0: none; the ring breathes, five waves round it turned by the wave (their cos and sin)
pub const Veil = extern struct {
    // world art px, the ring's half width (its height `veil_squash` of it)
    x: f32 = 0,
    y: f32 = 0,
    pad: f32 = 1,
    // the share of px covered far out, times veil_near at the ring's edge
    keep: f32 = 0,
    wave_cos: f32 = 1,
    wave_sin: f32 = 0,
    // depths past the ring up to which the near color lies whole, then half dithered
    near_to: f32 = 0,
    blend_to: f32 = 0,
    // palette indices
    near: u32 = 0,
    far: u32 = 0,
    // the most it covers, 1 whole
    most: f32 = 0,
    // the ubo's 16 byte steps
    pad_a: u32 = 0,
};
pub const veil_squash = 0.8;

/// the lit world goes down the palette outside a torn pool of light round a point; `steps` 0: none
pub const Gloom = extern struct {
    // world art px, and px the pool reaches to a side
    x: f32 = 0,
    y: f32 = 0,
    reach: f32 = 1,
    // down the palette ramp far out; a ring one step down lies between
    steps: u32 = 0,
};

pub const Lights = extern struct {
    items: [max_lights]PackedLight,
    remaps: Remaps,
    veil: Veil,
    gloom: Gloom,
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
    // in tiles, the height over the width
    map_size: u32,
    // how high the sea stands, in `Floor`'s unit
    tide: f32,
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

// how high the ground stands at a tile's four corners: water lies where `Push.tide` is over it
pub const Floor = packed struct(u32) {
    north_west: u8,
    north_east: u8,
    south_west: u8,
    south_east: u8,

    /// where no tide comes
    pub const land = 255;
    pub const dry: Floor = @bitCast(@as(u32, 0xffff_ffff));
};
/// a tile of nothing but water has no upper map cell: there lies how many px its corners are from
/// the bank, as a `Floor`, this many at most: `Cell.present` stays off
pub const bank_most = 48;

/// the drawn strokes of all water (agent/workfiles/art/world/water.py), square frames side by side
pub const strokes_at = [2]u32{ 170, second_page_row + 4 };
pub const strokes_tiles = [2]u32{ 16, 4 };

/// art px what stands in the water sinks a step of its depth
pub const sunk_px = 0.52;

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
    // a flat piece of the land, where the tide may lie over it
    sinks: bool = false,
    // the px of a standing sprite that are under water, from its feet up
    dip: u5 = 0,
};
/// his face always stays over the water
pub const max_dip = 10;

// the widest and tallest sprite in tiles
pub const max_sprite_tiles = (1 << @bitSizeOf(@FieldType(Quad, "w_tiles"))) - 1;

// the scene's tint varying: the sprite's solid tint (Size.tint) in the low 4 bits, its status
// tint (Cell.tint) from this bit up
pub const status_shift = 4;
// and the cell's mix above that
pub const mix_shift = 7;
pub const mix_whole = 16;
/// no share: the whole sprite in the look `Remaps.stiff`
pub const mix_stiff = 31;
// over the mix: the cell turns into shade by it (`Cell.shimmer`), it has no second look
pub const fades_shift = 12;
// over that: it is drawn in shade (`shade_drawn` of a flat piece of the land)
pub const shade_drawn_shift = 13;
pub const fade_rows = 16;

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
        const size: u32 = @bitCast(Size{ .feet_x = x, .feet_up = -32, .second_page = true });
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
    try std.testing.expect(!s.raises);
    const day = PackedLight.of(.{ .x = 0, .y = 0, .radius = 9, .color = raises });
    try std.testing.expect(@as(Shape, @bitCast(day.shape)).raises);
    try std.testing.expectEqual(0, day.luma);
    try std.testing.expectEqual(16, @sizeOf(PackedLight));
}

test "the warm and tint maps pack 4 bits per index, 16 bytes a map" {
    const std = @import("std");
    var t: [16]u4 = undefined;
    for (&t, 0..) |*v, i| v.* = @intCast(15 - i);
    var tints: [tints_max][16]u4 = @splat(std.simd.iota(u4, 16));
    tints[2] = t;
    const r = Remaps.of(&t, &tints, &t, &t);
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
    try std.testing.expectEqual(r.warm, r.mix);
    try std.testing.expectEqual(16 * (3 + tints_max), @sizeOf(Remaps));
}

/// the second page's tile rows from here on hold no tiles: a world sprite's cell there names a body
/// of the store (sheet/body_runs.zig), row by row, the numbers past the last row by its frames,
/// then by its sway: a body has one frame and no wind moves it; the renderer turns it into the spot
/// it lies in (sheet/Live.zig) before a shader reads either
const body_row = 128;
/// tiles across the sheet
pub const page_tiles_wide = 256;
const bodies_a_round = (256 - body_row) * page_tiles_wide;
const calm_rounds = 1 << @bitSizeOf(@FieldType(Cell, "frames_minus1"));
pub const max_bodies = 2 * calm_rounds * bodies_a_round;
/// a body's number
pub const BodyId = @import("std").math.IntFittingRange(0, max_bodies - 1);

/// the body a sprite shows, null: art of the sheet
pub fn body_of(s: Sprite) ?BodyId {
    const kinds: Size = .{ .w = 0, .h = 0, .second_page = true, .screen = true, .block = true };
    const world: Size = .{ .w = 0, .h = 0, .second_page = true };
    if (s.size & @as(u32, @bitCast(kinds)) != @as(u32, @bitCast(world))) return null;
    const cell: Cell = @bitCast(s.cell);
    if (cell.ty < body_row) return null;
    const in_round = @as(BodyId, cell.ty - body_row) * page_tiles_wide + cell.tx;
    const round = @as(BodyId, @intFromBool(cell.sway)) * calm_rounds + cell.frames_minus1;
    return round * bodies_a_round + in_round;
}

pub fn body_cell(id: BodyId) Cell {
    const round = id / bodies_a_round;
    return .{
        .tx = @truncate(id),
        .ty = @intCast(body_row + id % bodies_a_round / page_tiles_wide),
        .frames_minus1 = @intCast(round % calm_rounds),
        .sway = round >= calm_rounds,
    };
}

pub fn body_sprite(x: f32, y: f32, id: BodyId, w: u6, h: u6) Sprite {
    const size: Size = .{ .w = w, .h = h, .second_page = true };
    return .{ .x = x, .y = y, .cell = @bitCast(body_cell(id)), .size = @bitCast(size) };
}

test "every body's number comes back from its sprite, whatever else the view sets on it" {
    const std = @import("std");
    try std.testing.expect(max_bodies >= 262144);
    for (0..max_bodies) |n| {
        const id: BodyId = @intCast(n);
        var sprite = body_sprite(3, 4, id, 2, 2);
        try std.testing.expectEqual(id, body_of(sprite).?);
        const marks: Cell = .{
            .tx = 0,
            .ty = 0,
            .axis_y = true,
            .flip = true,
            .ticks = mix_stiff,
            .tint = tints_max - 1,
            .shimmer = true,
            .glow = true,
        };
        sprite.cell |= @bitCast(marks);
        try std.testing.expectEqual(id, body_of(sprite).?);
    }
}
