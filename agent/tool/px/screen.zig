//! px shots: game screenshots (ctl shot pngs) cut into a zoomed strip

const std = @import("std");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const art = @import("art");
const image = @import("image");

// a size crop at `at` of a shot into the strip at column x0; px outside the shot stay clear
fn crop(shot: png.Rgba, at: [2]usize, size: [2]usize, strip: png.Rgba, x0: usize) void {
    for (0..size[1]) |y| for (0..size[0]) |x| {
        const sx = at[0] + x;
        const sy = at[1] + y;
        const inside = sx < shot.w and sy < shot.h;
        strip.at(x0 + x, y).* = if (inside) shot.at(sx, sy).* else .{ 0, 0, 0, 0 };
    };
}

test "shots: a crop lands at its column, outside the shot clear" {
    var shot_px = [_]u8{ 1, 2, 3, 255, 4, 5, 6, 255, 7, 8, 9, 255, 10, 11, 12, 255 };
    const shot: png.Rgba = .{ .w = 2, .h = 2, .px = &shot_px };
    var px: [2 * 2 * 2 * 4]u8 = undefined;
    const strip: png.Rgba = .{ .w = 4, .h = 2, .px = &px };
    crop(shot, .{ 1, 1 }, .{ 2, 2 }, strip, 2);
    try std.testing.expectEqualSlices(u8, &.{ 10, 11, 12, 255 }, strip.at(2, 0));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 0, 0 }, strip.at(3, 1));
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    if (words.len < 6) return error.Usage;
    const at = [2]usize{ try art.cli.number(usize, words[1]), try art.cli.number(usize, words[2]) };
    const by = std.mem.indexOfScalar(u8, words[3], 'x');
    const size = if (by) |k|
        [2]usize{
            try art.cli.number(usize, words[3][0..k]),
            try art.cli.number(usize, words[3][k + 1 ..]),
        }
    else
        @as([2]usize, @splat(try art.cli.number(usize, words[3])));
    const zoom = try art.cli.number(usize, words[4]);
    const frames = words[5..];
    const strip: png.Rgba = .{
        .w = @intCast(size[0] * frames.len),
        .h = @intCast(size[1]),
        .px = try arena.alloc(u8, size[0] * size[1] * frames.len * 4),
    };
    for (frames, 0..) |path, f| {
        crop(try image.file.read_png(io, arena, path), at, size, strip, f * size[0]);
    }
    const big: png.Rgba = .{
        .w = strip.w * @as(u32, @intCast(zoom)),
        .h = strip.h * @as(u32, @intCast(zoom)),
        .px = try arena.alloc(u8, strip.px.len * zoom * zoom),
    };
    for (0..big.h) |y| for (0..big.w) |x| {
        big.at(x, y).* = strip.at(x / zoom, y / zoom).*;
    };
    try image.file.write_png(io, arena, words[0], big);
    try out.print("wrote {s} {d}x{d}\n", .{ words[0], big.w, big.h });
    return;
}

pub const commands = [_]PxCommand{
    .{
        .name = "shots",
        .args = "<out.png> <x> <y> <size|WxH> <zoom> <in.png>...",
        .help =
        \\a review strip from game shots (ctl shot): a size x size (or W x H) crop at x, y of
        \\each frame, side by side, zoomed (nearest; review pages want 1)
        ,
        .run = command,
    },
};
