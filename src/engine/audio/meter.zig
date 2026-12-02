// how loud a stream of interleaved s16 samples is: rms and peak in db (0 db = full scale),
// the share of 10 ms windows under `quiet_db` (silence), samples at full scale (clipped),
// clicks (a jump between neighbor samples that stands out from the jumps around it).
// fed in pieces of any length (`add`), so a whole run needs no buffer. `Tone` measures
// the power of one pitch (goertzel).
const std = @import("std");

const Meter = @This();

pub const quiet_db = -50.0;
const window_ms = 10;
const full_scale = 32768.0;
const max_channels = 8;
// clicks: a 1 ms block whose largest first difference (any channel, each against its own
// last sample) is over `click_floor` and `click_ratio` times the largest of the blocks
// `click_side` before and after it. the largest, not the median: a pulse under 250 hz
// has edges in fewer than half the blocks. calibration: kb/testing.txt
const click_block_ms = 1;
const click_side = 5;
const click_span = 2 * click_side + 1;
const click_ratio = 3;
const click_floor = 300;

pub const Stretch = struct { rms_db: f32, peak_db: f32, silent: f32, clipped: u64, clicks: u64 };

// samples (all channels) per window
win: u32,
in_win: u32 = 0,
win_sum: f64 = 0,
sum: f64 = 0,
peak: f64 = 0,
windows: u64 = 0,
silent: u64 = 0,
clipped: u64 = 0,
channels: u32,
channel: u32 = 0,
last: [max_channels]i16 = @splat(0),
// samples (all channels) per click block
block: u32,
in_block: u32 = 0,
block_jump: u16 = 0,
// the last `click_span` block jumps, oldest overwritten, silence before the stream
jumps: [click_span]u16 = @splat(0),
blocks: u64 = 0,
clicks: u64 = 0,

pub fn init(rate: u32, channels: u32) Meter {
    std.debug.assert(channels >= 1 and channels <= max_channels);
    return .{
        .win = rate * window_ms / 1000 * channels,
        .channels = channels,
        .block = rate * click_block_ms / 1000 * channels,
    };
}

pub fn add(self: *Meter, samples: []const i16) void {
    for (samples) |s| {
        if (s == std.math.maxInt(i16) or s == std.math.minInt(i16)) self.clipped += 1;
        const v = @as(f64, @floatFromInt(s)) / full_scale;
        self.win_sum += v * v;
        self.peak = @max(self.peak, @abs(v));
        self.in_win += 1;
        if (self.in_win == self.win) self.close_window();
        const jump: u16 = @intCast(@abs(@as(i32, s) - self.last[self.channel]));
        self.last[self.channel] = s;
        self.channel += 1;
        if (self.channel == self.channels) self.channel = 0;
        self.block_jump = @max(self.block_jump, jump);
        self.in_block += 1;
        if (self.in_block == self.block) self.close_block();
    }
}

fn close_window(self: *Meter) void {
    self.sum += self.win_sum;
    self.windows += 1;
    if (db(@sqrt(self.win_sum / @as(f64, @floatFromInt(self.win)))) < quiet_db) self.silent += 1;
    self.win_sum = 0;
    self.in_win = 0;
}

fn close_block(self: *Meter) void {
    self.jumps[self.blocks % click_span] = self.block_jump;
    self.blocks += 1;
    self.block_jump = 0;
    self.in_block = 0;
    if (self.blocks <= click_side) return;
    const mid = (self.blocks - 1 - click_side) % click_span;
    var around: u32 = 0;
    for (self.jumps, 0..) |j, i| around = if (i == mid) around else @max(around, j);
    const jump: u32 = self.jumps[mid];
    if (jump > click_floor and jump > click_ratio * around) self.clicks += 1;
}

// the stretch so far, whole windows only (clicks: blocks with `click_side` blocks after)
pub fn result(self: *const Meter) Stretch {
    const n: f64 = @floatFromInt(@max(self.windows * self.win, 1));
    const w: f32 = @floatFromInt(@max(self.windows, 1));
    return .{
        .rms_db = db(@sqrt(self.sum / n)),
        .peak_db = db(self.peak),
        .silent = @as(f32, @floatFromInt(self.silent)) / w,
        .clipped = self.clipped,
        .clicks = self.clicks,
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

// the power of one frequency in a mono stream (goertzel), fed in pieces like the meter
pub const Tone = struct {
    coeff: f64,
    s1: f64 = 0,
    s2: f64 = 0,

    pub fn init(freq: f64, rate: u32) Tone {
        return .{ .coeff = 2 * @cos(std.math.tau * freq / @as(f64, @floatFromInt(rate))) };
    }

    pub fn add(self: *Tone, samples: []const i16) void {
        for (samples) |s| {
            const s0 = @as(f64, @floatFromInt(s)) / full_scale + self.coeff * self.s1 - self.s2;
            self.s2 = self.s1;
            self.s1 = s0;
        }
    }

    // |dft bin|^2: a full scale sine on the bin over n samples gives (n / 2)^2
    pub fn power(self: Tone) f64 {
        return self.s1 * self.s1 + self.s2 * self.s2 - self.coeff * self.s1 * self.s2;
    }
};

pub fn tone_power(samples: []const i16, freq: f64, rate: u32) f64 {
    var t: Tone = .init(freq, rate);
    t.add(samples);
    return t.power();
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
    for (&wave, 0..) |*s, i| s.* = @intFromFloat(6000 * @sin(@as(f32, @floatFromInt(i)) * 0.03));
    wave[3001] +%= 4000;
    var m = init(32000, 2);
    var at: usize = 0;
    while (at < wave.len) : (at += 533) m.add(wave[at..@min(wave.len, at + 533)]);
    try std.testing.expectEqual(measure(&wave, 32000, 2), m.result());
    try std.testing.expectEqual(@as(u64, 1), m.result().clicks);
}

fn pulse(out: []i16, period: usize, duty: usize, amp: i16) void {
    for (out, 0..) |*s, i| s.* = if (i % period < duty) amp else -amp;
}

test "clicks: pulse edges and smooth slopes are none, a lone jump is one" {
    const t = std.testing;
    var wave: [16000]i16 = undefined;
    pulse(&wave, 133, 17, 8000);
    try t.expectEqual(@as(u64, 0), measure(&wave, 32000, 1).clicks);
    for (&wave, 0..) |*s, i| s.* = @intFromFloat(9000 * @sin(@as(f32, @floatFromInt(i)) * 0.05));
    try t.expectEqual(@as(u64, 0), measure(&wave, 32000, 1).clicks);
    wave[8000] +%= 3000;
    try t.expectEqual(@as(u64, 1), measure(&wave, 32000, 1).clicks);
    const quiet: [16000]i16 = @splat(0);
    var tick = quiet;
    tick[9000] = click_floor / 2;
    try t.expectEqual(@as(u64, 0), measure(&tick, 32000, 1).clicks);
}

test "clicks: a sound cut off mid wave clicks in either channel" {
    var wave: [16000]i16 = @splat(0);
    for (0..4000) |i| {
        wave[2 * i + 1] = @intFromFloat(6000 * @sin(@as(f32, @floatFromInt(i)) * 0.03));
    }
    try std.testing.expectEqual(@as(u64, 1), measure(&wave, 32000, 2).clicks);
}

test "tone: a sine is strong at its frequency and weak a semitone off" {
    const t = std.testing;
    const rate = 32000;
    var wave: [3200]i16 = undefined;
    const f = 800.0;
    for (&wave, 0..) |*s, i| {
        const x = std.math.tau * f * @as(f64, @floatFromInt(i)) / rate;
        s.* = @intFromFloat(@round(@sin(x) * 32767));
    }
    const on = tone_power(&wave, f, rate);
    try t.expectApproxEqRel(@as(f64, 1600 * 1600), on, 1e-3);
    try t.expect(on > 100 * tone_power(&wave, f * 1.0595, rate));
    try t.expect(on > 100 * tone_power(&wave, f / 1.0595, rate));
    var t2: Tone = .init(f, rate);
    t2.add(wave[0..1000]);
    t2.add(wave[1000..]);
    try t.expectEqual(on, t2.power());
}
