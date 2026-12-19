//! px view: a scaled or repeated preview of a grid

const std = @import("std");
const png = @import("png");
const palette = @import("palette");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const art = @import("art");
const image = @import("image");

pub fn preview(gpa: std.mem.Allocator, g: art.Grid, scale: usize, repeat: usize) !png.Rgba {
    const w = g.w * repeat * scale;
    const h = g.h * repeat * scale;
    const img: png.Rgba = .{
        .w = @intCast(w),
        .h = @intCast(h),
        .px = try gpa.alloc(u8, w * h * 4),
    };
    for (0..h) |y| for (0..w) |x| {
        const i = g.at(x / scale % g.w, y / scale % g.h);
        const clear = i == 0 or i == art.Grid.hole;
        img.at(x, y).* = if (clear) image.palette.rgba_of(0) else image.palette.rgba_of(
            @intCast(i),
        );
    };
    return img;
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    var rest: []const []const u8 = &.{};
    const grid = try ctx.area(words, &rest);
    if (rest.len == 0) return error.Usage;
    const scale = if (rest.len > 1) try art.cli.number(usize, rest[1]) else 4;
    const repeat = if (rest.len > 2) try art.cli.number(usize, rest[2]) else 1;
    const p = try preview(ctx.arena, grid, scale, repeat);
    try image.file.write_png(ctx.io, ctx.arena, rest[0], p);
    try out.print("wrote {s} {d}x{d}\n", .{ rest[0], p.w, p.h });
}

test "preview scales and repeats" {
    const gpa = std.testing.allocator;
    var px = [_]u8{ 0, 15 };
    const p = try preview(gpa, .{ .w = 2, .h = 1, .px = &px }, 2, 2);
    defer gpa.free(p.px);
    try std.testing.expectEqual(@as(u32, 8), p.w);
    try std.testing.expectEqual(image.palette.rgba_of(0), p.at(1, 0).*);
    try std.testing.expectEqual(image.palette.rgba_of(15), p.at(2, 3).*);
    try std.testing.expectEqual(image.palette.rgba_of(0), p.at(4, 0).*);
}

test "preview shows only clear pixels or palette colors, never an opaque off palette color" {
    const gpa = std.testing.allocator;
    var px: [palette.rgb.len + 1]u8 = undefined;
    for (px[0..palette.rgb.len], 0..) |*v, i| v.* = @intCast(i);
    px[palette.rgb.len] = art.Grid.hole;
    const g: art.Grid = .{ .w = px.len, .h = 1, .px = &px };
    const p = try preview(gpa, g, 1, 1);
    defer gpa.free(p.px);
    for (0..px.len) |x| {
        const shown = p.at(x, 0).*;
        if (shown[3] == 0) {
            try std.testing.expect(px[x] == 0 or px[x] == art.Grid.hole);
        } else {
            _ = try image.palette.index_of(&shown);
        }
    }
    try std.testing.expectEqual(@as(u8, 0), p.at(px.len - 1, 0)[3]);
}

pub const commands = [_]PxCommand{
    .{
        .name = "view",
        .args = "<area> <out.png> [scale] [repeat]",
        .help = "preview: scaled (4), repeated n x n (1)",
        .run = command,
    },
};
