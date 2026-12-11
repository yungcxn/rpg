//! px compose: frames composed from layers, side by side

const std = @import("std");
const cli = @import("art").cli;
const Grid = @import("art").Grid;
const Ctx = @import("Ctx.zig");
const Sheet = @import("Sheet.zig");
const args = @import("args.zig");
const rect_arg = args.rect;
const read = Sheet.read;

fn compose(ctx: *Ctx, text: []const u8) !Grid {
    var w: usize = 0;
    var h: usize = 0;
    var frames: std.ArrayList([]u8) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r\t");
        if (line.len == 0 or line[0] == '#') continue;
        var words: [10][]const u8 = undefined;
        var n: usize = 0;
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        while (it.next()) |word| : (n += 1) {
            if (n == words.len) return error.Usage;
            words[n] = word;
        }
        const op = words[0];
        if (std.mem.eql(u8, op, "size")) {
            w = try cli.number(usize, words[1]);
            h = try cli.number(usize, words[2]);
        } else if (std.mem.eql(u8, op, "frame")) {
            const frame_px = try ctx.arena.alloc(u8, w * h);
            @memset(frame_px, 0);
            try frames.append(ctx.arena, frame_px);
        } else {
            if (frames.items.len == 0) return error.Usage;
            const sheet_layer = std.mem.eql(u8, op, "sheet");
            const offset_at: usize = if (sheet_layer) 5 else 2;
            const layer = if (sheet_layer)
                try read(ctx.arena, try ctx.sheet(), try rect_arg(words[1..5]))
            else
                try ctx.grid_file(words[1]);
            const dx = try std.fmt.parseInt(isize, words[offset_at], 10);
            const dy = try std.fmt.parseInt(isize, words[offset_at + 1], 10);
            const flip = n > offset_at + 2 and std.mem.eql(u8, words[offset_at + 2], "flip");
            const dst = frames.items[frames.items.len - 1];
            for (0..layer.h) |y| for (0..layer.w) |x| {
                const value = layer.at(if (flip) layer.w - 1 - x else x, y);
                const fx = @as(isize, @intCast(x)) + dx;
                const fy = @as(isize, @intCast(y)) + dy;
                if (value == 0 or fx < 0 or fy < 0 or fx >= w or fy >= h) continue;
                dst[@as(usize, @intCast(fy)) * w + @as(usize, @intCast(fx))] = value;
            };
        }
    }
    // FIXME: the size and frame spec lines and this side by side join are tools/art/blade.zig
    // blades_as again: one strip builder both specs use
    if (frames.items.len == 0) return error.Usage;
    const frame_count = frames.items.len;
    const px = try ctx.arena.alloc(u8, w * frame_count * h);
    for (frames.items, 0..) |frame_px, i| for (0..h) |y| {
        @memcpy(px[y * w * frame_count + i * w ..][0..w], frame_px[y * w ..][0..w]);
    };
    return .{ .w = w * frame_count, .h = h, .px = px };
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len != 1) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    try Grid.print(out, try compose(ctx, text));
}
