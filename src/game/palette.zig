// the game's 32 colors (the user 2026-12-02): the user's 16 at indices 0..15 (the base, the
// 16 color mode), then 16 distinct new hues (reds, water, golds, violets, one deep green,
// jade, ochre, cobalt, umber) for materials and accents. art pixels are 5 bit indices into
// this table, 0 is clear.
pub const Color = enum(u5) {
    clear,
    ink,
    wine,
    navy,
    red,
    rust,
    green,
    orange,
    lime,
    sand,
    purple,
    blue,
    pink,
    sky,
    peach,
    snow,
    scarlet,
    blood,
    magenta,
    ochre,
    jade,
    cyan,
    deepsea,
    gold,
    lemon,
    indigo,
    violet,
    lilac,
    cream,
    forest,
    cobalt,
    umber,
};

// 0xRRGGBB, indexed by `Color`
pub const rgb = [32]u32{
    0x000000,
    0x0a080d,
    0x4d2536,
    0x373461,
    0xd41c3d,
    0x9e5252,
    0x3f9e59,
    0xf2825c,
    0x88c44d,
    0xffc76e,
    0x782c96,
    0x4854a8,
    0xd4689a,
    0x7199d9,
    0xf7aaa8,
    0xdfe9f5,
    // scarlet: sparks, hits, the robot's hot lamp
    0xff4a2a,
    // blood: blood, embers, robot rust
    0x8c0f2a,
    // magenta: flowers, claws, wolf tips
    0xe8209a,
    // ochre: chests, straw, lantern frames, brass
    0xb86e00,
    // jade: magic, the spell's nova and bolt
    0x20c49a,
    // cyan: water, rain, the saber, magic light
    0x4fe0f5,
    // deepsea: deep water
    0x005f73,
    // gold: sunflowers, coins, brass, gold hearts
    0xf0a800,
    // lemon: lamp light, sunflower petals, sparks
    0xfff03c,
    // indigo: the player's trousers, robot shell shade
    0x4b2ac8,
    // violet: magic, the wolf's tips
    0xa040ff,
    // lilac: ui borders
    0xc99be8,
    // cream: warm highlights, embers
    0xfff0b8,
    // forest: the one new green: robot moss, the apple leaf
    0x12703c,
    // cobalt: mana, the robot's shell, the car
    0x2a5cff,
    // umber: wood, leather, the wolf's fur
    0x7a3f10,
};

// lighting ramps: each color's darker (cooler) and lighter (warmer) neighbour, hue shifted
// like pixel art shading. indexed by `Color`.
pub const Ramp = struct { down: Color, up: Color };
pub const ramps = [32]Ramp{
    .{ .down = .clear, .up = .clear },
    .{ .down = .ink, .up = .navy },
    .{ .down = .ink, .up = .rust },
    .{ .down = .ink, .up = .blue },
    .{ .down = .wine, .up = .orange },
    .{ .down = .wine, .up = .orange },
    .{ .down = .navy, .up = .lime },
    .{ .down = .rust, .up = .sand },
    .{ .down = .green, .up = .sand },
    .{ .down = .orange, .up = .snow },
    .{ .down = .wine, .up = .pink },
    .{ .down = .navy, .up = .sky },
    .{ .down = .purple, .up = .peach },
    .{ .down = .blue, .up = .snow },
    .{ .down = .pink, .up = .snow },
    .{ .down = .sky, .up = .snow },
    .{ .down = .red, .up = .orange },
    .{ .down = .wine, .up = .red },
    .{ .down = .purple, .up = .pink },
    .{ .down = .umber, .up = .gold },
    .{ .down = .forest, .up = .cyan },
    .{ .down = .deepsea, .up = .snow },
    .{ .down = .navy, .up = .cyan },
    .{ .down = .orange, .up = .lemon },
    .{ .down = .gold, .up = .cream },
    .{ .down = .navy, .up = .violet },
    .{ .down = .purple, .up = .lilac },
    .{ .down = .violet, .up = .snow },
    .{ .down = .sand, .up = .snow },
    .{ .down = .navy, .up = .green },
    .{ .down = .indigo, .up = .sky },
    .{ .down = .wine, .up = .rust },
};

// how each color looks in warm (lantern) light, indexed by `Color`
pub const warm = [32]Color{
    .clear,  .wine,   .rust, .wine,   .orange, .orange, .rust,   .sand,
    .orange, .peach,  .wine, .purple, .peach,  .peach,  .sand,   .peach,
    .orange, .red,    .pink, .orange, .lime,   .peach,  .purple, .sand,
    .cream,  .purple, .pink, .peach,  .peach,  .rust,   .purple, .rust,
};

// colors that shine in glowing cells (sunflower heads, water sparkles) regardless of light
pub const glowing = [_]Color{ .sand, .orange, .snow, .scarlet, .gold, .lemon, .cream };

// the in game color modes (art.Colors, key p): 16 clamps the new colors to the user's 16
// (the nearest in oklab; by hand scarlet to red, cyan to sky, so sparks stay red and water
// blue), 8 then clamps the 16 to ink navy red orange sand lime green snow (the nearest; by
// hand sky to snow; both greens stay, so grass keeps its shade and night stays navy). a mode
// swaps the palette, ramp and warm tables, never the sheet. indexed from scarlet
pub const clamp16 = [16]Color{
    .red,  .wine, .pink,   .rust, .lime, .sky,   .blue, .sand,
    .sand, .blue, .purple, .sky,  .snow, .green, .blue, .rust,
};
// indexed by the 16 base colors
pub const clamp8 = [16]Color{
    .clear, .ink,  .navy, .navy, .red,    .red,  .green,  .orange,
    .lime,  .sand, .navy, .navy, .orange, .snow, .orange, .snow,
};
