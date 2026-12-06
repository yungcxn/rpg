//! the context of one px command: io, the sheet and the grid and font files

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

pub fn sheet(ctx: *Ctx) !png.Rgba {
    if (ctx.img == null) ctx.img = try image_file.read_png(ctx.io, ctx.arena, Sheet.sheet_path);
    return ctx.img.?;
}

pub fn grid_file(ctx: Ctx, path: []const u8) !Grid {
    const text = try std.Io.Dir.cwd().readFileAlloc(ctx.io, path, ctx.arena, .unlimited);
    var line: usize = 0;
    return Grid.parse(ctx.arena, text, &line) catch |err| {
        std.log.err("{s} line {d}: {s}", .{ path, line, @errorName(err) });
        return err;
    };
}

pub fn font_file(ctx: Ctx, path: []const u8) !font.Font {
    const text = try std.Io.Dir.cwd().readFileAlloc(ctx.io, path, ctx.arena, .unlimited);
    return font.parse(ctx.arena, text);
}

pub fn area(ctx: *Ctx, words: []const []const u8, rest: *[]const []const u8) !Grid {
    if (words.len == 0) return error.Usage;
    _ = std.fmt.parseInt(usize, words[0], 10) catch {
        rest.* = words[1..];
        return ctx.grid_file(words[0]);
    };
    rest.* = words[@min(4, words.len)..];
    return Sheet.read(ctx.arena, try ctx.sheet(), try args.rect(words));
}
