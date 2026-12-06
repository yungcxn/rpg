//! build step: the overworld built from src/game/world/map.zig, written as a blob

// usage: world <overworld.bin>. The map's own checks (a taken tile, too many props) stay
// compile errors: here they fail this tool's compile, so the build. The game reads the blob
// back at comptime (src/game/world.zig); the round trip is checked before the file is written.
const std = @import("std");
const blob = @import("blob");
const world = @import("world");

const built: world.World = world.build();

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 2) return error.Usage;
    const gpa = init.arena.allocator();
    const bytes = try blob.with_stamp(gpa, built);
    try std.testing.expectEqualDeep(built, try blob.read(world.World, bytes, gpa));
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = argv[1], .data = bytes });
}
