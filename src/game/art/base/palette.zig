//! the only 16 colors of the game; art pixels are 4 bit indices into this table

pub const Color = enum(u4) {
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
};

// 0xRRGGBB, indexed by `Color`
pub const rgb = [16]u32{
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
};

// lighting ramps: each color's darker (cooler) and lighter (warmer)
// neighbour, hue shifted like pixel art shading. indexed by `Color`
pub const Ramp = struct { down: Color, up: Color };
pub const ramps = [16]Ramp{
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
};

// the vampire's coat by day (kb/design/forms.txt, his body levels): drawn violet, as it is at
// night, it is plum in the light, all else stays: no other px of his is purple. indexed by `Color`
pub const day_coat = blk: {
    var out: [16]Color = undefined;
    for (&out, 0..) |*to, i| to.* = @fromBackingInt(@intCast(i));
    out[@backingInt(Color.purple)] = .wine;
    break :blk out;
};

// status tints (kb/design/combat.txt status tints) and the hurt flash: each color of a tinted
// sprite swaps for another of the 16, by the tint's map. a cell carries one in 3 bits (Cell.tint),
// none draws it as is
pub const Tint = enum(u3) { none, cold, poison, grime, burn, charge, dark, flash };

// slowed (the moon's mist) one step toward sky and blue: warm hues go to their cold neighbour,
// the cold ones and the extremes stay. indexed by `Color`
pub const cold = [16]Color{
    .clear, .ink,  .navy, .navy, .purple, .purple, .blue, .pink,
    .green, .snow, .blue, .blue, .purple, .sky,    .snow, .snow,
};

// poisoned (Fallow's cuts) toward green: hues to green, light ones to lime; the darks, purple
// and the snow glints stay. indexed by `Color`
pub const poison = [16]Color{
    .clear, .ink,  .wine,   .navy,  .green, .green, .green, .lime,
    .lime,  .lime, .purple, .green, .green, .lime,  .lime,  .snow,
};

// gunked (Dreck's grime) one step toward rust and wine: lights to sand and peach, hues to their
// dirty brown, the darks deeper; the snow glints stay. indexed by `Color`
pub const grime = [16]Color{
    .clear,  .ink,    .wine, .ink,  .wine, .wine, .rust, .rust,
    .orange, .orange, .wine, .navy, .red,  .sand, .sand, .snow,
};

// burning (the fire scroll) toward the fire: hues to red and orange, lights to sand and peach,
// the darks to wine; ink and the snow glints stay. indexed by `Color`
pub const burn = [16]Color{
    .clear, .ink,   .red,  .wine, .orange, .orange, .rust,  .sand,
    .sand,  .peach, .wine, .rust, .orange, .sand,   .peach, .snow,
};

// charged (the thunder scroll) one step lighter toward the spark: hues to sky and sand, the
// lights to snow, the darks to blue and purple; ink stays. indexed by `Color`
pub const charge = [16]Color{
    .clear, .ink,  .purple, .blue, .pink, .sand, .sky,  .sand,
    .snow,  .snow, .blue,   .sky,  .snow, .snow, .snow, .snow,
};

// stunned (Shears' Snap shut), its lamp out: every color one step darker, the lights dimmed to
// their shade, the darks to navy and wine; ink stays. indexed by `Color`
pub const dark = [16]Color{
    .clear, .ink,    .wine, .navy, .wine,   .wine, .navy, .rust,
    .green, .orange, .navy, .navy, .purple, .blue, .sand, .sky,
};

// stiff with fear: no warmth left, cold stone in its own light and shade. indexed by `Color`
pub const stiff = [16]Color{
    .clear, .ink,  .ink,  .navy, .navy, .ink,  .navy, .navy,
    .blue,  .blue, .navy, .navy, .navy, .blue, .blue, .sky,
};

// the hurt flash on what the body holds: every color snow, ink stays; the baked flash bodies
// (px shot flash) also clear their inner ink lines, which no color map can
pub const flash = [16]Color{
    .clear, .ink,  .snow, .snow, .snow, .snow, .snow, .snow,
    .snow,  .snow, .snow, .snow, .snow, .snow, .snow, .snow,
};

pub fn map_of(tint: Tint) [16]Color {
    return switch (tint) {
        .none => same: {
            var out: [16]Color = undefined;
            for (&out, 0..) |*o, i| o.* = @fromBackingInt(@as(u4, @intCast(i)));
            break :same out;
        },
        .cold => cold,
        .poison => poison,
        .grime => grime,
        .burn => burn,
        .charge => charge,
        .dark => dark,
        .flash => flash,
    };
}

// what is torn out of the ground where no grass grows: all is drawn as on the lawn, its greens
// are that ground's own there. indexed by `Color`
pub const bare_ground = blk: {
    var map = map_of(.none);
    map[@backingInt(Color.lime)] = .sand;
    map[@backingInt(Color.green)] = .orange;
    break :blk map;
};

// torn or combed grass in the lawn's own green would not be seen on it: its light tone, indexed
// by `Color`
pub const on_lawn = blk: {
    var map = map_of(.none);
    map[@backingInt(Color.green)] = .lime;
    break :blk map;
};

// how each color looks in warm (lantern) light: its warm neighbour, reddish to yellowish
// indexed by `Color`; lit pixels dither toward it by the warm light's share
pub const warm = [16]Color{
    .clear,  .wine,  .rust, .wine,   .orange, .orange, .rust, .sand,
    .orange, .peach, .wine, .purple, .peach,  .peach,  .sand, .peach,
};

// colors that shine in glowing cells (sunflower heads, water sparkles) regardless of light
pub const glowing = [_]Color{ .sand, .orange, .snow };
