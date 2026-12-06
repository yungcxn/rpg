//! px view: a scaled or repeated preview of a grid

const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const cli = @import("../cli.zig");
const Grid = @import("../Grid.zig");
const image_file = @import("../image_file.zig");
const palette_rgba = @import("../palette_rgba.zig");
const Ctx = @import("Ctx.zig");

pub fn preview(gpa: std.mem.Allocator, g: Grid, scale: usize, repeat: usize) !png.Rgba {
    const w = g.w * repeat * scale;
    const h = g.h * repeat * scale;
    const img: png.Rgba = .{
        .w = @intCast(w),
        .h = @intCast(h),
        .px = try gpa.alloc(u8, w * h * 4),
    };
    for (0..h) |y| for (0..w) |x| {
        const i = g.at(x / scale % g.w, y / scale % g.h);
        const clear = i == 0 or i == Grid.hole;
        img.at(x, y).* = if (clear) palette_rgba.rgba_of(0) else palette_rgba.rgba_of(@intCast(i));
    };
    return img;
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    if (rest.len == 0) return error.Usage;
    const scale = if (rest.len > 1) try cli.number(usize, rest[1]) else 4;
    const repeat = if (rest.len > 2) try cli.number(usize, rest[2]) else 1;
    const p = try preview(ctx.arena, grid, scale, repeat);
    try image_file.write_png(ctx.io, ctx.arena, rest[0], p);
    try out.print("wrote {s} {d}x{d}\n", .{ rest[0], p.w, p.h });
}

test "preview scales and repeats" {
    const gpa = std.testing.allocator;
    var px = [_]u8{ 0, 15 };
    const p = try preview(gpa, .{ .w = 2, .h = 1, .px = &px }, 2, 2);
    defer gpa.free(p.px);
    try std.testing.expectEqual(@as(u32, 8), p.w);
    try std.testing.expectEqual(palette_rgba.rgba_of(0), p.at(1, 0).*);
    try std.testing.expectEqual(palette_rgba.rgba_of(15), p.at(2, 3).*);
    try std.testing.expectEqual(palette_rgba.rgba_of(0), p.at(4, 0).*);
}

test "preview shows only clear pixels or palette colors, never an opaque off palette color" {
    const gpa = std.testing.allocator;
    var px: [palette.rgb.len + 1]u8 = undefined;
    for (px[0..palette.rgb.len], 0..) |*v, i| v.* = @intCast(i);
    px[palette.rgb.len] = Grid.hole;
    const g: Grid = .{ .w = px.len, .h = 1, .px = &px };
    const p = try preview(gpa, g, 1, 1);
    defer gpa.free(p.px);
    for (0..px.len) |x| {
        const shown = p.at(x, 0).*;
        if (shown[3] == 0) {
            try std.testing.expect(px[x] == 0 or px[x] == Grid.hole);
        } else {
            _ = try palette_rgba.index_of(&shown);
        }
    }
    try std.testing.expectEqual(@as(u8, 0), p.at(px.len - 1, 0)[3]);
}
