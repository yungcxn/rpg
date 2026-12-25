//! zig build listen: the still scenes and every clip file's moments as wavs with loudness

const std = @import("std");
const Mixer = @import("engine:audio/Mixer.zig");
const Meter = @import("engine:dev/Meter.zig");
const audio_synth = @import("engine:audio/synth.zig");
const layout = @import("engine:shader/layout.zig");
const runner = @import("runner");
const Clip = @import("listen/Clip.zig");
const wav = @import("listen/wav.zig");
const sim = @import("sim");

const usage = "usage: zig build listen [-- <dir>] (dir: where the clips go instead)";
const alike_ms = 5000;
const scenes_dir = "tool/listen/scene";
// relative to the repo root: zig build listen runs there
// scratch: the review pages copy the clips they play (playbooks/review.txt)
const out_dir = "agent/scratch/listen";

const clip_files = .{
    @import("listen/voice.zig"),
    @import("listen/mob.zig"),
    @import("listen/wolf.zig"),
    @import("listen/relic.zig"),
    @import("listen/leopard.zig"),
    @import("listen/vampire.zig"),
    @import("listen/vampire/bats.zig"),
    @import("listen/vampire/vein.zig"),
    @import("listen/vampire/shadow.zig"),
    @import("listen/vampire/bloodslash.zig"),
    @import("listen/blade.zig"),
    @import("listen/moon.zig"),
    @import("listen/fallow.zig"),
    @import("listen/dreck.zig"),
    @import("listen/wellchain.zig"),
    @import("listen/shears.zig"),
    @import("listen/boulderhead.zig"),
    @import("listen/reach.zig"),
    @import("listen/glowy.zig"),
    @import("listen/kittygun.zig"),
    @import("listen/ebur.zig"),
    @import("listen/card.zig"),
    @import("listen/scroll.zig"),
    @import("listen/glove.zig"),
    @import("listen/combo.zig"),
    @import("listen/princess.zig"),
    @import("listen/touch.zig"),
    @import("listen/level.zig"),
    @import("listen/cyborg.zig"),
};

/// a still scene's script, for the tests that hold the scenes to a loudness
pub fn scene(comptime name: []const u8) []const u8 {
    return @embedFile("listen/scene/" ++ name ++ ".txt");
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const cwd = std.Io.Dir.cwd();
    const out_path = where(args) catch {
        std.debug.print("{s}\n", .{usage});
        std.process.exit(2);
    };
    try cwd.createDirPath(io, out_path);
    var out = try cwd.openDir(io, out_path, .{});
    defer out.close(io);
    var scenes = try cwd.openDir(io, scenes_dir, .{ .iterate = true });
    defer scenes.close(io);

    var names: std.ArrayList([]const u8) = .empty;
    var entries = scenes.iterate();
    while (try entries.next(io)) |entry| {
        if (entry.kind != .file or !std.mem.endsWith(u8, entry.name, ".txt")) continue;
        try names.append(arena, try arena.dupe(u8, entry.name[0 .. entry.name.len - ".txt".len]));
    }
    std.mem.sort([]const u8, names.items, {}, less);

    var lines: std.Io.Writer.Allocating = .init(arena);
    var parts: std.Io.Writer.Allocating = .init(arena);
    for (names.items) |name| {
        const file = try std.fmt.allocPrint(arena, "{s}.txt", .{name});
        const script = try scenes.readFileAlloc(io, file, arena, .unlimited);
        var samples = try wav.begin(gpa);
        defer samples.deinit();
        var heard: std.Io.Writer.Allocating = .init(gpa);
        defer heard.deinit();
        var split: runner.Split = .{};
        const sink: runner.Sink = .{
            .pcm = &samples.writer,
            .io = io,
            .calls = &heard.writer,
            .split = &split,
        };
        const result = try runner.run_into(gpa, name, script, sink);
        const calls_name = try std.fmt.allocPrint(arena, "{s}.calls.txt", .{name});
        try out.writeFile(io, .{ .sub_path = calls_name, .data = heard.written() });
        gpa.free(result.trace);
        defer gpa.free(result.places);
        const all = wav.finish(&samples);
        const pcm: []const i16 = @alignCast(std.mem.bytesAsSlice(i16, all[wav.header_bytes..]));
        var loudness: Meter.Loudness =
            .init(audio_synth.rate, Mixer.channels);
        loudness.add(pcm);
        const wav_name = try std.fmt.allocPrint(arena, "{s}.wav", .{name});
        try out.writeFile(io, .{ .sub_path = wav_name, .data = all });
        const at = lines.written().len;
        const ticks = (all.len - wav.header_bytes) / wav.frame_bytes *
            layout.ticks_per_second / audio_synth.rate;
        const alike = try Meter.likeness(
            gpa,
            pcm,
            audio_synth.rate,
            Mixer.channels,
            alike_ms,
        );
        const line = "{s} lufs={d:.1} peak_db={d:.1} clicks={d} alike={d:.2} mix_us={d:.1}{s}\n";
        try lines.writer.print(line, .{
            wav_name,
            loudness.integrated() orelse -std.math.inf(f32),
            result.sound.peak_db,
            result.sound.clicks,
            alike,
            @as(f64, @floatFromInt(result.mix_ns)) / 1000 / @as(f64, @floatFromInt(@max(ticks, 1))),
            if (result.places.len == 0) " moved" else "",
        });
        std.debug.print("{s}", .{lines.written()[at..]});
        const split_line = "{s} ambience_lufs={d:.1} foreground_lufs={d:.1} " ++
            "ambience_peak={d:.1} fg_peak={d:.1}\n";
        try parts.writer.print(split_line, .{
            name,
            split.ambience.loudness.integrated() orelse -std.math.inf(f32),
            split.foreground.loudness.integrated() orelse -std.math.inf(f32),
            db_of(split.ambience.peak),
            db_of(split.foreground.peak),
        });
    }
    try out.writeFile(io, .{ .sub_path = "parts.txt", .data = parts.written() });
    inline for (clip_files) |file| {
        if (@hasDecl(file, "clips")) {
            try Clip.write_clips(gpa, io, out, &lines.writer, file.prefix, &file.clips);
        } else try file.write(gpa, io, out, &lines.writer);
    }
    try out.writeFile(io, .{ .sub_path = "lufs.txt", .data = lines.written() });
    std.debug.print("listen: {d} clips in {s}\n", .{ names.items.len, out_path });
}

fn db_of(peak: i32) f32 {
    if (peak == 0) return -std.math.inf(f32);
    return 20 * @log10(@as(f32, @floatFromInt(peak)) / 32768);
}

fn less(_: void, a: []const u8, b: []const u8) bool {
    return std.mem.lessThan(u8, a, b);
}

// the clips' dir: the one argument, else agent/scratch/listen; a flag (--help) is no dir
fn where(args: []const []const u8) ![]const u8 {
    if (args.len > 2) return error.Usage;
    if (args.len == 2 and std.mem.startsWith(u8, args[1], "-")) return error.Usage;
    return if (args.len == 2) args[1] else out_dir;
}

test "where the clips go: the given dir, else the scratch listen dir" {
    const t = std.testing;
    try t.expectEqualStrings("/tmp/clips", try where(&.{ "listen", "/tmp/clips" }));
    try t.expectEqualStrings(out_dir, try where(&.{"listen"}));
    try t.expectError(error.Usage, where(&.{ "listen", "a", "b" }));
    try t.expectError(error.Usage, where(&.{ "listen", "--help" }));
}

// main is left out of zig build test: it would compile the sim a second time (7 s, 2 gb)
test {
    _ = @import("listen/wav.zig");
}
