//! build step: the overworld built from src/game/world/overworld/map.zig, written as a blob
// FIXME: a near copy of spots.zig (spots.zig FIXME: one blob.bake both call)

// usage: world <overworld.bin>. The map runs natively here, not at comptime (10 s of compile
// per map edit, kb/perf.txt): its checks (a taken tile, too many props) fail this run, so the
// build. The game reads the blob back at comptime (src/game/world/overworld.zig); the round trip is
// checked before the file is written.
const std = @import("std");
const blob = @import("blob");
const sim = @import("sim");

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 2) return error.Usage;
    const gpa = init.arena.allocator();
    const built = try sim.map.build(gpa);
    const bytes = try blob.with_stamp(gpa, built);
    try std.testing.expectEqualDeep(
        built,
        try blob.read(sim.overworld_types.Overworld, bytes, gpa),
    );
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = argv[1], .data = bytes });
}
