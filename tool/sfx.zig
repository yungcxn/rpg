//! build step: every sound of the game rendered once and encoded into one adpcm file

// rendering at comptime cost ~36 s of every compile (2026-12-02); here it runs once per
// change of the sounds or the synth
const std = @import("std");
const adpcm = @import("engine:audio/adpcm.zig");
const recipe = @import("recipe");

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 2) return error.Usage;
    const all = std.enums.values(recipe.Id);
    var size: usize = 0;
    for (all) |sound| size += adpcm.bytes_of(recipe.sounds.get(sound).samples());
    const out = try init.arena.allocator().alloc(u8, size);

    // each on its own core: one after another they took 7 s of every change
    const results = try init.arena.allocator().alloc(anyerror!void, all.len);
    var renders: std.Io.Group = .init;
    var at: usize = 0;
    for (all, results) |sound, *result| {
        const bytes = adpcm.bytes_of(recipe.sounds.get(sound).samples());
        renders.async(init.io, render, .{ init.gpa, sound, out[at..][0..bytes], result });
        at += bytes;
    }
    try renders.await(init.io);

    // all of them told in one run
    var broken = false;
    for (all, results) |sound, result| result catch |err| {
        std.debug.print("{t}: {t}\n", .{ sound, err });
        broken = true;
    };
    if (broken) return error.BrokenSound;
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = argv[1], .data = out });
}

fn render(gpa: std.mem.Allocator, sound: recipe.Id, out: []u8, result: *anyerror!void) void {
    result.* = encode(gpa, sound, out);
}

fn encode(gpa: std.mem.Allocator, sound: recipe.Id, out: []u8) !void {
    const made = recipe.sounds.get(sound);
    const pcm = try gpa.alloc(i16, made.samples());
    defer gpa.free(pcm);
    const mix = try gpa.alloc(f32, pcm.len);
    defer gpa.free(mix);
    try made.render(gpa, mix, pcm);
    adpcm.encode(pcm, out);
}
