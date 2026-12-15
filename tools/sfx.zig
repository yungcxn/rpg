//! build step: every sound of the game rendered once and encoded into one adpcm file

// rendering at comptime cost ~36 s of every compile (2026-12-02); here it runs once per
// change of the sounds or the synth
const std = @import("std");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_adpcm = @import("engine:audio/adpcm.zig");
const recipes = @import("recipes");

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 2) return error.Usage;
    const gpa = init.arena.allocator();
    var size: usize = 0;
    var longest: usize = 0;
    for (std.enums.values(recipes.Id)) |sound| {
        const sample_count = engine_audio_synth.samples_of(recipes.segments.get(sound));
        size += engine_audio_adpcm.bytes_of(sample_count);
        longest = @max(longest, sample_count);
    }
    const out = try gpa.alloc(u8, size);
    const pcm = try gpa.alloc(i16, longest);
    var at: usize = 0;
    for (std.enums.values(recipes.Id)) |sound| {
        const segs = recipes.segments.get(sound);
        const sample_count = engine_audio_synth.samples_of(segs);
        engine_audio_synth.render(segs, pcm[0..sample_count]);
        const bytes = engine_audio_adpcm.bytes_of(sample_count);
        engine_audio_adpcm.encode(pcm[0..sample_count], out[at..][0..bytes]);
        at += bytes;
    }
    std.debug.assert(at == out.len);
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = argv[1], .data = out });
}
