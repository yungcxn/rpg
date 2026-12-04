const std = @import("std");
const png = @import("png");
const font = @import("../font.zig");
const Grid = @import("../Grid.zig");
const image_file = @import("../image_file.zig");
const Sheet = @import("Sheet.zig");
const args = @import("args.zig");

const Ctx = @This();

io: std.Io,
arena: std.mem.Allocator,
img: ?png.Rgba = null,

pub fn sheet(c: *Ctx) !png.Rgba {
    if (c.img == null) c.img = try image_file.read_png(c.io, c.arena, Sheet.sheet_path);
    return c.img.?;
}

pub fn grid_file(c: Ctx, path: []const u8) !Grid {
    const text = try std.Io.Dir.cwd().readFileAlloc(c.io, path, c.arena, .unlimited);
    var line: usize = 0;
    return Grid.parse(c.arena, text, &line) catch |err| {
        std.log.err("{s} line {d}: {s}", .{ path, line, @errorName(err) });
        return err;
    };
}

pub fn font_file(c: Ctx, path: []const u8) !font.Font {
    const text = try std.Io.Dir.cwd().readFileAlloc(c.io, path, c.arena, .unlimited);
    return font.parse(c.arena, text);
}

pub fn area(c: *Ctx, words: []const []const u8, rest: *[]const []const u8) !Grid {
    if (words.len == 0) return error.Usage;
    _ = std.fmt.parseInt(usize, words[0], 10) catch {
        rest.* = words[1..];
        return c.grid_file(words[0]);
    };
    rest.* = words[@min(4, words.len)..];
    return Sheet.read(c.arena, try c.sheet(), try args.rect(words));
}
