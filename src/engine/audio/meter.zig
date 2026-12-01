// how loud a stream of interleaved s16 samples is: rms and peak in db (0 db = full scale),
// the share of 10 ms windows under `quiet_db` (silence), samples at full scale (clipped).
// fed in pieces of any length (`add`), so a whole run needs no buffer.
const std = @import("std");

const Meter = @This();

pub const quiet_db = -50.0;
const window_ms = 10;
const full_scale = 32768.0;

pub const Stretch = struct { rms_db: f32, peak_db: f32, silent: f32, clipped: u64 };

// samples (all channels) per window
win: u32,
in_win: u32 = 0,
win_sum: f64 = 0,
sum: f64 = 0,
peak: f64 = 0,
windows: u64 = 0,
silent: u64 = 0,
clipped: u64 = 0,

pub fn init(rate: u32, channels: u32) Meter {
    return .{ .win = rate * window_ms / 1000 * channels };
}

pub fn add(self: *Meter, samples: []const i16) void {
    for (samples) |s| {
        if (s == std.math.maxInt(i16) or s == std.math.minInt(i16)) self.clipped += 1;
        const v = @as(f64, @floatFromInt(s)) / full_scale;
        self.win_sum += v * v;
        self.peak = @max(self.peak, @abs(v));
        self.in_win += 1;
        if (self.in_win == self.win) self.close_window();
    }
}

fn close_window(self: *Meter) void {
    self.sum += self.win_sum;
    self.windows += 1;
    if (db(@sqrt(self.win_sum / @as(f64, @floatFromInt(self.win)))) < quiet_db) self.silent += 1;
    self.win_sum = 0;
    self.in_win = 0;
}

// the stretch so far, whole windows only
pub fn result(self: *const Meter) Stretch {
    const n: f64 = @floatFromInt(@max(self.windows * self.win, 1));
    const w: f32 = @floatFromInt(@max(self.windows, 1));
    return .{
        .rms_db = db(@sqrt(self.sum / n)),
        .peak_db = db(self.peak),
        .silent = @as(f32, @floatFromInt(self.silent)) / w,
        .clipped = self.clipped,
    };
}

pub fn measure(samples: []const i16, rate: u32, channels: u32) Stretch {
    var m = init(rate, channels);
    m.add(samples);
    return m.result();
}

fn db(v: f64) f32 {
    return @floatCast(20 * std.math.log10(@max(v, 1e-9)));
}

test "silence is silent, a full square is 0 db, never silent, and clips" {
    const t = std.testing;
    const quiet: [3200]i16 = @splat(0);
    const q = measure(&quiet, 32000, 1);
    try t.expectEqual(@as(f32, 1), q.silent);
    var square: [3200]i16 = undefined;
    for (&square, 0..) |*s, i| s.* = if (i % 2 == 0) 32767 else -32768;
    const l = measure(&square, 32000, 1);
    try t.expectApproxEqAbs(@as(f32, 0), l.rms_db, 0.01);
    try t.expectEqual(@as(f32, 0), l.silent);
    try t.expectEqual(@as(u64, 3200), l.clipped);
}

test "fed in pieces it measures the same as at once" {
    var wave: [6400]i16 = undefined;
    for (&wave, 0..) |*s, i| s.* = @intCast(@as(i32, @intCast(i % 200)) * 50 - 5000);
    var m = init(32000, 2);
    var at: usize = 0;
    while (at < wave.len) : (at += 533) m.add(wave[at..@min(wave.len, at + 533)]);
    try std.testing.expectEqual(measure(&wave, 32000, 2), m.result());
}
