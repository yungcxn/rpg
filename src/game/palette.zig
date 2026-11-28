// the only 16 colors of the game. art pixels are 4 bit indices into this table, 0 is clear.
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
