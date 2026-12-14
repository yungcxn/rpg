//! the game palette as rgba and back to indices

const std = @import("std");
const palette = @import("palette");

pub fn index_of(rgba: *const [4]u8) !u8 {
    if (rgba[3] == 0) return 0;
    const rgb = @as(u32, rgba[0]) << 16 | @as(u32, rgba[1]) << 8 | rgba[2];
    for (palette.rgb[1..], 1..) |known, i| if (known == rgb and rgba[3] == 255) return @intCast(i);
    return error.ColorNotInPalette;
}

pub fn rgba_of(i: u8) [4]u8 {
    if (i == 0) return .{ 0, 0, 0, 0 };
    const rgb = palette.rgb[i];
    return .{ @truncate(rgb >> 16), @truncate(rgb >> 8), @truncate(rgb), 255 };
}

test "index_of reads back what rgba_of wrote; clear is 0, other colours or alphas fail" {
    for (0..palette.rgb.len) |i| {
        const rgba = rgba_of(@intCast(i));
        try std.testing.expectEqual(@as(u8, @intCast(i)), try index_of(&rgba));
    }
    try std.testing.expectEqual(@as(u8, 0), try index_of(&.{ 1, 2, 3, 0 }));
    try std.testing.expectError(error.ColorNotInPalette, index_of(&.{ 1, 2, 3, 255 }));
    var half = rgba_of(15);
    half[3] = 128;
    try std.testing.expectError(error.ColorNotInPalette, index_of(&half));
}
