// listen: the still scenarios in tests/listen/ (the player standing at a place, an hour, a
// weather) run headless as the golden runs do; each mix becomes a wav (s16 stereo at the
// game's rate) in ~/Documents/rpg-review/listen/<name>.wav, with a line of how loud it is
// (also in lufs.txt there; "moved": the player did not stand still the whole clip; alike:
// the two most alike 5 s windows' envelope correlation, near 1 an audible repeat; mix_us:
// the mixer's time per tick, build with -Doptimize=ReleaseFast for real numbers), and the
// live calls it holds in <name>.calls.txt (second, name, how far, answers).
// usage: zig build listen [-- <dir>] (dir: where the clips go instead)
const std = @import("std");
const builtin = @import("builtin");
const engine = @import("engine");
const runner = @import("runner.zig");

const rate = engine.synth.rate;
const channels = engine.Mixer.channels;
const tps = @import("sim").Game.ticks_per_second;
const alike_ms = 5000;
const scenes_dir = "tests/listen";
const out_dir = "Documents/rpg-review/listen";

comptime {
    // the mix is written as it lies in memory and wav is little endian
    std.debug.assert(builtin.cpu.arch.endian() == .little);
}

pub const Wav = extern struct {
    riff: [4]u8 = "RIFF".*,
    riff_size: u32,
    wave_fmt: [8]u8 = "WAVEfmt ".*,
    fmt_size: u32 = 16,
    format: u16 = pcm_format,
    num_channels: u16 = channels,
    sample_rate: u32 = rate,
    byte_rate: u32 = rate * frame_bytes,
    block_align: u16 = frame_bytes,
    bits_per_sample: u16 = 16,
    data: [4]u8 = "data".*,
    data_size: u32,

    const pcm_format = 1;
    const frame_bytes = channels * 2;

    pub fn header(data_size: usize) [@sizeOf(Wav)]u8 {
        return std.mem.toBytes(Wav{
            .riff_size = @intCast(@sizeOf(Wav) - 8 + data_size),
            .data_size = @intCast(data_size),
        });
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const cwd = std.Io.Dir.cwd();
    const out_path = try where(arena, args, init.environ_map.get("HOME"));
    try cwd.createDirPath(io, out_path);
    var out = try cwd.openDir(io, out_path, .{});
    defer out.close(io);
    var scenes = try cwd.openDir(io, scenes_dir, .{ .iterate = true });
    defer scenes.close(io);

    var names: std.ArrayList([]const u8) = .empty;
    var it = scenes.iterate();
    while (try it.next(io)) |e| {
        if (e.kind != .file or !std.mem.endsWith(u8, e.name, ".txt")) continue;
        try names.append(arena, try arena.dupe(u8, e.name[0 .. e.name.len - ".txt".len]));
    }
    std.mem.sort([]const u8, names.items, {}, less);

    var lines: std.Io.Writer.Allocating = .init(arena);
    var parts: std.Io.Writer.Allocating = .init(arena);
    for (names.items) |name| {
        const file = try std.fmt.allocPrint(arena, "{s}.txt", .{name});
        const script = try scenes.readFileAlloc(io, file, arena, .unlimited);
        var wav: std.Io.Writer.Allocating = .init(gpa);
        defer wav.deinit();
        try wav.writer.splatByteAll(0, @sizeOf(Wav));
        var heard: std.Io.Writer.Allocating = .init(gpa);
        defer heard.deinit();
        var split: runner.Split = .{};
        const sink: runner.Sink = .{
            .pcm = &wav.writer,
            .io = io,
            .calls = &heard.writer,
            .split = &split,
        };
        const o = try runner.run_into(gpa, name, script, sink);
        const calls_name = try std.fmt.allocPrint(arena, "{s}.calls.txt", .{name});
        try out.writeFile(io, .{ .sub_path = calls_name, .data = heard.written() });
        gpa.free(o.trace);
        defer gpa.free(o.places);
        const all = wav.written();
        all[0..@sizeOf(Wav)].* = Wav.header(all.len - @sizeOf(Wav));
        const pcm: []const i16 = @alignCast(std.mem.bytesAsSlice(i16, all[@sizeOf(Wav)..]));
        var loudness: engine.Meter.Loudness = .init(rate, channels);
        loudness.add(pcm);
        const wav_name = try std.fmt.allocPrint(arena, "{s}.wav", .{name});
        try out.writeFile(io, .{ .sub_path = wav_name, .data = all });
        const at = lines.written().len;
        const ticks = (all.len - @sizeOf(Wav)) / Wav.frame_bytes * tps / rate;
        const alike = try engine.Meter.likeness(gpa, pcm, rate, channels, alike_ms);
        const line = "{s} lufs={d:.1} peak_db={d:.1} clicks={d} alike={d:.2} mix_us={d:.1}{s}\n";
        try lines.writer.print(line, .{
            wav_name,
            loudness.integrated() orelse -std.math.inf(f32),
            o.sound.peak_db,
            o.sound.clicks,
            alike,
            @as(f64, @floatFromInt(o.mix_ns)) / 1000 / @as(f64, @floatFromInt(@max(ticks, 1))),
            if (o.places.len == 0) " moved" else "",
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
    try @import("voices.zig").write(gpa, io, out, &lines.writer);
    try @import("machines.zig").write(gpa, io, out, &lines.writer);
    try @import("wolf.zig").write(gpa, io, out, &lines.writer);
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

// the clips' dir: the one argument, else ~/Documents/rpg-review/listen
fn where(arena: std.mem.Allocator, args: []const []const u8, home: ?[]const u8) ![]const u8 {
    if (args.len > 2) return error.Usage;
    if (args.len == 2) return args[1];
    return std.fs.path.join(arena, &.{ home orelse return error.NoHome, out_dir });
}

test "where the clips go: the given dir, else the review listen dir under home" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    try t.expectEqualStrings("/tmp/clips", try where(a, &.{ "listen", "/tmp/clips" }, "/h"));
    try t.expectEqualStrings("/h/Documents/rpg-review/listen", try where(a, &.{"listen"}, "/h"));
    try t.expectError(error.NoHome, where(a, &.{"listen"}, null));
    try t.expectError(error.Usage, where(a, &.{ "listen", "a", "b" }, "/h"));
}

// main is left out of zig build test: it would compile the sim a second time (7 s, 2 gb)
test "the wav header: 44 bytes, s16 stereo at the game's rate, its sizes" {
    const t = std.testing;
    const h = Wav.header(4 * rate);
    try t.expectEqual(44, h.len);
    try t.expectEqualStrings("RIFF", h[0..4]);
    try t.expectEqualStrings("WAVEfmt ", h[8..16]);
    try t.expectEqualStrings("data", h[36..40]);
    const int = std.mem.readInt;
    try t.expectEqual(36 + 4 * rate, int(u32, h[4..8], .little));
    try t.expectEqual(2, int(u16, h[22..24], .little));
    try t.expectEqual(rate, int(u32, h[24..28], .little));
    try t.expectEqual(4 * rate, int(u32, h[28..32], .little));
    try t.expectEqual(16, int(u16, h[34..36], .little));
    try t.expectEqual(4 * rate, int(u32, h[40..44], .little));
}
