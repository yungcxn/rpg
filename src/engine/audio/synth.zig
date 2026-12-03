// chip sound synthesis, pure (the build renders the game's sounds once, tools/sfx.zig): a
// sound is a run of segments, each one voice (pulse, triangle or noise) sliding from one
// pitch and volume to another, with optional vibrato, duty sweep, a detuned second voice
// and a soft low pass. 16 bit samples (the user found 8 bit flat), smooth envelopes with a
// short attack against clicks.
const std = @import("std");

// the snes rate (22050 before 2026-11-30)
pub const rate = 32000;
// `soft` values were tuned at this rate; render keeps their cutoff
const soft_rate = 22050;
// samples the last segment fades out over, so a sound that ends loud ends at 0
const release_n = 0.003 * rate;

pub const Wave = enum { pulse, triangle, noise };

// one sine period in 256 steps at full 16 bit scale, for the live integer generators
pub const sine = blk: {
    var t: [256]i16 = undefined;
    for (&t, 0..) |*s, i| {
        const turn = @as(f32, @floatFromInt(i)) / 256.0;
        s.* = @intFromFloat(@round(@sin(std.math.tau * turn) * 32767));
    }
    break :blk t;
};

pub const Segment = struct {
    wave: Wave,
    // seconds
    dur: f32,
    // hz at the start and end (noise: how often the noise register steps)
    freq: f32,
    freq_end: ?f32 = null,
    // 0..1 at the start and end
    vol: f32,
    vol_end: f32 = 0,
    // pulse only: share of the period the wave is high (0.125, 0.25, 0.5), sweeping to
    // `duty_end`
    duty: f32 = 0.5,
    duty_end: ?f32 = null,
    // pitch wobble: rate in hz, depth as a share of the pitch
    vibrato_hz: f32 = 0,
    vibrato: f32 = 0,
    // a second voice this many cents off, at half volume: a fuller tone
    detune: f32 = 0,
    // one pole low pass as at `soft_rate`, 1 = open, smaller = softer (turns noise into
    // wind or water)
    soft: f32 = 1,
    // seconds to glide in from the level the sound is at (0 at its start), against clicks
    attack: f32 = 0.003,
};

pub fn samples_of(segments: []const Segment) usize {
    var n: usize = 0;
    for (segments) |s| n += @intFromFloat(@round(s.dur * rate));
    return n;
}

// 15 bit noise register, as on the nes: feedback from bits 0 and 1. a mixed seed: from 1 the
// first 14 steps all read the same, a flat start then a lone flip
const noise_seed: u16 = 0b110_0101_1011_0001;

fn wave_at(w: Wave, phase: f32, duty: f32, noise: f32) f32 {
    return switch (w) {
        .pulse => if (phase < duty) 1.0 else -1.0,
        .triangle => 4.0 * @abs(phase - 0.5) - 1.0,
        .noise => noise,
    };
}

// the sound as signed 16 bit samples at `rate`, `out` holds samples_of(segments)
pub fn render(segments: []const Segment, out: []i16) void {
    std.debug.assert(out.len == samples_of(segments));
    var i: usize = 0;
    var phase: f32 = 0;
    var phase2: f32 = 0;
    var vib: f32 = 0;
    var lp: f32 = 0;
    var lfsr: u16 = noise_seed;
    var noise_clock: f32 = 0;
    var level: f32 = 0;
    for (segments, 0..) |s, si| {
        const n: usize = @intFromFloat(@round(s.dur * rate));
        const nf: f32 = @floatFromInt(n);
        const from = level;
        const last = si + 1 == segments.len;
        const attack_n = @max(s.attack * rate, 1);
        const cents = std.math.pow(f32, 2, s.detune / 1200);
        const soft = soft_at_rate(s.soft);
        for (0..n) |k| {
            const kf: f32 = @floatFromInt(k);
            const t = kf / nf;
            vib += s.vibrato_hz / rate;
            const wobble = 1 + @sin(vib * std.math.tau) * s.vibrato;
            const f = (s.freq + ((s.freq_end orelse s.freq) - s.freq) * t) * wobble;
            const duty = s.duty + ((s.duty_end orelse s.duty) - s.duty) * t;
            const target = std.math.clamp(s.vol + (s.vol_end - s.vol) * t, 0, 1);
            level = from + (target - from) * @min(kf / attack_n, 1);
            const fade = if (last) @min((nf - 1 - kf) / release_n, 1) else 1;
            phase = @mod(phase + f / rate, 1.0);
            phase2 = @mod(phase2 + f * cents / rate, 1.0);
            if (s.wave == .noise) {
                noise_clock += f / rate;
                while (noise_clock >= 1) : (noise_clock -= 1) {
                    const bit = (lfsr ^ (lfsr >> 1)) & 1;
                    lfsr = (lfsr >> 1) | (bit << 14);
                }
            }
            const noise: f32 = if (lfsr & 1 == 0) 1.0 else -1.0;
            var v = wave_at(s.wave, phase, duty, noise);
            if (s.detune != 0) v = (v + 0.5 * wave_at(s.wave, phase2, duty, noise)) / 1.5;
            lp += soft * (v - lp);
            out[i] = sixteen_bit(lp * level * fade);
            i += 1;
        }
    }
}

// the one pole coefficient with the same cutoff at `rate` as `a` at `soft_rate`
fn soft_at_rate(a: f32) f32 {
    return 1 - std.math.pow(f32, 1 - a, @as(f32, soft_rate) / rate);
}

fn sixteen_bit(v: f32) i16 {
    return @intFromFloat(@round(std.math.clamp(v, -1, 1) * 32767));
}

test "attack: no click, the first sample is silent" {
    const s = sound(&.{.{ .wave = .pulse, .dur = 0.01, .freq = 440, .vol = 1 }});
    try std.testing.expectEqual(@as(i16, 0), s[0]);
}

test "render: length, silence at volume 0, a pulse alternates" {
    const t = std.testing;
    const quiet = sound(&.{.{ .wave = .pulse, .dur = 0.01, .freq = 440, .vol = 0 }});
    try t.expectEqual(@as(usize, rate / 100), quiet.len);
    for (quiet) |s| try t.expectEqual(@as(i16, 0), s);
    const tone: Segment = .{ .wave = .pulse, .dur = 0.02, .freq = 441, .vol = 1, .vol_end = 1 };
    const beep = sound(&.{tone});
    var highs: usize = 0;
    for (beep) |s| highs += @intFromBool(s > 0);
    try t.expect(highs > beep.len / 3 and highs < beep.len * 2 / 3);
}

test "soft: open stays open, the cutoff holds across rates" {
    const t = std.testing;
    try t.expectEqual(@as(f32, 1), soft_at_rate(1));
    // a one pole a at rate r: cutoff = -ln(1 - a) * r / tau
    const a = 0.25;
    const want = -@log(1 - a) * soft_rate;
    try t.expectApproxEqRel(want, -@log(1 - soft_at_rate(a)) * rate, 1e-4);
}

test "render: deterministic noise, envelope fades to the end" {
    const t = std.testing;
    const hiss = [_]Segment{.{ .wave = .noise, .dur = 0.05, .freq = 4000, .vol = 1 }};
    const a = sound(&hiss);
    const b = sound(&hiss);
    try t.expectEqualSlices(i16, &a, &b);
    // loud in the first tenth (after the attack), quiet in the last
    const tenth = a.len / 10;
    var first: u32 = 0;
    var last: u32 = 0;
    for (a[0..tenth]) |v| first = @max(first, @abs(@as(i32, v)));
    for (a[a.len - tenth ..]) |v| last = @max(last, @abs(@as(i32, v)));
    try t.expect(first > 2 * last);
}

test "a segment ending loud carries into the next, the last one fades to 0" {
    const t = std.testing;
    const tri: Wave = .triangle;
    const s = sound(&.{
        .{ .wave = tri, .dur = 0.08, .freq = 400, .freq_end = 700, .vol = 0.3, .vol_end = 0.3 },
        .{ .wave = tri, .dur = 0.1, .freq = 700, .freq_end = 300, .vol = 0.3, .vol_end = 0.2 },
    });
    var jump: u32 = 0;
    for (s[1..], s[0 .. s.len - 1]) |b, a| jump = @max(jump, @abs(@as(i32, b) - a));
    // the steepest slope: 4 * 700 / rate of the period at 0.3
    try t.expect(jump < 1000);
    try t.expectEqual(@as(i16, 0), s[s.len - 1]);
}

test "noise flips from its first steps" {
    const s = sound(&.{.{ .wave = .noise, .dur = 0.01, .freq = rate / 4, .vol = 1 }});
    var flips: u32 = 0;
    for (s[2..64], s[1..63]) |b, a| flips += @intFromBool((b > 0) != (a > 0));
    try std.testing.expect(flips >= 4);
}

fn sound(comptime segments: []const Segment) [samples_of(segments)]i16 {
    var out: [samples_of(segments)]i16 = undefined;
    render(segments, &out);
    return out;
}
