//! build step: the overworld built from src/game/world/overworld/map.zig, written as a blob

// usage: overworld <overworld.bin>. The map runs natively here, not at comptime (10 s of compile
// per map edit, kb/perf.txt): its checks (a taken tile, too many props) fail this run, so the
// build. The game reads the blob back at comptime (src/game/world/overworld.zig).
const std = @import("std");
const blob = @import("blob");
const sim = @import("sim");

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 2) return error.Usage;
    const built: sim.overworld_types.Overworld = try sim.map.build(gpa);
    try blob.bake(gpa, init.io, argv[1], built);
}
