const std = @import("std");
const cli = @import("../cli.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");
const Sheet = @import("Sheet.zig");
const args = @import("args.zig");
const rect_arg = args.rect;
const read = Sheet.read;

fn compose(c: *Ctx, text: []const u8) !Grid {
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
            const f = try c.arena.alloc(u8, w * h);
            @memset(f, 0);
            try frames.append(c.arena, f);
        } else {
            if (frames.items.len == 0) return error.Usage;
            const sheet_layer = std.mem.eql(u8, op, "sheet");
            const at: usize = if (sheet_layer) 5 else 2;
            const g = if (sheet_layer)
                try read(c.arena, try c.sheet(), try rect_arg(words[1..5]))
            else
                try c.grid_file(words[1]);
            const dx = try std.fmt.parseInt(isize, words[at], 10);
            const dy = try std.fmt.parseInt(isize, words[at + 1], 10);
            const flip = n > at + 2 and std.mem.eql(u8, words[at + 2], "flip");
            const dst = frames.items[frames.items.len - 1];
            for (0..g.h) |y| for (0..g.w) |x| {
                const v = g.at(if (flip) g.w - 1 - x else x, y);
                const fx = @as(isize, @intCast(x)) + dx;
                const fy = @as(isize, @intCast(y)) + dy;
                if (v == 0 or fx < 0 or fy < 0 or fx >= w or fy >= h) continue;
                dst[@as(usize, @intCast(fy)) * w + @as(usize, @intCast(fx))] = v;
            };
        }
    }
    if (frames.items.len == 0) return error.Usage;
    const nf = frames.items.len;
    const px = try c.arena.alloc(u8, w * nf * h);
    for (frames.items, 0..) |f, i| for (0..h) |y| {
        @memcpy(px[y * w * nf + i * w ..][0..w], f[y * w ..][0..w]);
    };
    return .{ .w = w * nf, .h = h, .px = px };
}

pub fn command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const cwd = std.Io.Dir.cwd();
    if (a.len != 1) return args.usage(out);
    const text = try cwd.readFileAlloc(io, a[0], arena, .unlimited);
    try Grid.print(out, try compose(c, text));
}
