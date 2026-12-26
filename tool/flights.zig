//! build step: the ways of the zombie's crows (layout: src/game/art/form/zombie/crow_ways.zig)

// usage: ways <out.bin> <ways_1.txt> <ways_2.txt> <ways_3.txt>
const std = @import("std");
const blob = @import("blob");
const zombie_ways = @import("zombie_ways");

const Lists = struct {
    x: std.ArrayList(i16) = .empty,
    y: std.ArrayList(i16) = .empty,
    height: std.ArrayList(i16) = .empty,
    flaps: std.ArrayList(u8) = .empty,
};

/// `texts` a level each
pub fn read(gpa: std.mem.Allocator, texts: [zombie_ways.levels][]const u8) !zombie_ways.Blob {
    var out: zombie_ways.Blob = undefined;
    var lists: Lists = .{};
    for (texts, zombie_ways.birds, &out.from, &out.frames) |text, birds, *from, *frames| {
        from.* = @intCast(lists.x.items.len);
        var lines = std.mem.tokenizeScalar(u8, text, '\n');
        const n = std.mem.count(u8, text, "\n");
        if (n % birds != 0) return error.Ways;
        frames.* = @intCast(n / birds);
        for (0..n) |i| {
            const line = lines.next() orelse return error.Ways;
            var words = std.mem.tokenizeScalar(u8, line, ' ');
            // the ways one after the other, each one's frames in order
            const way = words.next() orelse return error.Ways;
            if (!std.mem.startsWith(u8, way, "way")) return error.Ways;
            const nth = try std.fmt.parseInt(usize, way["way".len..], 10);
            const frame = try number(usize, &words);
            if (nth * frames.* + frame != i) return error.Ways;
            try lists.x.append(gpa, try number(i16, &words));
            try lists.y.append(gpa, try number(i16, &words));
            try lists.height.append(gpa, try number(i16, &words));
            try lists.flaps.append(gpa, try number(u8, &words));
        }
    }
    out.x = lists.x.items;
    out.y = lists.y.items;
    out.height = lists.height.items;
    out.flaps = lists.flaps.items;
    return out;
}

fn number(comptime T: type, words: *std.mem.TokenIterator(u8, .scalar)) !T {
    return std.fmt.parseInt(T, words.next() orelse return error.Ways, 10);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 2 + zombie_ways.levels) return error.Usage;
    var texts: [zombie_ways.levels][]const u8 = undefined;
    for (&texts, argv[2..]) |*text, path| {
        text.* = try std.Io.Dir.cwd().readFileAlloc(init.io, path, gpa, .unlimited);
    }
    try blob.bake(gpa, init.io, argv[1], try read(gpa, texts));
}
