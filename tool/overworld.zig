//! build step: the overworld built from src/game/overworld/map.zig: a blob and an object's source

// usage: overworld <map.png> <map_height.png> <map_floor.png> <overworld.bin> <grids dir>
//        <picture.bin>
// the map runs natively here, not at comptime (10 s of compile per map edit, kb/perf.txt): its
// checks (a taken tile, too many props) fail this run, so the build; the game reads the lists back
// at comptime and links the grids (src/game/overworld.zig)
const std = @import("std");
const blob = @import("blob");
const image = @import("image");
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
    if (argv.len != 7) return error.Usage;
    const kinds = try image.file.read_png(init.io, gpa, argv[1]);
    const heights = try image.file.read_png(init.io, gpa, argv[2]);
    const floors = try image.file.read_png(init.io, gpa, argv[3]);
    const source = try gpa.create(sim.Source);
    try source.read(
        std.mem.bytesAsSlice([4]u8, kinds.px),
        std.mem.bytesAsSlice([4]u8, heights.px),
        std.mem.bytesAsSlice([4]u8, floors.px),
    );
    const picture = try gpa.create(sim.shrink.Picture);
    sim.shrink.picture(source, picture);
    const picture_bytes = std.mem.asBytes(picture);
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = argv[6], .data = picture_bytes });
    const built: sim.baked.Built = try sim.map.build(gpa, source);
    try blob.bake(gpa, init.io, argv[4], built.lists);

    const dir = try std.Io.Dir.cwd().openDir(init.io, argv[5], .{});
    try dir.writeFile(init.io, .{ .sub_path = "grids.bin", .data = std.mem.asBytes(built.grids) });
    try dir.writeFile(init.io, .{ .sub_path = "grids.zig", .data = grids_source });
}
