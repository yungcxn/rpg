//! flat normals at height 0 under the drawn px of assets/derived.txt's rects

const std = @import("std");
const png = @import("png");
const Rect = @import("Rect.zig");

// particles and tiny art cast no shadow
const flat_normal = [4]u8{ 128, 128, 255, 1 };

// `flatnormals <tx> <ty> <w> <h>` lines, # comments
pub fn rects(arena: std.mem.Allocator, text: []const u8) ![]Rect {
    var list: std.ArrayList(Rect) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (line.len == 0 or line[0] == '#') continue;
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        if (!std.mem.eql(u8, words.next().?, "flatnormals")) return error.BadDerivedLine;
        var n: [4]usize = undefined;
        for (&n) |*v| v.* = try std.fmt.parseInt(usize, words.next() orelse
            return error.BadDerivedLine, 10);
        try list.append(arena, Rect.tiles(n[0], n[1], n[2], n[3]));
    }
    return list.toOwnedSlice(arena);
}

pub fn flatten(sheet: png.Rgba, normals: png.Rgba, r: Rect) void {
    for (r.y..r.y + r.h) |y| for (r.x..r.x + r.w) |x| {
        if (sheet.at(x, y)[3] != 0) normals.at(x, y).* = flat_normal;
    };
}

test "flat normals only under drawn px, the rects by tiles" {
    var s = [_]u8{ 0, 0, 0, 0, 9, 9, 9, 255 };
    var m: [8]u8 = @splat(0);
    const sheet: png.Rgba = .{ .w = 2, .h = 1, .px = &s };
    const normals: png.Rgba = .{ .w = 2, .h = 1, .px = &m };
    flatten(sheet, normals, .{ .x = 0, .y = 0, .w = 2, .h = 1 });
    try std.testing.expectEqualSlices(u8, &(.{ 0, 0, 0, 0 } ++ flat_normal), &m);
    const found = try rects(std.testing.allocator, "# c\nflatnormals 1 2 3 4\n");
    defer std.testing.allocator.free(found);
    try std.testing.expectEqual(Rect.tiles(1, 2, 3, 4), found[0]);
}
