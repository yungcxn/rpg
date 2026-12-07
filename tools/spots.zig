//! build step: the skill tree's node spots parsed from assets/menu_spots.txt, written as a blob

// usage: spots <menu_spots.txt> <spots.bin>. A bad line fails this run, so the build. The game
// reads the blob back at comptime (src/game/player/tree/spots.zig); the round trip is checked
// first.
const std = @import("std");
const blob = @import("blob");
const spots = @import("spots_layout");

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 3) return error.Usage;
    const gpa = init.arena.allocator();
    const cwd = std.Io.Dir.cwd();
    const parsed = try spots.parse(gpa, try cwd.readFileAlloc(init.io, argv[1], gpa, .unlimited));
    const bytes = try blob.with_stamp(gpa, parsed);
    try std.testing.expectEqualDeep(parsed, try blob.read(spots.Spots, bytes, gpa));
    try cwd.writeFile(init.io, .{ .sub_path = argv[2], .data = bytes });
}
