//! build step: the zombie's candelabra in numbers (layout: art/form/zombie/lamp_places.zig)

// usage: lamp_places <out.bin> <lamp.num.txt>
const std = @import("std");
const blob = @import("blob");
const zombie_lamp = @import("zombie_lamp");

const levels = zombie_lamp.levels;
const Place = zombie_lamp.Place;
const Words = std.mem.TokenIterator(u8, .scalar);

pub fn read(gpa: std.mem.Allocator, text: []const u8) !zombie_lamp.Blob {
    var frames: std.ArrayList([levels]Place) = .empty;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    var nth: usize = 0;
    while (lines.next()) |line| : (nth += 1) {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        for (0..3) |_| _ = words.next() orelse return error.ShortLine;
        const what = words.next() orelse return error.ShortLine;
        if (!std.mem.eql(u8, what, "lamp")) return error.UnknownLine;
        // a frame's three levels one after the other
        const level = try std.fmt.parseInt(usize, words.next() orelse return error.ShortLine, 10);
        if (level != nth % levels + 1) return error.UnknownLevel;
        if (level == 1) try frames.append(gpa, @splat(.{}));
        const x = try number(&words);
        const y = try number(&words);
        const held = try number(&words) != 0;
        frames.items[frames.items.len - 1][level - 1] = .{
            .at = .{ zombie_lamp.kept(x), zombie_lamp.kept(y) },
            .held = held,
            .tilt = zombie_lamp.kept(try number(&words)),
            .way = zombie_lamp.kept_way(try number(&words)),
            .yaw = zombie_lamp.kept(try number(&words)),
            .free = try number(&words) != 0,
        };
        if (words.next() != null) return error.LongLine;
    }
    if (nth % levels != 0) return error.ShortFile;
    return .{ .frames = frames.items };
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

test "lamp places: a frame's three levels go together, a frame short of one is refused" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const text =
        \\idle down 0 lamp 1 -11.00 -2.00 1 0.00 90.0 0.00 1
        \\idle down 0 lamp 2 -11.00 -2.00 1 0.00 90.0 0.00 1
        \\idle down 0 lamp 3 -11.00 -2.50 0 -24.00 270.0 -82.00 0
    ;
    const out = try read(arena.allocator(), text);
    try t.expectEqual(1, out.frames.len);
    try t.expectEqual([2]i16{ -1100, -200 }, out.frames[0][0].at);
    try t.expect(out.frames[0][1].held and out.frames[0][1].free);
    const last: Place = .{ .at = .{ -1100, -250 }, .tilt = -2400, .way = 27000, .yaw = -8200 };
    try t.expectEqual(last, out.frames[0][2]);
    const short = "idle down 0 lamp 1 -11.00 -2.00 1 0.00 90.0 0.00 1";
    try t.expectError(error.ShortFile, read(arena.allocator(), short));
}
