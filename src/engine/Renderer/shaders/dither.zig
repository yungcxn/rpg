//! the 4x4 ordered dither the cpu and the shaders share

// bayer ranks 0..15, 4 bits each, rows 0-1 and 2-3
const bayer4_rows = [2]u32{ 0x6E4C_A280, 0x5D7F_91B3 };

/// the bayer rank 0..15 of a px: below rank / 16 of the px a share keeps
pub fn bayer4(x: u32, y: u32) u32 {
    const i = (y & 1) * 4 + (x & 3);
    return bayer4_rows[y >> 1 & 1] >> @intCast(i * 4) & 15;
}

test "bayer4 is the classic 4x4 table and wraps every 4 px" {
    const table = [4][4]u32{
        .{ 0, 8, 2, 10 },
        .{ 12, 4, 14, 6 },
        .{ 3, 11, 1, 9 },
        .{ 15, 7, 13, 5 },
    };
    for (0..8) |y| for (0..8) |x| {
        const rank = bayer4(@intCast(x), @intCast(y));
        try @import("std").testing.expectEqual(table[y % 4][x % 4], rank);
    };
}
