//! build step: the zombie's screen in numbers (layout: src/game/art/form/zombie/tube_places.zig)

// usage: tube_places <out.bin> <tube_1.num.txt> .. <tube_3.num.txt>
const std = @import("std");
const blob = @import("blob");
const zombie_tube = @import("zombie_tube");

const levels = zombie_tube.levels;
const Set = zombie_tube.Set;
const Line = enum { over, glass, mid, plug, shade, looks };

/// a level's frames one after the other
pub fn read(gpa: std.mem.Allocator, texts: [levels][]const u8) !zombie_tube.Blob {
    var out: zombie_tube.Blob = undefined;
    var sets: std.ArrayList(Set) = .empty;
    for (texts, 0..) |text, sheet| {
        out.from[sheet] = @intCast(sets.items.len);
        var last: []const u8 = "";
        var lines = std.mem.tokenizeScalar(u8, text, '\n');
        while (lines.next()) |line| {
            var words = std.mem.tokenizeScalar(u8, line, ' ');
            for (0..3) |_| _ = words.next() orelse return error.ShortLine;
            const of = line[0..words.index];
            const what = std.meta.stringToEnum(
                Line,
                words.next() orelse return error.ShortLine,
            ) orelse
                return error.UnknownLine;
            if (!std.mem.eql(u8, of, last)) {
                // a frame opens with which side of him it is on
                if (what != .over) return error.UnknownLine;
                last = of;
                try sets.append(gpa, .{});
            }
            const set = &sets.items[sets.items.len - 1];
            switch (what) {
                .over => set.over_him = (try numbers(1, &words))[0] != 0,
                .glass => {
                    set.seen = true;
                    set.glass = try numbers(6, &words);
                },
                .mid => {
                    const own = try numbers(3, &words);
                    set.middle = own[0..2].*;
                    set.low = own[2];
                },
                .plug => {
                    const own = try numbers(3, &words);
                    set.plug = own[0..2].*;
                    set.plug_high = own[2];
                },
                .shade => {
                    const own = try numbers(4, &words);
                    set.foot = own[0..2].*;
                },
                .looks => set.looks = try numbers(2, &words),
            }
            if (words.next() != null) return error.LongLine;
        }
    }
    out.from[levels] = @intCast(sets.items.len);
    out.sets = sets.items;
    return out;
}

fn numbers(comptime n: usize, words: *std.mem.TokenIterator(u8, .scalar)) ![n]i16 {
    var out: [n]i16 = undefined;
    for (&out) |*own| {
        const word = words.next() orelse return error.ShortLine;
        own.* = zombie_tube.kept(try std.fmt.parseFloat(f64, word));
    }
    return out;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 2 + levels) return error.Usage;
    var texts: [levels][]const u8 = undefined;
    for (&texts, argv[2..]) |*text, path| {
        text.* = try std.Io.Dir.cwd().readFileAlloc(init.io, path, gpa, .unlimited);
    }
    try blob.bake(gpa, init.io, argv[1], try read(gpa, texts));
}

test "tube places: a frame's lines go together, one that looks away has no glass" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const text =
        \\idle1 down 0 over 0
        \\idle1 down 0 glass 11.05 -30.71 0.00 -0.93 0.94 -0.24
        \\idle1 down 0 mid 11.05 -30.71 16.38
        \\idle1 down 0 plug 6.9 -29.3 7.6
        \\idle1 down 0 shade 9 -18 15.8 3.6
        \\idle1 down 0 looks 0.34 0.93
        \\walk1 up 0 over 1
        \\walk1 up 0 mid 1 2 3
    ;
    var texts: [levels][]const u8 = @splat(text);
    const out = try read(arena.allocator(), texts);
    try t.expectEqual([_]u16{ 0, 2, 4, 6 }, out.from);
    try t.expect(out.sets[0].seen and !out.sets[0].over_him);
    try t.expectEqual(-93, out.sets[0].glass[3]);
    try t.expectEqual(760, out.sets[0].plug_high);
    try t.expectEqual([2]i16{ 900, -1800 }, out.sets[0].foot);
    try t.expect(!out.sets[1].seen and out.sets[1].over_him);
    texts[1] = "idle1 down 0 mid 1 2 3";
    try t.expectError(error.UnknownLine, read(arena.allocator(), texts));
}
