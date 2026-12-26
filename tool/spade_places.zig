//! build step: the zombie's shovel in numbers (layout: src/game/art/form/zombie/spade_places.zig)

// usage: spade_places <out.bin> <spade_1.num.txt> .. <spade_3.num.txt>
const std = @import("std");
const blob = @import("blob");
const zombie_spade = @import("zombie_spade");

const levels = zombie_spade.levels;
const Heap = zombie_spade.Heap;
const Line = enum { blade, heap, hair, shade };

const Words = struct {
    words: std.mem.TokenIterator(u8, .scalar),

    fn word(self: *Words) ![]const u8 {
        return self.words.next() orelse error.ShortLine;
    }

    fn number(self: *Words) !f64 {
        return std.fmt.parseFloat(f64, try self.word());
    }

    fn pair(self: *Words) ![2]i16 {
        const x = zombie_spade.kept(try self.number());
        return .{ x, zombie_spade.kept(try self.number()) };
    }

    fn whole(self: *Words, comptime Int: type) !Int {
        return std.fmt.parseInt(Int, try self.word(), 10);
    }
};

/// a level's frames one after the other
pub fn read(gpa: std.mem.Allocator, texts: [levels][]const u8) !zombie_spade.Blob {
    var out: zombie_spade.Blob = undefined;
    var blades: std.ArrayList(zombie_spade.Blade) = .empty;
    var hair_from: std.ArrayList(u16) = .empty;
    var hairs: std.ArrayList(zombie_spade.Hair) = .empty;
    for (texts, 0..) |text, sheet| {
        out.from[sheet] = @intCast(blades.items.len);
        var last: []const u8 = "";
        var lines = std.mem.tokenizeScalar(u8, text, '\n');
        while (lines.next()) |line| {
            var words: Words = .{ .words = std.mem.tokenizeScalar(u8, line, ' ') };
            for (0..3) |_| _ = try words.word();
            const of = line[0..words.words.index];
            const what = std.meta.stringToEnum(Line, try words.word()) orelse
                return error.UnknownLine;
            if (!std.mem.eql(u8, of, last)) {
                // a frame opens with its blade
                if (what != .blade) return error.UnknownLine;
                last = of;
                try hair_from.append(gpa, @intCast(hairs.items.len));
                try blades.append(gpa, undefined);
            }
            const blade = &blades.items[blades.items.len - 1];
            switch (what) {
                .blade => blade.* = .{
                    .over_him = try words.whole(u8) != 0,
                    .socket = try words.pair(),
                    .point = try words.pair(),
                    .high = zombie_spade.kept(try words.number()),
                    .heap = .{ .nth = Heap.none, .over_him = false, .at = .{ 0, 0 } },
                },
                .heap => blade.heap = .{
                    .over_him = try words.whole(u8) != 0,
                    .at = .{ try words.whole(i8), try words.whole(i8) },
                    .nth = try words.whole(u8),
                },
                .hair => try hairs.append(gpa, .{
                    .at = try words.pair(),
                    .long = try words.whole(u8),
                }),
                .shade => continue,
            }
            if (words.words.next() != null) return error.LongLine;
        }
    }
    out.from[levels] = @intCast(blades.items.len);
    try hair_from.append(gpa, @intCast(hairs.items.len));
    out.blades = blades.items;
    out.hair_from = hair_from.items;
    out.hairs = hairs.items;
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

test "spade places: a frame's lines go together, a blade in the ground bears nothing" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const text =
        \\idle down 0 blade 1 5.1 2.5 19.8 12.1 8.4
        \\idle down 0 heap 1 13 -8 4
        \\idle down 0 shade 1.4 7.7 18.7 20.5
        \\idle down 0 hair 3.5 -2 5
        \\idle down 0 hair 4.5 -2 7
        \\light down 8 blade 0 5.1 2.5 19.8 12.1 0
    ;
    var texts: [levels][]const u8 = @splat(text);
    const out = try read(arena.allocator(), texts);
    try t.expectEqual([_]u16{ 0, 2, 4, 6 }, out.from);
    try t.expectEqual([2]i16{ 198, 121 }, out.blades[0].point);
    try t.expectEqual(Heap{ .nth = 4, .over_him = true, .at = .{ 13, -8 } }, out.blades[0].heap);
    try t.expectEqual(Heap.none, out.blades[3].heap.nth);
    try t.expectEqual([_]u16{ 0, 2, 2, 4, 4, 6, 6 }, out.hair_from[0..7].*);
    try t.expectEqual(7, out.hairs[1].long);
    texts[1] = "idle down 0 heap 1 13 8 4";
    try t.expectError(error.UnknownLine, read(arena.allocator(), texts));
}
