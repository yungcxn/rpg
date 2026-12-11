//! the game palette as rgba and back to indices

const std = @import("std");
const palette = @import("palette");
const png = @import("png");
const Grid = @import("Grid.zig");

// FIXME: index_of is tools/sheet.zig color_index again (alpha 0 is 0, else exact palette rgb):
// one function the sheet bake and the art tools share
pub fn index_of(p: *const [4]u8) !u8 {
    if (p[3] == 0) return 0;
    const c = @as(u32, p[0]) << 16 | @as(u32, p[1]) << 8 | p[2];
    for (palette.rgb[1..], 1..) |v, i| if (v == c and p[3] == 255) return @intCast(i);
    return error.ColorNotInPalette;
}

pub fn rgba_of(i: u8) [4]u8 {
    if (i == 0) return .{ 0, 0, 0, 0 };
    const c = palette.rgb[i];
    return .{ @truncate(c >> 16), @truncate(c >> 8), @truncate(c), 255 };
}

/// a png region (px x, y, w, h) as palette indices
pub fn grid_of(gpa: std.mem.Allocator, img: png.Rgba, region: [4]usize) !Grid {
    const x0, const y0, const w, const h = region;
    if (x0 + w > img.w or y0 + h > img.h) return error.OutsideSheet;
    const px = try gpa.alloc(u8, w * h);
    for (0..h) |y| for (0..w) |x| {
        px[y * w + x] = try index_of(img.at(x0 + x, y0 + y));
    };
    return .{ .w = w, .h = h, .px = px };
}

// FIXME: one caller (agent/tools/film.zig): a helper of film, not of the palette
pub fn opaque_of(i: u8) [4]u8 {
    var p = rgba_of(i);
    p[3] = 255;
    return p;
}

test "index_of reads back what rgba_of wrote, clear is 0, opaque_of keeps the color" {
    for (0..palette.rgb.len) |i| {
        const p = rgba_of(@intCast(i));
        try std.testing.expectEqual(@as(u8, @intCast(i)), try index_of(&p));
        try std.testing.expectEqual(@as(u8, 255), opaque_of(@intCast(i))[3]);
        try std.testing.expectEqualSlices(u8, p[0..3], opaque_of(@intCast(i))[0..3]);
    }
}
