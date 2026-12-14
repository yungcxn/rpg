//! building blocks of chip sound recipes: tremolo, relay, gust, rest and more

const std = @import("std");
const synth = @import("synth");

pub const a5 = 880.0;
pub const c6 = 1046.5;
pub const a6 = 1760.0;
pub const e6 = 1318.5;

pub fn tremolo(
    comptime s: synth.Segment,
    comptime hz: f32,
    comptime depth: f32,
) [pieces_of(s, hz)]synth.Segment {
    const n = pieces_of(s, hz);
    var out: [n]synth.Segment = undefined;
    const freq_last = s.freq_end orelse s.freq;
    const d1 = s.duty_end orelse s.duty;
    for (&out, 0..) |*p, i| {
        const start_share = @as(f32, @floatFromInt(i)) / n;
        const end_share = @as(f32, @floatFromInt(i + 1)) / n;
        const low = 1 - depth;
        const volume_scale_start: f32 = if (i % 2 == 0) 1 else low;
        const volume_scale_end: f32 = if (i % 2 == 0) low else 1;
        p.* = s;
        p.dur = s.dur / n;
        p.freq = s.freq + (freq_last - s.freq) * start_share;
        p.freq_end = s.freq + (freq_last - s.freq) * end_share;
        p.duty = s.duty + (d1 - s.duty) * start_share;
        p.duty_end = s.duty + (d1 - s.duty) * end_share;
        p.vol = (s.vol + (s.vol_end - s.vol) * start_share) * volume_scale_start;
        p.vol_end = (s.vol + (s.vol_end - s.vol) * end_share) * volume_scale_end;
        p.attack = if (i == 0) s.attack else 0;
    }
    return out;
}

pub fn pieces_of(comptime s: synth.Segment, comptime hz: f32) usize {
    return pieces_in(s.dur, hz);
}

pub fn pieces_in(comptime dur: f32, comptime hz: f32) usize {
    return @max(1, @as(usize, @intFromFloat(@round(dur * hz * 2))));
}

pub fn with(comptime s: synth.Segment, comptime changes: anytype) synth.Segment {
    var out = s;
    for (std.meta.fieldNames(@TypeOf(changes))) |name| @field(out, name) = @field(changes, name);
    return out;
}

// every segment's loudness times `g`
pub fn at_gain(comptime s: anytype, comptime g: f32) [s.len]synth.Segment {
    var out = s;
    for (&out) |*o| {
        o.vol *= g;
        o.vol_end *= g;
    }
    return out;
}

pub fn relay(comptime hz: f32, comptime vol: f32) [2]synth.Segment {
    return .{
        .{
            .wave = .noise,
            .dur = 0.004,
            .freq = 5000,
            .vol = vol,
            .vol_end = vol * 0.5,
            .soft = 0.6,
            .attack = 0.001,
        },
        .{
            .wave = .triangle,
            .dur = 0.012,
            .freq = hz,
            .vol = vol * 0.7,
            .detune = 1758,
            .attack = 0.001,
        },
    };
}
pub fn rest(comptime dur: f32) synth.Segment {
    return .{ .wave = .noise, .dur = dur, .freq = 3000, .vol = 0 };
}
pub fn ting(comptime hz: f32, comptime vol: f32) synth.Segment {
    return .{
        .wave = .triangle,
        .dur = 0.04,
        .freq = hz,
        .freq_end = hz * 0.99,
        .vol = vol,
        .detune = 1758,
        .attack = 0.001,
    };
}
pub fn spool(
    comptime n: usize,
    comptime gaps: f32,
    comptime r: f32,
    comptime hum: [2]f32,
    comptime vol: [2]f32,
    comptime tap_hz: f32,
    comptime tap_vol: f32,
) [3 * n]synth.Segment {
    @setEvalBranchQuota(100_000);
    var out: [3 * n]synth.Segment = undefined;
    var sum: f32 = 0;
    var rk: f32 = 1;
    for (0..n) |_| {
        sum += rk;
        rk *= r;
    }
    var g = gaps / sum;
    for (0..n) |k| {
        const a = @as(f32, @floatFromInt(k)) / n;
        const b = @as(f32, @floatFromInt(k + 1)) / n;
        const t = relay(tap_hz * std.math.pow(f32, 2, a * 0.25), tap_vol);
        out[3 * k] = t[0];
        out[3 * k + 1] = t[1];
        out[3 * k + 2] = .{
            .wave = .triangle,
            .dur = g,
            .freq = hum[0] * std.math.pow(f32, hum[1] / hum[0], a),
            .freq_end = hum[0] * std.math.pow(f32, hum[1] / hum[0], b),
            .vol = vol[0] + (vol[1] - vol[0]) * a,
            .vol_end = vol[0] + (vol[1] - vol[0]) * b,
            .detune = 1758,
            .soft = 0.5,
            .attack = 0.004,
        };
        g *= r;
    }
    return out;
}

pub fn gust(
    comptime hz: f32,
    comptime dur: f32,
    comptime vol: f32,
    comptime vol_end: f32,
) synth.Segment {
    return .{
        .wave = .pulse,
        .dur = dur,
        .freq = 100,
        .vol = vol,
        .vol_end = vol_end,
        .breath = 1,
        .formants = .{ hz, hz * 1.6 },
        .formant_q = 2.5,
        .attack = 0.004,
    };
}
