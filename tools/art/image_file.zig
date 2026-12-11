//! reads and writes 8 bit rgba png files for the art and agent tools

const std = @import("std");
const png = @import("png");

// FIXME: not_rgba8 has no reader; read_png is tools/sheet.zig load again (read, decode, log the
// path): one in the image module (root FIXME.txt); the two tests below are png.zig's round trip
// through a temp file and a passed through error: they prove nothing png.zig does not, cut them
pub const not_rgba8 = "png not 8 bit rgba";

pub fn read_png(io: std.Io, gpa: std.mem.Allocator, path: []const u8) !png.Rgba {
    const bytes = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
    return png.decode(gpa, bytes) catch |err| {
        std.debug.print("{s}: {s}\n", .{ path, @errorName(err) });
        return err;
    };
}

pub fn write_png(io: std.Io, gpa: std.mem.Allocator, path: []const u8, img: png.Rgba) !void {
    const data = try png.encode(gpa, img);
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = data });
}

test "a png written reads back the same" {
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var path_buf: [128]u8 = undefined;
    const path = try std.fmt.bufPrint(&path_buf, ".zig-cache/tmp/{s}/a.png", .{tmp.sub_path});
    const px = try gpa.alloc(u8, 2 * 2 * 4);
    for (px, 0..) |*b, i| b.* = @intCast(i * 7);
    try write_png(io, gpa, path, .{ .w = 2, .h = 2, .px = px });
    const back = try read_png(io, gpa, path);
    try std.testing.expectEqual(@as(u32, 2), back.w);
    try std.testing.expectEqualSlices(u8, px, back.px);
}

test "a file that is not a png fails with the png error" {
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.writeFile(io, .{ .sub_path = "x.png", .data = "not a png" });
    var path_buf: [128]u8 = undefined;
    const path = try std.fmt.bufPrint(&path_buf, ".zig-cache/tmp/{s}/x.png", .{tmp.sub_path});
    try std.testing.expectError(error.NotPng, read_png(io, gpa, path));
}
