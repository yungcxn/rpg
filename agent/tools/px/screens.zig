//! px shots: game screenshots (ppm, as the game's golden shots write them) cut into a zoomed strip

const std = @import("std");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const art = @import("art");
const image = @import("image");

fn ppm_crop(ppm: []const u8, at: [2]usize, size: [2]usize, strip: png.Rgba, x0: usize) !void {
    var fields: [4]usize = undefined;
    var i: usize = 0;
    for (&fields, 0..) |*f, k| {
        while (i < ppm.len and std.ascii.isWhitespace(ppm[i])) i += 1;
        const start = i;
        while (i < ppm.len and !std.ascii.isWhitespace(ppm[i])) i += 1;
        const word = ppm[start..i];
        if (k == 0 and !std.mem.eql(u8, word, "P6")) return error.NotPpm;
        f.* = if (k == 0) 0 else try std.fmt.parseInt(usize, word, 10);
    }
    i += 1;
    const w = fields[1];
    const h = fields[2];
    if (fields[3] != 255 or ppm.len < i + w * h * 3) return error.NotPpm;
    for (0..size[1]) |y| for (0..size[0]) |x| {
        const sx = at[0] + x;
        const sy = at[1] + y;
        const dest = strip.at(x0 + x, y);
        if (sx >= w or sy >= h) {
            dest.* = .{ 0, 0, 0, 0 };
            continue;
        }
        const src = ppm[i + (sy * w + sx) * 3 ..][0..3];
        dest.* = .{ src[0], src[1], src[2], 255 };
    };
}

test "shots: a ppm crop lands at its column, outside the frame clear" {
    const ppm = "P6\n2 2\n255\n" ++ [_]u8{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 };
    var px: [2 * 2 * 2 * 4]u8 = undefined;
    const strip: png.Rgba = .{ .w = 4, .h = 2, .px = &px };
    try ppm_crop(ppm, .{ 1, 1 }, .{ 2, 2 }, strip, 2);
    try std.testing.expectEqualSlices(u8, &.{ 10, 11, 12, 255 }, strip.at(2, 0));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 0, 0 }, strip.at(3, 1));
    @memset(&px, 7);
    try ppm_crop(ppm, .{ 0, 1 }, .{ 2, 1 }, strip, 0);
    try std.testing.expectEqualSlices(u8, &.{ 7, 8, 9, 255 }, strip.at(0, 0));
    try std.testing.expectEqualSlices(u8, &.{ 7, 7, 7, 7 }, strip.at(0, 1));
    const p5 = "P5\n1 1\n255\n\x00";
    try std.testing.expectError(error.NotPpm, ppm_crop(p5, .{ 0, 0 }, .{ 1, 1 }, strip, 0));
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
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
        const ppm = try cwd.readFileAlloc(io, path, arena, .unlimited);
        try ppm_crop(ppm, at, size, strip, f * size[0]);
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

pub const commands = [_]Command{
    .{
        .name = "shots",
        .args = "<out.png> <x> <y> <size|WxH> <zoom> <in.ppm>...",
        .help =
        \\a review strip from game shots (ctl shot): a size x size (or W x H) crop at x, y of
        \\each frame, side by side, zoomed (nearest; review pages want 1)
        ,
        .run = command,
    },
};
