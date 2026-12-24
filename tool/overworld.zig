//! build step: the overworld built from src/game/overworld/map.zig: a blob and an object's source

// usage: overworld <overworld.bin> <grids dir>; the map runs natively here, not at comptime (10 s
// of compile per map edit, kb/perf.txt): its checks (a taken tile, too many props) fail this run,
// so the build; the game reads the lists back at comptime and links the grids
// (src/game/overworld.zig)
const std = @import("std");
const blob = @import("blob");
const sim = @import("sim");

const grids_source = std.fmt.comptimePrint(
    \\//! the overworld's tile grids as one object, written by tool/overworld.zig
    \\const grids align({d}) = @embedFile("grids.bin").*;
    \\comptime {{
    \\    @export(&grids, .{{ .name = "{s}", .visibility = .hidden }});
    \\}}
    \\
, .{ std.atomic.cache_line, sim.baked.Grids.symbol });

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(gpa);
    if (argv.len != 3) return error.Usage;
    const built: sim.baked.Built = try sim.map.build(gpa);
    try blob.bake(gpa, init.io, argv[1], built.lists);

    const dir = try std.Io.Dir.cwd().openDir(init.io, argv[2], .{});
    try dir.writeFile(init.io, .{ .sub_path = "grids.bin", .data = std.mem.asBytes(built.grids) });
    try dir.writeFile(init.io, .{ .sub_path = "grids.zig", .data = grids_source });
}
