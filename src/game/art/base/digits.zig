//! the hit numbers' digit faces: their px, the heights each is drawn at, their sheet cells

// a leaf: the derive step (tool/derive/digits.zig) draws every face at every height from here and
// the game (view/fight/numbers.zig) finds the cells the same way, so one edit moves both; per
// face and height a tile row from `tx`, `ty`: digit d's glyph at tx + 2d, its ink outline at
// tx + 2d + 1; the glyph's px sit 1 px in from the tile's top left, so the outline fits
pub const tx = 180;
pub const ty = 84;

pub const Face = enum(u2) {
    small,
    middle,
    large,
};

pub const Shape = struct {
    w: u8,
    h: u8,
    // every height the face is drawn at: squashed by the odometer's roll, stretched by stretch
    heights: []const u8,
    px: [10][]const u8,
};

// small 3x5; middle the font's digits (agent/workfiles/art/ui/font_b.txt); large their bold
pub const shapes = [_]Shape{
    .{ .w = 3, .h = 5, .heights = &.{ 1, 3, 5, 7, 9, 11 }, .px = .{
        ".#.#.##.##.#.#.", ".#.##..#..#.###", "##...#.#.#..###", "##...#.#...###.",
        "#.##.####..#..#", "####..##...###.", ".###..##.#.#.#.", "###..#.#..#..#.",
        ".#.#.#.#.#.#.#.", ".#.#.#.##..###.",
    } },
    .{ .w = 4, .h = 7, .heights = &.{ 1, 3, 5, 7 }, .px = .{
        ".##.#..##.####.##..##..#.##.", ".#..##...#...#...#...#..###.",
        ".##.#..#...#..#..#..#...####", "###....#...#.##....#...####.",
        "#..##..##..#####...#...#...#", "#####...#...###....#...####.",
        ".##.#...#...###.#..##..#.##.", "####...#...#..#..#...#...#..",
        ".##.#..##..#.##.#..##..#.##.", ".##.#..##..#.###...#...#.##.",
    } },
    .{ .w = 5, .h = 7, .heights = &.{ 1, 3, 5, 7 }, .px = .{
        ".###.##.####.####.####.####.##.###.", ".##..###...##...##...##...##..####.",
        ".###.##.##...##..##..##..##...#####", "####....##...##.###....##...######.",
        "##.####.####.#######...##...##...##", "#######...##...####....##...######.",
        ".###.##...##...####.##.####.##.###.", "#####...##...##..##..##...##...##..",
        ".###.##.####.##.###.##.####.##.###.", ".###.##.####.##.####...##...##.###.",
    } },
};

pub const rows = rows: {
    var n: usize = 0;
    for (shapes) |each| n += each.heights.len;
    break :rows n;
};
pub const tiles_w = 20;

fn first_row(face: Face) usize {
    var n: usize = 0;
    for (shapes[0..@backingInt(face)]) |each| n += each.heights.len;
    return n;
}

pub fn shape(face: Face) Shape {
    return shapes[@backingInt(face)];
}

/// the tile of digit `d` of `face` drawn `height` px tall (one of its heights), its outline's
/// one to the right
pub fn tile(face: Face, height: u8, d: u8) [2]u16 {
    const heights = shape(face).heights;
    const at = for (heights, 0..) |h, k| {
        if (h == height) break k;
    } else unreachable;
    return .{ tx + 2 * @as(u16, d), @intCast(ty + first_row(face) + at) };
}

/// the drawn px at column x, row y of digit `d` drawn `height` px tall: a squash samples the
/// rows evenly, a stretch keeps the top and bottom rows and draws the middle ones taller
pub fn inked(face: Face, d: u8, height: u8, x: usize, y: usize) bool {
    const s = shape(face);
    const squashed = (2 * y + 1) * s.h / (2 * @as(usize, height));
    const stretched = 1 + (y -| 1) * (s.h - 2) / (height - 2);
    const row: usize = if (height <= s.h) squashed else switch (y) {
        0 => 0,
        else => if (y + 1 == height) s.h - 1 else stretched,
    };
    return s.px[d][row * s.w + x] == '#';
}

test "every face has ten digits of its size, the heights rise and fit a tile with the outline" {
    const std = @import("std");
    for (shapes) |s| {
        for (s.px) |px| try std.testing.expectEqual(@as(usize, s.w) * s.h, px.len);
        for (s.heights, 0..) |h, k| {
            try std.testing.expect(h + 2 <= 16);
            if (k > 0) try std.testing.expect(h > s.heights[k - 1]);
        }
        try std.testing.expect(std.mem.indexOfScalar(u8, s.heights, s.h) != null);
    }
    try std.testing.expect(rows <= 16);
}

test "a face at its own height is its px; a stretch keeps the ends, a squash keeps rows in order" {
    const std = @import("std");
    for (std.enums.values(Face)) |face| {
        const s = shape(face);
        for (0..10) |d| for (0..s.h) |y| for (0..s.w) |x| {
            const want = s.px[d][y * s.w + x] == '#';
            try std.testing.expectEqual(want, inked(face, @intCast(d), s.h, x, y));
        };
    }
    try std.testing.expect(inked(.small, 7, 11, 0, 0));
    try std.testing.expect(inked(.small, 1, 11, 0, 10));
    try std.testing.expectEqual([2]u16{ tx + 4, ty + 6 + 2 }, tile(.middle, 5, 2));
}
