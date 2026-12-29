//! build step: the rope of the zombie's plough (layout: art/form/zombie/rope_places.zig)

// usage: rope_places <out.bin> <rope.num.txt>
const std = @import("std");
const blob = @import("blob");
const zombie_rope = @import("zombie_rope");

const Place = zombie_rope.Place;
const Words = std.mem.TokenIterator(u8, .scalar);

pub fn read(gpa: std.mem.Allocator, text: []const u8) !zombie_rope.Blob {
    var frames: std.ArrayList(Place) = .empty;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        for (0..3) |_| _ = words.next() orelse return error.ShortLine;
        const what = words.next() orelse return error.ShortLine;
        if (!std.mem.eql(u8, what, "rope")) return error.UnknownLine;
        try frames.append(gpa, .{
            .at = try spot(&words),
            .held = try number(&words) != 0,
            .over = try spot(&words),
            .fist = try spot(&words),
        });
        if (words.next() != null) return error.LongLine;
    }
    return .{ .frames = frames.items };
}

fn spot(words: *Words) ![2]i16 {
    const x = try number(words);
    return .{ zombie_rope.kept(x), zombie_rope.kept(try number(words)) };
}

fn number(words: *Words) !f64 {
    return std.fmt.parseFloat(f64, words.next() orelse return error.ShortLine);
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 3) return error.Usage;
    const text = try std.Io.Dir.cwd().readFileAlloc(init.io, argv[2], gpa, .unlimited);
    try blob.bake(gpa, init.io, argv[1], try read(gpa, text));
}

test "rope places: a line is a frame in hundredths, a line too short is refused" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const out = try read(arena.allocator(), "idle up 0 rope 3.50 -8.89 1 3.50 -8.89 8.00 -9.00\n");
    const want: Place = .{
        .at = .{ 350, -889 },
        .over = .{ 350, -889 },
        .fist = .{ 800, -900 },
        .held = true,
    };
    try t.expectEqual(1, out.frames.len);
    try t.expectEqual(want, out.frames[0]);
    const short = "idle up 0 rope 3.50 -8.89 1 3.50";
    try t.expectError(error.ShortLine, read(arena.allocator(), short));
}
