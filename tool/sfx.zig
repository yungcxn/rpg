//! build step: every sound of the game rendered once and encoded into one adpcm file

// rendering at comptime cost ~36 s of every compile (2026-12-02); here it runs once per
// change of the sounds or the synth
const std = @import("std");
const adpcm = @import("engine:audio/adpcm.zig");
const recipe = @import("recipe");

pub fn main(init: std.process.Init) !void {
    @setEvalBranchQuota(10_000);
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 2) return error.Usage;
    const gpa = init.arena.allocator();
    var size: usize = 0;
    var longest: usize = 0;
    for (std.enums.values(recipe.Id)) |sound| {
        const sample_count = recipe.sounds.get(sound).samples();
        size += adpcm.bytes_of(sample_count);
        longest = @max(longest, sample_count);
    }
    const out = try gpa.alloc(u8, size);
    const pcm = try gpa.alloc(i16, longest);
    const mix = try gpa.alloc(f32, longest);
    var at: usize = 0;
    var broken = false;
    for (std.enums.values(recipe.Id)) |sound| {
        const made = recipe.sounds.get(sound);
        const sample_count = made.samples();
        // all of them told in one run
        made.render(gpa, mix[0..sample_count], pcm[0..sample_count]) catch |err| {
            std.debug.print("{t}: {t}\n", .{ sound, err });
            broken = true;
        };
        const bytes = adpcm.bytes_of(sample_count);
        adpcm.encode(pcm[0..sample_count], out[at..][0..bytes]);
        at += bytes;
    }
    if (broken) return error.BrokenSound;
    std.debug.assert(at == out.len);
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = argv[1], .data = out });
}
