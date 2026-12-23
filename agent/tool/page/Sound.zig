//! a sound pane: its wav, the text typed in time with it, its loudness, as zig build listen writes

const std = @import("std");
const Report = @import("Report.zig");
const Spec = @import("Spec.zig");

const Sound = @This();

wav: []const u8,
typing: ?[]const u8,
lufs: ?f32,

pub const wav_end = ".wav";
pub const typing_end = ".typing.json";
const header_len = 44;

/// null when the pane's fault is reported
pub fn read(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    report: *Report,
    pane: Spec.Pane,
    path: []const u8,
) !?Sound {
    const wav = root.readFileAlloc(io, path, gpa, .unlimited) catch |err| {
        try report.fail(pane.line, "{s}: {t}", .{ path, err });
        return null;
    };
    const is_wav = wav.len > header_len and std.mem.eql(u8, wav[0..4], "RIFF") and
        std.mem.eql(u8, wav[8..12], "WAVE");
    if (!is_wav) {
        try report.fail(pane.line, "{s}: no wav, or an empty one", .{path});
        return null;
    }
    const name = std.fs.path.stem(path);
    const folder = std.fs.path.dirname(path) orelse ".";
    const typing_name = try std.mem.concat(gpa, u8, &.{ name, typing_end });
    const typing_path = try std.fs.path.join(gpa, &.{ folder, typing_name });
    const lufs_path = try std.fs.path.join(gpa, &.{ folder, "lufs.txt" });
    const measured = root.readFileAlloc(io, lufs_path, gpa, .unlimited) catch "";
    return .{
        .wav = wav,
        .typing = root.readFileAlloc(io, typing_path, gpa, .unlimited) catch null,
        .lufs = lufs_of(measured, name),
    };
}

/// as its header counts it; 0 without a rate
pub fn length_ms(self: Sound) u64 {
    const bytes_a_second = std.mem.readInt(u32, self.wav[28..32], .little);
    if (bytes_a_second == 0) return 0;
    return (self.wav.len - header_len) * std.time.ms_per_s / bytes_a_second;
}

// "<name>.wav lufs=-18.4 .." a line
fn lufs_of(measured: []const u8, name: []const u8) ?f32 {
    var lines = std.mem.tokenizeScalar(u8, measured, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const file = words.next() orelse continue;
        if (!std.mem.endsWith(u8, file, wav_end)) continue;
        if (!std.mem.eql(u8, file[0 .. file.len - wav_end.len], name)) continue;
        while (words.next()) |word| if (std.mem.startsWith(u8, word, "lufs="))
            return std.fmt.parseFloat(f32, word["lufs=".len..]) catch null;
    }
    return null;
}

/// the louder clip wins an a/b by itself: the gap in lu once it is past 1, else null
pub fn loud_gap(sounds: []const Sound) ?f32 {
    var low: f32 = std.math.inf(f32);
    var high: f32 = -std.math.inf(f32);
    for (sounds) |sound| if (sound.lufs) |lufs| {
        low = @min(low, lufs);
        high = @max(high, lufs);
    };
    return if (high - low > 1) high - low else null;
}

test "a clip's loudness by its name" {
    const measured = "ax.wav lufs=-9.0 peak_db=-1\na.wav lufs=-18.4 peak_db=-5.0 clicks=0\n";
    try std.testing.expectEqual(-18.4, lufs_of(measured, "a"));
    try std.testing.expectEqual(null, lufs_of(measured, "b"));
}

test "the gap counts past 1 lu, a clip without a measure never" {
    const quiet: Sound = .{ .wav = "", .typing = null, .lufs = -20 };
    var louder = quiet;
    louder.lufs = -19.5;
    try std.testing.expectEqual(null, loud_gap(&.{ quiet, louder }));
    louder.lufs = -18;
    try std.testing.expectEqual(2, loud_gap(&.{ quiet, louder }));
    louder.lufs = null;
    try std.testing.expectEqual(null, loud_gap(&.{ quiet, louder }));
}
