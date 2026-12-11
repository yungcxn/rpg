//! build step: every sound of the game rendered once and encoded into one adpcm file

// rendering at comptime cost ~36 s of every compile (2026-12-02); here it runs once per
// change of the sounds or the synth
const std = @import("std");
const synth = @import("synth");
const adpcm = @import("adpcm");
const recipes = @import("recipes");

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 2) return error.Usage;
    const gpa = init.arena.allocator();
    var size: usize = 0;
    var longest: usize = 0;
    for (std.enums.values(recipes.Sfx)) |s| {
        const n = synth.samples_of(recipes.segments.get(s));
        size += adpcm.bytes_of(n);
        longest = @max(longest, n);
    }
    const out = try gpa.alloc(u8, size);
    const pcm = try gpa.alloc(i16, longest);
    var at: usize = 0;
    for (std.enums.values(recipes.Sfx)) |s| {
        const segs = recipes.segments.get(s);
        const n = synth.samples_of(segs);
        synth.render(segs, pcm[0..n]);
        const bytes = adpcm.bytes_of(n);
        adpcm.encode(pcm[0..n], out[at..][0..bytes]);
        at += bytes;
    }
    std.debug.assert(at == out.len);
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = argv[1], .data = out });
}
