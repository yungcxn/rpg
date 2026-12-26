//! build step: the numbers of the sword in the zombie (layout: src/game/art/form/zombie/places.zig)

// usage: sword_places <out.bin> <him_1.num.txt> .. <sword_1.num.txt> ..: a sheet's three levels
const std = @import("std");
const blob = @import("blob");
const zombie_places = @import("zombie_places");

const files = zombie_places.sheets * zombie_places.levels;
const Row = [zombie_places.numbers]i16;

/// a sheet's levels one after the other
pub fn read(gpa: std.mem.Allocator, texts: [files][]const u8) !zombie_places.Blob {
    var out: zombie_places.Blob = undefined;
    var rows: std.ArrayList(Row) = .empty;
    for (texts, 0..) |text, i| {
        out.from[i] = @intCast(rows.items.len);
        var lines = std.mem.tokenizeScalar(u8, text, '\n');
        while (lines.next()) |line| {
            var words = std.mem.tokenizeScalar(u8, line, ' ');
            // its move, facing and frame: as his sheet has them, in that order
            for (0..3) |_| _ = words.next() orelse return error.ShortLine;
            const own = try rows.addOne(gpa);
            for (own) |*number| {
                const word = words.next() orelse return error.ShortLine;
                number.* = zombie_places.kept(try std.fmt.parseFloat(f64, word));
            }
            if (words.next() != null) return error.LongLine;
        }
    }
    out.from[files] = @intCast(rows.items.len);
    out.rows = rows.items;
    return out;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 2 + files) return error.Usage;
    var texts: [files][]const u8 = undefined;
    for (&texts, argv[2..]) |*text, path| {
        text.* = try std.Io.Dir.cwd().readFileAlloc(init.io, path, gpa, .unlimited);
    }
    try blob.bake(gpa, init.io, argv[1], try read(gpa, texts));
}

test "sword places: a file's lines are its frames in hundredths, a line too short is refused" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var texts: [files][]const u8 = @splat("idle down 0 0.00 -7.6 1.25 0 7.6 1 0 0.5 -9\n");
    const out = try read(arena.allocator(), texts);
    try t.expectEqual(files, out.rows.len);
    try t.expectEqual(Row{ 0, -760, 125, 0, 760, 100, 0, 50, -900 }, out.rows[1]);
    try t.expectEqual(@as(u16, files), out.from[files]);
    texts[2] = "idle down 0 0.00 -7.6\n";
    try t.expectError(error.ShortLine, read(arena.allocator(), texts));
}
