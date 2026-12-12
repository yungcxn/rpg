//! build step: the skill tree's node spots parsed from assets/menu_spots.txt, written as a blob

// usage: spots <menu_spots.txt> <spots.bin>. A bad line fails this run, so the build. The game
// reads the blob back at comptime (src/game/skilltree/spots.zig).
const std = @import("std");
const blob = @import("blob");
const spots = @import("spots_layout");

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 3) return error.Usage;
    const text = try std.Io.Dir.cwd().readFileAlloc(init.io, argv[1], gpa, .unlimited);
    try blob.bake(gpa, init.io, argv[2], try spots.parse(gpa, text));
}
