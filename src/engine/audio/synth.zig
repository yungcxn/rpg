// chip sound synthesis, pure and comptime friendly: a sound is a run of segments, each one
// voice (pulse, triangle or noise) sliding from one pitch and volume to another, with
// optional vibrato, duty sweep, a detuned second voice and a soft low pass. 16 bit samples
// (the user found 8 bit flat), smooth envelopes with a short attack against clicks.
const std = @import("std");

// the snes rate (22050 before 2026-11-30)
pub const rate = 32000;
// `soft` values were tuned at this rate; render keeps their cutoff
const soft_rate = 22050;

pub const Wave = enum { pulse, triangle, noise };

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
    // seconds to fade in, against clicks
    attack: f32 = 0.003,
};

pub fn samples_of(comptime segments: []const Segment) usize {
    var n: usize = 0;
    for (segments) |s| n += @intFromFloat(@round(s.dur * rate));
    return n;
}

fn wave_at(w: Wave, phase: f32, duty: f32, noise: f32) f32 {
    return switch (w) {
        .pulse => if (phase < duty) 1.0 else -1.0,
        .triangle => 4.0 * @abs(phase - 0.5) - 1.0,
        .noise => noise,
    };
}

// the sound as signed 16 bit samples at `rate`
pub fn render(comptime segments: []const Segment) [samples_of(segments)]i16 {
    @setEvalBranchQuota(20_000_000);
    var out: [samples_of(segments)]i16 = undefined;
    var i: usize = 0;
    var phase: f32 = 0;
    var phase2: f32 = 0;
    var vib: f32 = 0;
    var lp: f32 = 0;
    // 15 bit noise register, as on the nes: feedback from bits 0 and 1
    var lfsr: u16 = 1;
    var noise_clock: f32 = 0;
    for (segments) |s| {
        const n: usize = @intFromFloat(@round(s.dur * rate));
        const attack_n = @max(s.attack * rate, 1);
        const cents = std.math.pow(f32, 2, s.detune / 1200);
        const soft = soft_at_rate(s.soft);
        for (0..n) |k| {
            const kf: f32 = @floatFromInt(k);
            const t = kf / @as(f32, @floatFromInt(@max(n, 1)));
            vib += s.vibrato_hz / rate;
            const wobble = 1 + @sin(vib * std.math.tau) * s.vibrato;
            const f = (s.freq + ((s.freq_end orelse s.freq) - s.freq) * t) * wobble;
            const duty = s.duty + ((s.duty_end orelse s.duty) - s.duty) * t;
            const env = std.math.clamp(s.vol + (s.vol_end - s.vol) * t, 0, 1) *
                @min(kf / attack_n, 1);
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
            out[i] = sixteen_bit(lp * env);
            i += 1;
        }
    }
    return out;
}

// the one pole coefficient with the same cutoff at `rate` as `a` at `soft_rate`
fn soft_at_rate(a: f32) f32 {
    return 1 - std.math.pow(f32, 1 - a, @as(f32, soft_rate) / rate);
}

fn sixteen_bit(v: f32) i16 {
    return @intFromFloat(@round(std.math.clamp(v, -1, 1) * 32767));
}

test "attack: no click, the first sample is silent" {
    const s = comptime render(&.{.{ .wave = .pulse, .dur = 0.01, .freq = 440, .vol = 1 }});
    try std.testing.expectEqual(@as(i16, 0), s[0]);
}

test "render: length, silence at volume 0, a pulse alternates" {
    const t = std.testing;
    const quiet = comptime render(&.{.{ .wave = .pulse, .dur = 0.01, .freq = 440, .vol = 0 }});
    try t.expectEqual(@as(usize, rate / 100), quiet.len);
    for (quiet) |s| try t.expectEqual(@as(i16, 0), s);
    const tone: Segment = .{ .wave = .pulse, .dur = 0.02, .freq = 441, .vol = 1, .vol_end = 1 };
    const beep = comptime render(&.{tone});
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
    const a = comptime render(&hiss);
    const b = comptime render(&hiss);
    try t.expectEqualSlices(i16, &a, &b);
    // loud in the first tenth (after the attack), quiet in the last
    const tenth = a.len / 10;
    var first: u32 = 0;
    var last: u32 = 0;
    for (a[0..tenth]) |v| first = @max(first, @abs(@as(i32, v)));
    for (a[a.len - tenth ..]) |v| last = @max(last, @abs(@as(i32, v)));
    try t.expect(first > 2 * last);
}
