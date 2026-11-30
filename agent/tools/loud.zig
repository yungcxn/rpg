// loud: how loud a raw s16le recording is, per stretch of time, and how much of it is
// silence (10 ms windows under `quiet_db`).
// usage: zig run -O ReleaseFast agent/tools/loud.zig -- <file.raw> <rate> <channels> [secs]
const std = @import("std");

const quiet_db = -50.0;
const window_ms = 10;

pub const Stretch = struct { rms_db: f32, peak_db: f32, silent: f32 };

fn db(v: f64) f32 {
    return @floatCast(20 * std.math.log10(@max(v, 1e-9)));
}

// one stretch of interleaved samples
pub fn measure(samples: []const i16, rate: u32, channels: u32) Stretch {
    const win = rate * window_ms / 1000 * channels;
    var sum: f64 = 0;
    var peak: f64 = 0;
    var windows: u32 = 0;
    var silent: u32 = 0;
    var at: usize = 0;
    while (at + win <= samples.len) : (at += win) {
        var w: f64 = 0;
        for (samples[at..][0..win]) |s| {
            const v = @as(f64, @floatFromInt(s)) / 32768;
            w += v * v;
            peak = @max(peak, @abs(v));
        }
        sum += w;
        windows += 1;
        if (db(@sqrt(w / @as(f64, @floatFromInt(win)))) < quiet_db) silent += 1;
    }
    const n: f64 = @floatFromInt(@max(windows * win, 1));
    return .{
        .rms_db = db(@sqrt(sum / n)),
        .peak_db = db(peak),
        .silent = @as(f32, @floatFromInt(silent)) / @as(f32, @floatFromInt(@max(windows, 1))),
    };
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 4) {
        std.debug.print("usage: loud <file.raw> <rate> <channels> [secs per line]\n", .{});
        std.process.exit(2);
    }
    const rate = try std.fmt.parseInt(u32, args[2], 10);
    const channels = try std.fmt.parseInt(u32, args[3], 10);
    const secs = if (args.len > 4) try std.fmt.parseFloat(f32, args[4]) else 1;
    const io = init.io;
    const bytes = try std.Io.Dir.cwd().readFileAlloc(io, args[1], arena, .unlimited);
    const samples = std.mem.bytesAsSlice(i16, bytes[0 .. bytes.len / 2 * 2]);
    const step: usize = @intFromFloat(secs * @as(f32, @floatFromInt(rate * channels)));
    var at: usize = 0;
    var line: u32 = 0;
    while (at < samples.len) : (at += step) {
        const s = measure(@alignCast(samples[at..@min(samples.len, at + step)]), rate, channels);
        std.debug.print("{d:>6.1}s rms {d:>6.1} db peak {d:>6.1} db silent {d:>3.0}%\n", .{
            @as(f32, @floatFromInt(line)) * secs, s.rms_db, s.peak_db, s.silent * 100,
        });
        line += 1;
    }
    const all = measure(@alignCast(samples), rate, channels);
    std.debug.print("all    rms {d:>6.1} db peak {d:>6.1} db silent {d:>3.0}%\n", .{
        all.rms_db, all.peak_db, all.silent * 100,
    });
}

test "silence is silent, a full square is 0 db and never silent" {
    const t = std.testing;
    const quiet: [3200]i16 = @splat(0);
    const q = measure(&quiet, 32000, 1);
    try t.expectEqual(@as(f32, 1), q.silent);
    var square: [3200]i16 = undefined;
    for (&square, 0..) |*s, i| s.* = if (i % 2 == 0) 32767 else -32768;
    const l = measure(&square, 32000, 1);
    try t.expectApproxEqAbs(@as(f32, 0), l.rms_db, 0.01);
    try t.expectEqual(@as(f32, 0), l.silent);
}

test "half the time quiet reads as half silent" {
    var x: [6400]i16 = @splat(0);
    for (x[0..3200]) |*s| s.* = 8000;
    try std.testing.expectApproxEqAbs(@as(f32, 0.5), measure(&x, 32000, 1).silent, 0.01);
}
