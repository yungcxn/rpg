//! scratch: a before | after pair of wavs to one loudness (the after keeps its own), lufs, clicks

const std = @import("std");
const Meter = @import("meter");

const head = 44;

fn lufs(x: []const i16, rate: u32, ch: u32) f32 {
    var l: Meter.Loudness = .init(rate, ch);
    l.add(x);
    const pad: [32000 * 2]i16 = @splat(0);
    const need = (rate * 2 / 5) * ch;
    if (x.len < need) l.add(pad[0 .. need - x.len]);
    return l.integrated() orelse -99;
}

// paths joined by '+': the clips one after another, each in a slot of `slot` bytes
fn longest(io: std.Io, gpa: std.mem.Allocator, paths: []const u8) !usize {
    var n: usize = 0;
    var it = std.mem.splitScalar(u8, paths, '+');
    while (it.next()) |path| {
        const d = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
        n = @max(n, d.len - head);
    }
    return n;
}
fn joined(io: std.Io, gpa: std.mem.Allocator, paths: []const u8, slot: usize) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    var it = std.mem.splitScalar(u8, paths, '+');
    while (it.next()) |path| {
        const d = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
        if (out.items.len == 0) try out.appendSlice(gpa, d[0..head]);
        try out.appendSlice(gpa, d[head..]);
        try out.appendNTimes(gpa, 0, slot - (d.len - head));
    }
    const size: u32 = @intCast(out.items.len - head);
    std.mem.writeInt(u32, out.items[40..44], size, .little);
    std.mem.writeInt(u32, out.items[4..8], size + 36, .little);
    return out.items;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.arena.allocator();
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const out = try std.Io.Dir.cwd().openDir(io, args[1], .{});
    var i: usize = 2;
    while (i + 2 < args.len + 0) : (i += 3) {
        const name = args[i + 2];
        var lu: [2]f32 = undefined;
        var data: [2][]u8 = undefined;
        const gap = 32000 * 2 * 2 * 3 / 10;
        const slot = @max(try longest(io, gpa, args[i]), try longest(io, gpa, args[i + 1])) + gap;
        for (0..2) |k| data[k] = try joined(io, gpa, args[i + k], slot);
        const ch: u32 = std.mem.readInt(u16, data[0][22..24], .little);
        const rate: u32 = std.mem.readInt(u32, data[0][24..28], .little);
        var clicks: [2]u64 = undefined;
        for (0..2) |k| {
            const x = std.mem.bytesAsSlice(i16, @as([]align(1) u8, data[k][head..]));
            const s = try gpa.alloc(i16, x.len);
            for (s, x) |*a, b| a.* = b;
            lu[k] = lufs(s, rate, ch);
            clicks[k] = Meter.measure(s, rate, ch).clicks;
        }
        const gain = std.math.pow(f32, 10, (lu[1] - lu[0]) / 20);
        const x = std.mem.bytesAsSlice(i16, @as([]align(1) u8, data[0][head..]));
        for (0..x.len) |j| {
            const v = @as(f32, @floatFromInt(x[j])) * gain;
            x[j] = @intFromFloat(std.math.clamp(@round(v), -32768, 32767));
        }
        var nb: [96]u8 = undefined;
        try out.writeFile(io, .{
            .sub_path = try std.fmt.bufPrint(&nb, "{s}_before.wav", .{name}),
            .data = data[0],
        });
        try out.writeFile(io, .{
            .sub_path = try std.fmt.bufPrint(&nb, "{s}_after.wav", .{name}),
            .data = data[1],
        });
        std.debug.print("{s} before_raw={d:.1} after={d:.1} gain_db={d:.1} clicks={d},{d}\n", .{
            name, lu[0], lu[1], lu[1] - lu[0], clicks[0], clicks[1],
        });
    }
}
