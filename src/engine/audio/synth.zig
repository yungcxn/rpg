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

const full_scale = 32767;
const sine_steps = 256;

// one sine period in `sine_steps` steps at full 16 bit scale, for the live integer generators
pub const sine = blk: {
    var table: [sine_steps]i16 = undefined;
    for (&table, 0..) |*entry, step| {
        const turn = @as(f32, @floatFromInt(step)) / sine_steps;
        entry.* = @intFromFloat(@round(@sin(std.math.tau * turn) * full_scale));
    }
    break :blk table;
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
    // a voice's throat: the wave goes through two band pass resonances at these hz (0: off),
    // `formant_q` sharp, as a mouth shapes a vowel; `breath` is the share of noise in the
    // wave before them (a rough, airy voice: a roar, a growl); `chest` keeps that share of
    // the unshaped wave beside the mouth (the depth the band passes take away)
    formants: [2]f32 = .{ 0, 0 },
    formant_q: f32 = 5,
    breath: f32 = 0,
    chest: f32 = 0,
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
    var sample_at: usize = 0;
    var phase: f32 = 0;
    var detuned_phase: f32 = 0;
    var vibrato_phase: f32 = 0;
    var lowpass: f32 = 0;
    var lfsr: u16 = noise_seed;
    var noise_clock: f32 = 0;
    var level: f32 = 0;
    // the throat's resonators (state variable filters): low and band per formant
    var throat_low: [2]f32 = .{ 0, 0 };
    var throat_band: [2]f32 = .{ 0, 0 };
    for (segments, 0..) |segment, segment_index| {
        const length: usize = @intFromFloat(@round(segment.dur * rate));
        const length_f: f32 = @floatFromInt(length);
        const from = level;
        const last = segment_index + 1 == segments.len;
        const attack_samples = @max(segment.attack * rate, 1);
        const cents = std.math.pow(f32, 2, segment.detune / 1200);
        const soft = soft_at_rate(segment.soft);
        var tuning: [2]f32 = undefined;
        for (&tuning, segment.formants) |*tune, hz| tune.* = 2 * @sin(std.math.pi * hz / rate);
        const damping = 1 / segment.formant_q;
        for (0..length) |step| {
            const step_f: f32 = @floatFromInt(step);
            const progress = step_f / length_f;
            vibrato_phase += segment.vibrato_hz / rate;
            const wobble = 1 + @sin(vibrato_phase * std.math.tau) * segment.vibrato;
            const frequency = (segment.freq +
                ((segment.freq_end orelse segment.freq) - segment.freq) * progress) * wobble;
            const duty = segment.duty +
                ((segment.duty_end orelse segment.duty) - segment.duty) * progress;
            const target = std.math.clamp(
                segment.vol + (segment.vol_end - segment.vol) * progress,
                0,
                1,
            );
            level = from + (target - from) * @min(step_f / attack_samples, 1);
            const fade = if (last) @min((length_f - 1 - step_f) / release_n, 1) else 1;

            phase = @mod(phase + frequency / rate, 1.0);
            detuned_phase = @mod(detuned_phase + frequency * cents / rate, 1.0);

            if (segment.breath > 0 and segment.wave != .noise) {
                const bit = (lfsr ^ (lfsr >> 1)) & 1;
                lfsr = (lfsr >> 1) | (bit << 14);
            }
            if (segment.wave == .noise) {
                noise_clock += frequency / rate;
                while (noise_clock >= 1) : (noise_clock -= 1) {
                    const bit = (lfsr ^ (lfsr >> 1)) & 1;
                    lfsr = (lfsr >> 1) | (bit << 14);
                }
            }
            const noise: f32 = if (lfsr & 1 == 0) 1.0 else -1.0;

            var voice = wave_at(segment.wave, phase, duty, noise);
            if (segment.detune != 0) {
                voice = (voice + 0.5 * wave_at(segment.wave, detuned_phase, duty, noise)) / 1.5;
            }
            const throat = voice;
            voice = voice * (1 - segment.breath) + noise * segment.breath;

            if (segment.formants[0] > 0) {
                var voiced: f32 = 0;
                for (segment.formants, tuning, &throat_low, &throat_band) |hz, tune, *low, *band| {
                    if (hz == 0) continue;
                    low.* += tune * band.*;
                    const high = voice - low.* - damping * band.*;
                    band.* += tune * high;
                    voiced += band.* * damping;
                }
                voice = voiced + throat * segment.chest;
            }
            lowpass += soft * (voice - lowpass);
            out[sample_at] = sixteen_bit(lowpass * level * fade);
            sample_at += 1;
        }
    }
}

// the one pole coefficient with the same cutoff at `rate` as `a` at `soft_rate`
fn soft_at_rate(a: f32) f32 {
    return 1 - std.math.pow(f32, 1 - a, @as(f32, soft_rate) / rate);
}

fn sixteen_bit(v: f32) i16 {
    return @intFromFloat(@round(std.math.clamp(v, -1, 1) * full_scale));
}

// goertzel: the power of `hz` in `x` (the meter has one, but the synth is its own module)
fn power_at(x: []const i16, hz: f32) f32 {
    const w = std.math.tau * hz / rate;
    const k = 2 * @cos(w);
    var s1: f32 = 0;
    var s2: f32 = 0;
    for (x) |v| {
        const s0 = @as(f32, @floatFromInt(v)) + k * s1 - s2;
        s2 = s1;
        s1 = s0;
    }
    return s1 * s1 + s2 * s2 - k * s1 * s2;
}

test "formants: a buzz through a throat peaks at its resonances" {
    const buzz: Segment = .{ .wave = .pulse, .duty = 0.2, .dur = 0.3, .freq = 110, .vol = 0.5 };
    const open = sound(&.{buzz});
    const shaped = sound(&.{comptime blk: {
        var throat = buzz;
        throat.formants = .{ 660, 1100 };
        break :blk throat;
    }});
    // the 6th harmonic (660 hz) gains on the 20th (2200 hz) through the throat
    const ratio_open = power_at(&open, 660) / power_at(&open, 2200);
    const ratio_shaped = power_at(&shaped, 660) / power_at(&shaped, 2200);
    try std.testing.expect(ratio_shaped > 4 * ratio_open);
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
