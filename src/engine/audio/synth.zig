// chip sound synthesis, pure and comptime friendly: a sound is a run of segments, each one
// voice (pulse, triangle or noise) sliding from one pitch and volume to another. volume
// moves in 16 steps and samples are 8 bit deep, like the old consoles.
const std = @import("std");

pub const rate = 22050;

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
    // pulse only: share of the period the wave is high (0.125, 0.25, 0.5)
    duty: f32 = 0.5,
};

pub fn samples_of(comptime segments: []const Segment) usize {
    var n: usize = 0;
    for (segments) |s| n += @intFromFloat(@round(s.dur * rate));
    return n;
}

// the sound as signed 16 bit samples at `rate`
pub fn render(comptime segments: []const Segment) [samples_of(segments)]i16 {
    @setEvalBranchQuota(10_000_000);
    var out: [samples_of(segments)]i16 = undefined;
    var i: usize = 0;
    var phase: f32 = 0;
    // 15 bit noise register, as on the nes: feedback from bits 0 and 1
    var lfsr: u16 = 1;
    var noise_clock: f32 = 0;
    for (segments) |s| {
        const n: usize = @intFromFloat(@round(s.dur * rate));
        for (0..n) |k| {
            const t = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(@max(n, 1)));
            const f = s.freq + ((s.freq_end orelse s.freq) - s.freq) * t;
            const vol = stepped(s.vol + (s.vol_end - s.vol) * t);
            phase = @mod(phase + f / rate, 1.0);
            const v: f32 = switch (s.wave) {
                .pulse => if (phase < s.duty) 1.0 else -1.0,
                .triangle => 4.0 * @abs(phase - 0.5) - 1.0,
                .noise => blk: {
                    noise_clock += f / rate;
                    while (noise_clock >= 1) : (noise_clock -= 1) {
                        const bit = (lfsr ^ (lfsr >> 1)) & 1;
                        lfsr = (lfsr >> 1) | (bit << 14);
                    }
                    break :blk if (lfsr & 1 == 0) 1.0 else -1.0;
                },
            };
            out[i] = eight_bit(v * vol);
            i += 1;
        }
    }
    return out;
}

// volume in 16 steps
fn stepped(v: f32) f32 {
    return @round(std.math.clamp(v, 0, 1) * 15) / 15;
}

// -1..1 to an 8 bit deep sample, stored as 16 bit
fn eight_bit(v: f32) i16 {
    const q: i32 = @intFromFloat(@round(std.math.clamp(v, -1, 1) * 127));
    return @intCast(q * 256);
}

test "render: length, silence at volume 0, a pulse alternates" {
    const t = std.testing;
    const quiet = comptime render(&.{.{ .wave = .pulse, .dur = 0.01, .freq = 440, .vol = 0 }});
    // 0.01 s at 22050 hz: 220.5 samples, rounded
    try t.expectEqual(@as(usize, 221), quiet.len);
    for (quiet) |s| try t.expectEqual(@as(i16, 0), s);
    const tone: Segment = .{ .wave = .pulse, .dur = 0.02, .freq = 441, .vol = 1, .vol_end = 1 };
    const beep = comptime render(&.{tone});
    var highs: usize = 0;
    for (beep) |s| highs += @intFromBool(s > 0);
    try t.expect(highs > beep.len / 3 and highs < beep.len * 2 / 3);
}

test "render: deterministic noise, envelope fades to the end" {
    const t = std.testing;
    const hiss = [_]Segment{.{ .wave = .noise, .dur = 0.05, .freq = 4000, .vol = 1 }};
    const a = comptime render(&hiss);
    const b = comptime render(&hiss);
    try t.expectEqualSlices(i16, &a, &b);
    try t.expect(@abs(@as(i32, a[0])) > @abs(@as(i32, a[a.len - 1])));
}
