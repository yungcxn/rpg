// build step: every sound of src/game/sounds.zig rendered (engine synth) into one file of
// little endian s16 samples in Sfx order; src/game/sfx.zig embeds it and slices it with
// lengths it computes at comptime. Rendering at comptime cost ~36 s of every compile
// (2026-12-02); here it runs once per change of the sounds or the synth.
// usage: sfx <out.pcm>
const std = @import("std");
const synth = @import("synth");
const sounds = @import("sounds");

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 2) return error.Usage;
    const gpa = init.arena.allocator();
    const out = try gpa.alloc(i16, sounds.total);
    var at: usize = 0;
    for (std.enums.values(sounds.Sfx)) |s| {
        const segs = sounds.segments.get(s);
        const n = synth.samples_of(segs);
        synth.render(segs, out[at..][0..n]);
        at += n;
    }
    std.debug.assert(at == out.len);
    if (@import("builtin").cpu.arch.endian() != .little) for (out) |*v| {
        v.* = @byteSwap(v.*);
    };
    try std.Io.Dir.cwd().writeFile(init.io, .{
        .sub_path = argv[1],
        .data = std.mem.sliceAsBytes(out),
    });
}
