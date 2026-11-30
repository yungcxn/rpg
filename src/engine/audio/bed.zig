// a bed: a steady sound made live from noise, so it never loops (wind, leaves, water, rain,
// an insect chorus). each side gets its own noise for width, a state variable filter
// shapes it (band or low pass), the level wanders in slow random swells and can flutter;
// the filter can follow the swell (a moaning wind). gain and pan glide to their targets.
const std = @import("std");
const synth = @import("synth.zig");

pub const max = 8;
const channels = 2;
// seconds a gain change takes to settle most of the way
const glide_s = 0.5;
const top_hz = 0.45 * synth.rate;

pub const Spec = struct {
    // band center (or low pass corner) in hz and resonance
    freq: f32,
    q: f32 = 0.7,
    low: bool = false,
    // the level wanders to a new random point about this often (hz), this deep (0..1)
    swell_hz: f32 = 0.2,
    swell: f32 = 0.5,
    // the filter follows the swell by up to this share of `freq`
    sweep: f32 = 0,
    // fast tremolo in hz and depth (0..1); the sides flutter out of step
    flutter_hz: f32 = 0,
    flutter: f32 = 0,
    // 0 the same noise on both sides (narrow), 1 its own noise each side (wide)
    width: f32 = 1,
    // loudness at full gain, 0..1 of full scale
    level: f32,
};

pub const State = struct {
    rng: u32,
    // filter memory per side
    ic1: [channels]f32 = @splat(0),
    ic2: [channels]f32 = @splat(0),
    swell_at: f32 = 0.5,
    swell_to: f32 = 0.5,
    swell_left: u32 = 0,
    phase: f32 = 0,
    gain: f32 = 0,
    pan: f32 = 0,

    pub fn init(seed: u32) State {
        return .{ .rng = seed *% 0x9E3779B1 | 1 };
    }

    fn noise(st: *State) f32 {
        st.rng ^= st.rng << 13;
        st.rng ^= st.rng >> 17;
        st.rng ^= st.rng << 5;
        const v: i32 = @bitCast(st.rng);
        return @as(f32, @floatFromInt(v)) / 2147483648.0;
    }

    fn unit(st: *State) f32 {
        return st.noise() * 0.5 + 0.5;
    }

    // adds this bed to `out` (left, right pairs), heading for `gain` (0..1) and `pan`
    // (-1 left, 1 right)
    pub fn add(st: *State, spec: Spec, out: []f32, gain: f32, pan: f32) void {
        const n = out.len / channels;
        const nf: f32 = @floatFromInt(n);
        const k = 1 - @exp(-nf / (glide_s * synth.rate));
        const g0 = st.gain;
        st.gain += (gain - g0) * k;
        st.pan += (pan - st.pan) * k;
        if (g0 < 1e-4 and st.gain < 1e-4) return;
        if (st.swell_left == 0) {
            st.swell_to = st.unit();
            const hold = (0.5 + st.unit()) * synth.rate / @max(spec.swell_hz, 0.01);
            st.swell_left = @intFromFloat(hold);
        }
        const s0 = st.swell_at;
        const step = @min(n, st.swell_left);
        st.swell_at += (st.swell_to - s0) * @as(f32, @floatFromInt(step)) /
            @as(f32, @floatFromInt(st.swell_left));
        st.swell_left -= step;
        const bend = 1 + spec.sweep * (st.swell_at - 0.5) * 2;
        const fc = std.math.clamp(spec.freq * bend, 10, top_hz);
        const g = @tan(std.math.pi * fc / synth.rate);
        const damp = 1 / spec.q;
        const a1 = 1 / (1 + g * (g + damp));
        const a2 = g * a1;
        const a3 = g * a2;
        const sides: [channels]f32 = .{ @min(1, 1 - st.pan), @min(1, 1 + st.pan) };
        const own = spec.width;
        const shared = 1 - own;
        const norm = 1 / @sqrt(own * own + shared * shared);
        const flutter_step = spec.flutter_hz / synth.rate;
        for (0..n) |i| {
            const t = @as(f32, @floatFromInt(i)) / nf;
            const swell = s0 + (st.swell_at - s0) * t;
            const amp = (g0 + (st.gain - g0) * t) * spec.level * (1 - spec.swell * (1 - swell));
            st.phase = @mod(st.phase + flutter_step, 1);
            const common = st.noise();
            for (0..channels) |c| {
                const v0 = (common * shared + st.noise() * own) * norm;
                const v3 = v0 - st.ic2[c];
                const v1 = a1 * st.ic1[c] + a2 * v3;
                const v2 = st.ic2[c] + a2 * st.ic1[c] + a3 * v3;
                st.ic1[c] = 2 * v1 - st.ic1[c];
                st.ic2[c] = 2 * v2 - st.ic2[c];
                const shaped = if (spec.low) v2 else v1 * damp;
                const off: f32 = @floatFromInt(c);
                const wave = @cos((st.phase + off * 0.37) * std.math.tau);
                const flutter = 1 - spec.flutter * (0.5 - 0.5 * wave);
                out[i * channels + c] += shaped * amp * flutter * sides[c] * 32767;
            }
        }
    }
};

fn peak(out: []const f32, c: usize) f32 {
    var p: f32 = 0;
    for (0..out.len / channels) |i| p = @max(p, @abs(out[i * channels + c]));
    return p;
}

test "silent at gain 0, sounds once the gain glides up, bounded" {
    const t = std.testing;
    var st: State = .init(1);
    const spec: Spec = .{ .freq = 1000, .level = 0.5 };
    var out: [256 * channels]f32 = @splat(0);
    st.add(spec, &out, 0, 0);
    try t.expectEqual(@as(f32, 0), peak(&out, 0));
    for (0..200) |_| {
        @memset(&out, 0);
        st.add(spec, &out, 1, 0);
    }
    try t.expect(peak(&out, 0) > 500);
    try t.expect(peak(&out, 0) < 32767);
}

test "width: narrow is the same on both sides, wide is not; a hard pan silences a side" {
    const t = std.testing;
    var out: [256 * channels]f32 = undefined;
    var narrow: State = .init(2);
    for (0..100) |_| {
        @memset(&out, 0);
        narrow.add(.{ .freq = 800, .level = 0.5, .width = 0 }, &out, 1, 0);
    }
    for (0..256) |i| try t.expectApproxEqAbs(out[2 * i], out[2 * i + 1], 1e-2);
    var wide: State = .init(3);
    for (0..1000) |_| {
        @memset(&out, 0);
        wide.add(.{ .freq = 800, .level = 0.5 }, &out, 1, -1);
    }
    try t.expect(peak(&out, 0) > 500);
    try t.expect(peak(&out, 1) < 1);
}

test "stable near the top of the band at high resonance" {
    var st: State = .init(4);
    var out: [256 * channels]f32 = undefined;
    for (0..400) |_| {
        @memset(&out, 0);
        st.add(.{ .freq = 15000, .q = 12, .sweep = 1, .swell_hz = 5, .level = 1 }, &out, 1, 0);
    }
    try std.testing.expect(std.math.isFinite(peak(&out, 0)) and peak(&out, 0) < 4 * 32767);
}
