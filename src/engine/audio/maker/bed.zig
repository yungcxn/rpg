//! a bed: a steady sound made live from shaped noise, so it never loops

const std = @import("std");
const synth = @import("engine:audio/synth.zig");
const Rng = @import("engine:Rng.zig");

// the game's bed count: Audio.start and set_levels take arrays of it, so a change fails the build
// where the game hands its beds over
pub const max = 13;
const channels = 2;
// seconds a gain change takes to settle most of the way, a driven swell
const glide_s = 0.5;
const drive_glide_s = 0.08;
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
    // the swell follows the drive byte (0..255) instead of wandering
    driven: bool = false,
    // fast tremolo in hz and depth (0..1); the sides flutter out of step
    flutter_hz: f32 = 0,
    flutter: f32 = 0,
    // 0 the same noise on both sides (narrow), 1 its own noise each side (wide)
    width: f32 = 1,
    // loudness at full gain, 0..1 of full scale
    level: f32,
};

pub const State = struct {
    rng: Rng,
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
        return .{ .rng = .init(seed) };
    }

    fn noise(st: *State) f32 {
        const v: i32 = @bitCast(st.rng.next());
        return @as(f32, @floatFromInt(v)) / 2147483648.0;
    }

    fn unit(st: *State) f32 {
        return st.noise() * 0.5 + 0.5;
    }

    // adds this bed to `out` (left, right pairs), heading for `gain` (0..1), `pan` (-1 left,
    // 1 right) and, driven, the swell `drive` (0..255)
    pub fn add(st: *State, spec: Spec, out: []f32, gain: f32, pan: f32, drive: u8) void {
        const frames = out.len / channels;
        const frames_float: f32 = @floatFromInt(frames);
        const glide = 1 - @exp(-frames_float / (glide_s * synth.rate));
        const gain_from = st.gain;
        st.gain += (gain - gain_from) * glide;
        st.pan += (pan - st.pan) * glide;
        if (gain_from < 1e-4 and st.gain < 1e-4) return;

        const swell_from = st.swell_at;
        if (spec.driven) {
            const to = @as(f32, @floatFromInt(drive)) / 255;
            const follow = 1 - @exp(-frames_float / (drive_glide_s * synth.rate));
            st.swell_at += (to - swell_from) * follow;
        } else {
            if (st.swell_left == 0) {
                st.swell_to = st.unit();
                const hold = (0.5 + st.unit()) * synth.rate / @max(spec.swell_hz, 0.01);
                st.swell_left = @intFromFloat(hold);
            }
            const step = @min(frames, st.swell_left);
            const step_float: f32 = @floatFromInt(step);
            const left_float: f32 = @floatFromInt(st.swell_left);
            st.swell_at += (st.swell_to - swell_from) * step_float / left_float;
            st.swell_left -= step;
        }

        // a driven bed at the bottom of a full swell (a whistle in still air) is silent
        const quiet = 1 - spec.swell * (1 - @max(swell_from, st.swell_at));
        if (spec.driven and quiet * @max(gain_from, st.gain) < 1e-4) return;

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

        for (0..frames) |i| {
            const t = @as(f32, @floatFromInt(i)) / frames_float;
            const swell = swell_from + (st.swell_at - swell_from) * t;
            const level = (gain_from + (st.gain - gain_from) * t) * spec.level;
            const amp = level * (1 - spec.swell * (1 - swell));
            st.phase = @mod(st.phase + flutter_step, 1);
            const common = st.noise();
            for (0..channels) |channel| {
                const v0 = (common * shared + st.noise() * own) * norm;
                const v3 = v0 - st.ic2[channel];
                // FIXME perf: the state variable filter's loop carried chain plus the ic1/ic2 spill
                //   bound each noise bed at ~21 cycles a frame; above, per spec constants are
                //   recomputed each block per bed (a tanf for a constant fc in the 4 beds with
                //   sweep 0, 1/q, 1/sqrt, ~8 divss), and the phase @mod runs every frame for the 5
                //   beds with flutter 0 that never read it
                //   fix: the state in locals updated as one fused @mulAdd step (fma: the x86_64_v3
                //   floor has it); the constants in State.init, g recomputed only when sweep != 0;
                //   the phase only when flutter != 0 as `phase += step; if (phase >= 1) phase -= 1`
                //   gain: non flutter beds 1.3 -> 0.9 us a block (busy scene 19.4 -> 17.75 us, -9
                //   %), up to 0.2 us for the constants, ~0.1 us a bed for the phase; the fma
                //   changes rounding: listen and bless the sound lines
                const v1 = a1 * st.ic1[channel] + a2 * v3;
                const v2 = st.ic2[channel] + a2 * st.ic1[channel] + a3 * v3;
                st.ic1[channel] = 2 * v1 - st.ic1[channel];
                st.ic2[channel] = 2 * v2 - st.ic2[channel];
                const shaped = if (spec.low) v2 else v1 * damp;
                const flutter = if (spec.flutter == 0) 1 else blk: {
                    const off: f32 = @floatFromInt(channel);
                    // FIXME perf: per sample @cos is a cosf call (twice a frame for the water and
                    //   insect beds); the `t = i / frames_float` divide and the exps fold in the
                    //   exe (frames is the constant 256), only tick sized callers pay them
                    //   fix: the flutter from synth.sine with a wrapping u32 phase like call.zig's
                    //   lfo; tiny output change, golden rms may move 0.0x db
                    //   gain: measured (probe/audio v5) flutter bed 1.9 -> 1.45 us a block, the
                    //   busy scene 20.0 -> 17.6 us
                    const wave = @cos((st.phase + off * 0.37) * std.math.tau);
                    break :blk 1 - spec.flutter * (0.5 - 0.5 * wave);
                };
                out[i * channels + channel] += shaped * amp * flutter * sides[channel] * 32767;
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
    st.add(spec, &out, 0, 0, 0);
    try t.expectEqual(@as(f32, 0), peak(&out, 0));
    for (0..200) |_| {
        @memset(&out, 0);
        st.add(spec, &out, 1, 0, 0);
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
        narrow.add(.{ .freq = 800, .level = 0.5, .width = 0 }, &out, 1, 0, 0);
    }
    for (0..256) |i| try t.expectApproxEqAbs(out[2 * i], out[2 * i + 1], 1e-2);
    var wide: State = .init(3);
    for (0..1000) |_| {
        @memset(&out, 0);
        wide.add(.{ .freq = 800, .level = 0.5 }, &out, 1, -1, 0);
    }
    try t.expect(peak(&out, 0) > 500);
    try t.expect(peak(&out, 1) < 1);
}

test "stable near the top of the band at high resonance" {
    var st: State = .init(4);
    var out: [256 * channels]f32 = undefined;
    for (0..400) |_| {
        @memset(&out, 0);
        const spec: Spec = .{ .freq = 15000, .q = 12, .sweep = 1, .swell_hz = 5, .level = 1 };
        st.add(spec, &out, 1, 0, 0);
    }
    try std.testing.expect(std.math.isFinite(peak(&out, 0)) and peak(&out, 0) < 4 * 32767);
}

fn rms(st: *State, spec: Spec, drive: u8, blocks: u32) f32 {
    var out: [256 * channels]f32 = undefined;
    var sum: f32 = 0;
    for (0..blocks) |_| {
        @memset(&out, 0);
        st.add(spec, &out, 1, 0, drive);
        for (out) |s| sum += s * s;
    }
    return @sqrt(sum / @as(f32, @floatFromInt(blocks * out.len)));
}

test "a driven bed follows its drive, not its own wander: quiet still air, loud gusts" {
    const spec: Spec = .{ .freq = 400, .low = true, .swell = 0.9, .driven = true, .level = 0.4 };
    var st: State = .init(5);
    _ = rms(&st, spec, 0, 250);
    const still = rms(&st, spec, 0, 250);
    _ = rms(&st, spec, 255, 50);
    const gust = rms(&st, spec, 255, 250);
    try std.testing.expect(gust > 6 * still and still > 0);
}
