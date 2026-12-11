//! reads and writes image files: 8 bit rgba png, the first frame of a gif

const std = @import("std");
const png = @import("png");
const gif = @import("gif.zig");

// FIXME: not_rgba8 has no reader
pub const not_rgba8 = "png not 8 bit rgba";

pub fn read_png(io: std.Io, gpa: std.mem.Allocator, path: []const u8) !png.Rgba {
    const bytes = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
    defer gpa.free(bytes);
    return png.decode(gpa, bytes) catch |err| {
        std.debug.print("{s}: {s}\n", .{ path, @errorName(err) });
        return err;
    };
}

/// a png, or a gif's first frame by the extension
pub fn read(io: std.Io, gpa: std.mem.Allocator, path: []const u8) !png.Rgba {
    if (!std.mem.endsWith(u8, path, ".gif")) return read_png(io, gpa, path);
    const bytes = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
    defer gpa.free(bytes);
    return gif.decode(gpa, bytes);
}

pub fn write_png(io: std.Io, gpa: std.mem.Allocator, path: []const u8, img: png.Rgba) !void {
    const data = try png.encode(gpa, img);
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = data });
}
