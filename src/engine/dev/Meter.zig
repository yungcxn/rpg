//! loudness measurement of an s16 sample stream: rms, peak, silence, clips, clicks, lufs

const std = @import("std");

const Meter = @This();

pub const quiet_db = -50.0;
const window_ms = 10;
const full_scale = 32768.0;
const max_channels = 8;
// clicks: a 1 ms block whose largest first difference (any channel, each against its own
// last sample) is over `click_floor` and `click_ratio` times the largest of the blocks
// `click_side` before and after it. the largest, not the median: a pulse under 250 hz
// has edges in fewer than half the blocks. a block holding a narrow pulse (an edge and
// its edge back, alike in size, `pair_frames` or more apart) is held against the blocks
// `pair_side` around it instead: a pulse train down to 100 hz is a buzz, a lone pulse
// still clicks. calibration: kb/testing.txt
const click_block_ms = 1;
const click_side = 5;
const pair_side = 10;
const pair_frames = 2;
const click_span = 2 * pair_side + 1;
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
// the block's largest rise and fall and the frames they are at
rise: u16 = 0,
fall: u16 = 0,
rise_at: u32 = 0,
fall_at: u32 = 0,
// the last `click_span` block jumps and pulse flags, oldest overwritten, silence before
jumps: [click_span]u16 = @splat(0),
pairs: [click_span]bool = @splat(false),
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
    for (samples) |sample| {
        if (sample == std.math.maxInt(i16) or sample == std.math.minInt(i16)) self.clipped += 1;
        const level = @as(f64, @floatFromInt(sample)) / full_scale;
        self.win_sum += level * level;
        self.peak = @max(self.peak, @abs(level));
        self.in_win += 1;
        if (self.in_win == self.win) self.close_window();

        const diff = @as(i32, sample) - self.last[self.channel];
        const jump: u16 = @intCast(@abs(diff));
        const frame = self.in_block / self.channels;
        if (diff > 0 and jump > self.rise) {
            self.rise = jump;
            self.rise_at = frame;
        }
        if (diff < 0 and jump > self.fall) {
            self.fall = jump;
            self.fall_at = frame;
        }

        self.last[self.channel] = sample;
        self.channel += 1;
        if (self.channel == self.channels) self.channel = 0;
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
    const small = @min(self.rise, self.fall);
    const big = @max(self.rise, self.fall);
    const apart = @max(self.rise_at, self.fall_at) - @min(self.rise_at, self.fall_at);
    self.jumps[self.blocks % click_span] = big;
    self.pairs[self.blocks % click_span] = 3 * @as(u32, small) >= 2 * @as(u32, big) and
        apart >= pair_frames;
    self.blocks += 1;
    self.rise = 0;
    self.fall = 0;
    self.in_block = 0;
    if (self.blocks <= pair_side) return;

    const mid = (self.blocks - 1 - pair_side) % click_span;
    var near: u32 = 0;
    var wide: u32 = 0;
    for (self.jumps, 0..) |other, i| {
        if (i == mid) continue;
        const offset = (i + click_span - mid) % click_span;
        wide = @max(wide, other);
        if (@min(offset, click_span - offset) <= click_side) near = @max(near, other);
    }

    const around = if (self.pairs[mid]) wide else near;
    const jump: u32 = self.jumps[mid];
    if (jump > click_floor and jump > click_ratio * around) self.clicks += 1;
}

// the stretch so far, whole windows only (clicks: blocks with `pair_side` blocks after)
pub fn result(self: *const Meter) Stretch {
    const sample_count: f64 = @floatFromInt(@max(self.windows * self.win, 1));
    const window_count: f32 = @floatFromInt(@max(self.windows, 1));
    return .{
        .rms_db = db(@sqrt(self.sum / sample_count)),
        .peak_db = db(self.peak),
        .silent = @as(f32, @floatFromInt(self.silent)) / window_count,
        .clipped = self.clipped,
        .clicks = self.clicks,
    };
}

pub fn measure(samples: []const i16, rate: u32, channels: u32) Stretch {
    var meter = init(rate, channels);
    meter.add(samples);
    return meter.result();
}

fn db(amplitude: f64) f32 {
    return @floatCast(20 * std.math.log10(@max(amplitude, 1e-9)));
}

// how alike the two most alike `span_ms` windows of a stream are: the pearson correlation
// of their 10 ms rms envelopes over every pair (1: one repeats the other, an audible loop)
pub fn likeness(
    gpa: std.mem.Allocator,
    samples: []const i16,
    rate: u32,
    channels: u32,
    span_ms: u32,
) !f32 {
    const window_samples = rate * window_ms / 1000 * channels;
    const envelope = try gpa.alloc(f64, samples.len / window_samples);
    defer gpa.free(envelope);
    for (envelope, 0..) |*level, i| {
        var sum: f64 = 0;
        for (samples[i * window_samples ..][0..window_samples]) |sample| {
            const x: f64 = @floatFromInt(sample);
            sum += x * x;
        }
        level.* = @sqrt(sum / @as(f64, @floatFromInt(window_samples)));
    }

    const span = span_ms / window_ms;
    const spans = envelope.len / span;
    var most: f64 = -1;
    for (0..spans) |a| for (a + 1..spans) |b| {
        most = @max(most, pearson(envelope[a * span ..][0..span], envelope[b * span ..][0..span]));
    };
    return @floatCast(most);
}

fn pearson(a: []const f64, b: []const f64) f64 {
    const n: f64 = @floatFromInt(a.len);
    var ma: f64 = 0;
    var mb: f64 = 0;
    for (a, b) |x, y| {
        ma += x;
        mb += y;
    }
    ma /= n;
    mb /= n;

    var ab: f64 = 0;
    var aa: f64 = 0;
    var bb: f64 = 0;
    for (a, b) |x, y| {
        ab += (x - ma) * (y - mb);
        aa += (x - ma) * (x - ma);
        bb += (y - mb) * (y - mb);
    }
    return if (aa == 0 or bb == 0) 0 else ab / @sqrt(aa * bb);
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
        for (samples) |sample| {
            const level = @as(f64, @floatFromInt(sample)) / full_scale;
            const s0 = level + self.coeff * self.s1 - self.s2;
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
    var tone: Tone = .init(freq, rate);
    tone.add(samples);
    return tone.power();
}

/// the goertzel power at `freq` over the louder semitone neighbour: a held note reads high
pub fn pitch_margin(samples: []const i16, freq: f64, rate: u32) f64 {
    const semitone = comptime std.math.pow(f64, 2, 1.0 / 12.0);
    const up = tone_power(samples, freq * semitone, rate);
    const down = tone_power(samples, freq / semitone, rate);
    return tone_power(samples, freq, rate) / @max(up, down);
}

/// the share of the energy under `hz` (the dc taken out first: a pulse's mean is no body)
pub fn low_share(samples: []const i16, hz: f32, rate: u32) f32 {
    const rate_hz: f32 = @floatFromInt(rate);
    const dc_pole = 1 - @exp(-std.math.tau * 30 / rate_hz);
    const pole = 1 - @exp(-std.math.tau * hz / rate_hz);
    var dc: f32 = 0;
    var once: f32 = 0;
    var twice: f32 = 0;
    var low: f64 = 0;
    var all: f64 = 0;
    for (samples) |sample| {
        dc += dc_pole * (@as(f32, @floatFromInt(sample)) - dc);
        const level = @as(f32, @floatFromInt(sample)) - dc;
        once += pole * (level - once);
        twice += pole * (once - twice);
        low += twice * twice;
        all += level * level;
    }
    return @floatCast(low / all);
}

/// the share of the energy in one narrow tone inside the band `low_hz` to `high_hz`, frame by
/// frame (1024 samples, hann, half overlap): what reads as a squeak
pub fn narrow_tone(samples: []const i16, rate: u32, low_hz: f32, high_hz: f32) f32 {
    const n = 1024;
    var re: [n]f32 = undefined;
    var im: [n]f32 = undefined;
    var tone: f32 = 0;
    var all: f32 = 0;
    var at: usize = 0;
    while (at + n / 2 < samples.len) : (at += n / 2) {
        for (&re, &im, 0..) |*real, *imaginary, k| {
            const v: f32 = if (at + k < samples.len) @floatFromInt(samples[at + k]) else 0;
            const window = 0.5 - 0.5 * @cos(std.math.tau * @as(f32, @floatFromInt(k)) / n);
            real.* = v * window;
            imaginary.* = 0;
        }
        fft(&re, &im);
        var best: usize = 3;
        var energy: f32 = 0;
        for (3..n / 2) |k| {
            const power = re[k] * re[k] + im[k] * im[k];
            energy += power;
            if (power > re[best] * re[best] + im[best] * im[best]) best = k;
        }
        var near: f32 = 0;
        for (best - 1..@min(best + 2, n / 2)) |k| near += re[k] * re[k] + im[k] * im[k];
        const hz = @as(f32, @floatFromInt(best)) * @as(f32, @floatFromInt(rate)) / n;
        if (hz > low_hz and hz < high_hz) tone += near;
        all += energy;
    }
    return tone / @max(all, 1);
}

/// in place radix 2 fft, `re.len` a power of two
pub fn fft(re: []f32, im: []f32) void {
    const n = re.len;
    var j: usize = 0;
    for (1..n) |i| {
        var bit = n >> 1;
        while (j & bit != 0) : (bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) {
            std.mem.swap(f32, &re[i], &re[j]);
            std.mem.swap(f32, &im[i], &im[j]);
        }
    }
    var len: usize = 2;
    while (len <= n) : (len <<= 1) {
        const turn = -std.math.tau / @as(f32, @floatFromInt(len));
        var i: usize = 0;
        while (i < n) : (i += len) {
            for (0..len / 2) |k| {
                const wr = @cos(turn * @as(f32, @floatFromInt(k)));
                const wi = @sin(turn * @as(f32, @floatFromInt(k)));
                const h = i + k + len / 2;
                const vr = re[h] * wr - im[h] * wi;
                const vi = re[h] * wi + im[h] * wr;
                re[h] = re[i + k] - vr;
                im[h] = im[i + k] - vi;
                re[i + k] += vr;
                im[i + k] += vi;
            }
        }
    }
}

/// the cracks a sound strikes: 5 ms frames whose step energy passes half the loudest, apart by
/// a fall under a fifth of it; `first` when the first lands, in seconds
pub const Strikes = struct { n: usize, first: f32 };

pub fn strikes(samples: []const i16, rate: u32) Strikes {
    const frame = rate / 200;
    const frames = samples.len / frame;
    var top: f32 = 0;
    for (0..frames) |f| top = @max(top, step_energy(samples, f, frame));
    var out: Strikes = .{ .n = 0, .first = 0 };
    var quiet = true;
    for (0..frames) |f| {
        const energy = step_energy(samples, f, frame);
        if (quiet and energy > top / 2) {
            if (out.n == 0) out.first =
                @as(f32, @floatFromInt(f * frame)) / @as(f32, @floatFromInt(rate));
            out.n += 1;
            quiet = false;
        } else if (energy < top / 5) quiet = true;
    }
    return out;
}

fn step_energy(samples: []const i16, f: usize, frame: usize) f32 {
    var energy: f32 = 0;
    for (@max(f * frame, 1)..(f + 1) * frame) |i| {
        const step: f32 = @floatFromInt(@as(i32, samples[i]) - samples[i - 1]);
        energy += step * step;
    }
    return energy;
}

/// the energy of the sample to sample steps over the energy (a low tone near 0, white noise
/// near 2): hiss under a voice shows here, not in its loudness
pub fn brightness(samples: []const i16) f32 {
    var steps: f64 = 0;
    var energy: f64 = 0;
    for (samples[1..], samples[0 .. samples.len - 1]) |sample, before| {
        const step: f64 = @as(f64, @floatFromInt(sample)) - @as(f64, @floatFromInt(before));
        steps += step * step;
        energy += @as(f64, @floatFromInt(sample)) * @as(f64, @floatFromInt(sample));
    }
    return @floatCast(steps / energy);
}

// one filter stage, b over a normalized to a0 = 1
pub const Biquad = struct { b: [3]f64, a: [2]f64 };

// bs.1770 k weighting at `rate`: a high shelf (the head), then a high pass (rlb), both from
// the analog prototype as libebur128 does; at 48 khz they are the itu table
const shelf_hz = 1681.974450955533;
const shelf_q = 0.7071752369554196;
const shelf_db: f64 = 3.999843853973347;
const shelf_vb = 0.4996667741545416;
const high_pass_hz = 38.13547087602444;
const high_pass_q = 0.5003270373238773;

pub fn k_weighting(rate: f64) [2]Biquad {
    const k = @tan(std.math.pi * shelf_hz / rate);
    const q = shelf_q;
    const vh = std.math.pow(f64, 10, shelf_db / 20);
    const vb = std.math.pow(f64, vh, shelf_vb);
    const a0 = 1 + k / q + k * k;
    const lift = vb * k / q;

    const r = @tan(std.math.pi * high_pass_hz / rate);
    const rq = high_pass_q;
    const r0 = 1 + r / rq + r * r;
    return .{ .{
        .b = .{ (vh + lift + k * k) / a0, 2 * (k * k - vh) / a0, (vh - lift + k * k) / a0 },
        .a = .{ 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0 },
    }, .{
        .b = .{ 1, -2, 1 },
        .a = .{ 2 * (r * r - 1) / r0, (1 - r / rq + r * r) / r0 },
    } };
}

// integrated loudness in lufs (itu-r bs.1770-4, ebu r128) of interleaved s16, every channel
// weighted 1: k weighted mean square over 400 ms blocks every 100 ms, blocks under -70
// lufs dropped, then those 10 lu under the mean of the rest. blocks go into a histogram of
// `bin_lu` bins (as libebur128), so a run of any length needs no buffer
pub const Loudness = struct {
    const steps_per_block = 4;
    const absolute_gate = -70.0;
    const relative_gate = 10.0;
    const bin_lu = 0.1;
    const bins = 800;

    k: [2]Biquad,
    channels: u32,
    channel: u32 = 0,
    // transposed direct form 2 state per channel and stage
    z: [max_channels][2][2]f64 = @splat(@splat(@splat(0))),
    // samples (all channels) per 100 ms step
    step: u32,
    in_step: u32 = 0,
    step_sum: f64 = 0,
    sums: [steps_per_block]f64 = @splat(0),
    steps: u64 = 0,
    count: [bins]u32 = @splat(0),
    energy: [bins]f64 = @splat(0),

    pub fn init(rate: u32, channels: u32) Loudness {
        std.debug.assert(channels >= 1 and channels <= max_channels);
        return .{
            .k = k_weighting(@floatFromInt(rate)),
            .channels = channels,
            .step = rate / 10 * channels,
        };
    }

    pub fn add(self: *Loudness, samples: []const i16) void {
        for (samples) |sample| {
            const z = &self.z[self.channel];
            const x = @as(f64, @floatFromInt(sample)) / full_scale;
            const y = filter(&self.k[1], &z[1], filter(&self.k[0], &z[0], x));
            self.step_sum += y * y;

            self.channel += 1;
            if (self.channel == self.channels) self.channel = 0;
            self.in_step += 1;
            if (self.in_step == self.step) self.close_step();
        }
    }

    fn filter(f: *const Biquad, z: *[2]f64, x: f64) f64 {
        const y = f.b[0] * x + z[0];
        z[0] = f.b[1] * x - f.a[0] * y + z[1];
        z[1] = f.b[2] * x - f.a[1] * y;
        return y;
    }

    fn close_step(self: *Loudness) void {
        self.sums[self.steps % steps_per_block] = self.step_sum;
        self.steps += 1;
        self.step_sum = 0;
        self.in_step = 0;
        if (self.steps < steps_per_block) return;

        var sum: f64 = 0;
        for (self.sums) |step_sum| sum += step_sum;
        const frames: f64 = @floatFromInt(steps_per_block * self.step / self.channels);
        const power = sum / frames;
        const loudness = lufs(power);
        if (!(loudness > absolute_gate)) return;

        const bin: usize = @intFromFloat(@min((loudness - absolute_gate) / bin_lu, bins - 1));
        self.count[bin] += 1;
        self.energy[bin] += power;
    }

    // null when no block is over the absolute gate
    pub fn integrated(self: *const Loudness) ?f32 {
        const all = self.mean_from(0) orelse return null;
        const gate = lufs(all) - relative_gate;
        const from: usize = @intFromFloat(@max((gate - absolute_gate) / bin_lu, 0));
        return @floatCast(lufs(self.mean_from(@min(from, bins - 1)) orelse return null));
    }

    fn mean_from(self: *const Loudness, bin: usize) ?f64 {
        var blocks: u64 = 0;
        var sum: f64 = 0;
        for (self.count[bin..], self.energy[bin..]) |count, energy| {
            blocks += count;
            sum += energy;
        }
        return if (blocks == 0) null else sum / @as(f64, @floatFromInt(blocks));
    }

    fn lufs(power: f64) f64 {
        return -0.691 + 10 * std.math.log10(power);
    }
};

test "silence is silent, a full square is 0 db, never silent, and clips" {
    const t = std.testing;
    const quiet: [3200]i16 = @splat(0);
    try t.expectEqual(@as(f32, 1), measure(&quiet, 32000, 1).silent);

    var square: [3200]i16 = undefined;
    for (&square, 0..) |*s, i| s.* = if (i % 2 == 0) 32767 else -32768;
    const loud = measure(&square, 32000, 1);
    try t.expectApproxEqAbs(@as(f32, 0), loud.rms_db, 0.01);
    try t.expectEqual(@as(f32, 0), loud.silent);
    try t.expectEqual(@as(u64, 3200), loud.clipped);
}

test "likeness: a loop is 1, independent noise bursts are not alike" {
    const t = std.testing;
    const rate = 8000;
    var loop: [4 * rate]i16 = undefined;
    var rng: u32 = 7;
    for (&loop, 0..) |*s, i| {
        rng ^= rng << 13;
        rng ^= rng >> 17;
        rng ^= rng << 5;
        const burst = (i % rate) < rate / 5;
        s.* = if (burst) @as(i16, @truncate(@as(i32, @bitCast(rng)) >> 18)) else 0;
    }
    try t.expect(try likeness(t.allocator, &loop, rate, 1, 1000) > 0.95);
    // the same burst at another place in every second
    var moved: [4 * rate]i16 = @splat(0);
    for ([_]usize{ 977, 3708, 39, 2770 }, 0..) |at, k|
        @memcpy(moved[k * rate + at ..][0 .. rate / 5], loop[0 .. rate / 5]);
    try t.expect(try likeness(t.allocator, &moved, rate, 1, 1000) < 0.9);
}

test "fed in pieces it measures the same as at once" {
    var wave: [6400]i16 = undefined;
    for (&wave, 0..) |*s, i| s.* = @intFromFloat(6000 * @sin(@as(f32, @floatFromInt(i)) * 0.03));
    wave[3001] +%= 4000;
    var meter = init(32000, 2);
    var at: usize = 0;
    while (at < wave.len) : (at += 533) meter.add(wave[at..@min(wave.len, at + 533)]);
    try std.testing.expectEqual(measure(&wave, 32000, 2), meter.result());
    try std.testing.expectEqual(@as(u64, 1), meter.result().clicks);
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

test "clicks: a narrow pulse train is none, a lone narrow pulse or a train cut is one" {
    const t = std.testing;
    var wave: [16000]i16 = undefined;
    const period = 6 * 32;
    pulse(&wave, period, 12, 8000);
    const fade = 10 * period;
    for (wave[0..fade], 0..) |*s, i| {
        const at: i32 = @intCast(i);
        s.* = @intCast(@divTrunc(s.* * at, fade));
    }
    try t.expectEqual(@as(u64, 0), measure(&wave, 32000, 1).clicks);
    @memset(wave[42 * period + 6 ..], 0);
    try t.expectEqual(@as(u64, 1), measure(&wave, 32000, 1).clicks);
    var lone: [16000]i16 = @splat(0);
    @memset(lone[8000..8012], 8000);
    try t.expectEqual(@as(u64, 1), measure(&lone, 32000, 1).clicks);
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
    const freq = 800.0;
    for (&wave, 0..) |*s, i| {
        const x = std.math.tau * freq * @as(f64, @floatFromInt(i)) / rate;
        s.* = @intFromFloat(@round(@sin(x) * 32767));
    }
    const on = tone_power(&wave, freq, rate);
    try t.expectApproxEqRel(@as(f64, 1600 * 1600), on, 1e-3);
    try t.expect(on > 100 * tone_power(&wave, freq * 1.0595, rate));
    try t.expect(on > 100 * tone_power(&wave, freq / 1.0595, rate));

    var pieces: Tone = .init(freq, rate);
    pieces.add(wave[0..1000]);
    pieces.add(wave[1000..]);
    try t.expectEqual(on, pieces.power());
}

test "k weighting at 48 khz is the bs.1770 table" {
    const want = [2]Biquad{ .{
        .b = .{ 1.53512485958697, -2.69169618940638, 1.19839281085285 },
        .a = .{ -1.69065929318241, 0.73248077421585 },
    }, .{ .b = .{ 1, -2, 1 }, .a = .{ -1.99004745483398, 0.99007225036621 } } };
    const got = k_weighting(48000);
    for (want, got) |w, g| {
        for (w.b, g.b) |x, y| try std.testing.expectApproxEqAbs(x, y, 1e-8);
        for (w.a, g.a) |x, y| try std.testing.expectApproxEqAbs(x, y, 1e-8);
    }
}

// a 1 khz stereo sine `dbfs` loud for `secs`, phase carried in `at`
fn sine_into(loudness: *Loudness, dbfs: f64, secs: u32, at: *u64) void {
    const rate = 32000;
    const amp = std.math.pow(f64, 10, dbfs / 20) * full_scale;
    var buf: [2 * rate / 10]i16 = undefined;
    for (0..secs * 10) |_| {
        for (0..buf.len / 2) |i| {
            const x = std.math.tau * 1000 * @as(f64, @floatFromInt(at.* + i)) / rate;
            const sample: i16 = @intFromFloat(@round(@sin(x) * amp));
            buf[2 * i] = sample;
            buf[2 * i + 1] = sample;
        }
        at.* += buf.len / 2;
        loudness.add(&buf);
    }
}

test "loudness: a 1 khz stereo sine reads its dbfs in lufs (ebu tech 3341 case 1, 2)" {
    for ([_]f64{ -23, -33 }) |dbfs| {
        var loudness: Loudness = .init(32000, 2);
        var at: u64 = 0;
        sine_into(&loudness, dbfs, 5, &at);
        const read = loudness.integrated().?;
        try std.testing.expectApproxEqAbs(@as(f32, @floatCast(dbfs)), read, 0.1);
    }
    const quiet: Loudness = .init(32000, 2);
    try std.testing.expectEqual(null, quiet.integrated());
}

test "loudness: gates drop a stretch under -70 lufs and one 10 lu under the rest" {
    var loudness: Loudness = .init(32000, 2);
    var at: u64 = 0;
    sine_into(&loudness, -80, 5, &at);
    try std.testing.expectEqual(null, loudness.integrated());

    sine_into(&loudness, -36, 5, &at);
    sine_into(&loudness, -23, 20, &at);
    try std.testing.expectApproxEqAbs(@as(f32, -23), loudness.integrated().?, 0.1);
}

test "fft: a sine on bin 8 puts its power there; brightness: a hum is dark, a buzz bright" {
    const n = 64;
    var re: [n]f32 = undefined;
    var im: [n]f32 = @splat(0);
    for (&re, 0..) |*real, i| real.* = @sin(std.math.tau * 8 * @as(f32, @floatFromInt(i)) / n);
    fft(&re, &im);
    for (1..n / 2) |k| if (k != 8) try std.testing.expect(@abs(re[k]) + @abs(im[k]) < 0.01);
    try std.testing.expectApproxEqAbs(@as(f32, n / 2), @abs(im[8]), 0.01);

    var hum: [800]i16 = undefined;
    var buzz: [800]i16 = undefined;
    for (&hum, &buzz, 0..) |*low, *high, i| {
        low.* = @intFromFloat(8000 * @sin(std.math.tau * @as(f32, @floatFromInt(i)) / 160));
        high.* = if (i % 2 == 0) 8000 else -8000;
    }
    try std.testing.expect(brightness(&hum) < 0.01 and brightness(&buzz) > 3.9);
}

test "strikes: two cracks apart by silence are two, the first at its time" {
    const rate = 32000;
    var samples: [rate / 2]i16 = @splat(0);
    samples[rate / 10] = 20000;
    samples[rate * 3 / 10] = -20000;
    const found = strikes(&samples, rate);
    try std.testing.expectEqual(@as(usize, 2), found.n);
    try std.testing.expectApproxEqAbs(@as(f32, 0.1), found.first, 0.006);
}
