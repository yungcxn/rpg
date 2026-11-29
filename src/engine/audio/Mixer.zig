// sums up to `voices` sounds into one interleaved stereo stream (left, right), pure and
// allocation free. each voice has a gain and a pan (balance: the middle plays at full on
// both sides, a hard side silences the other). a new sound takes a free voice or the one
// closest to its end. each side goes through a one pole low pass, then a short feedback
// echo of the middle (low passed in its loop) comes back on both: the cheap 16 bit console
// room (snes echo numbers, kb/sfx-design.md).
const std = @import("std");
const synth = @import("synth.zig");

const Mixer = @This();

pub const voices = 8;
pub const channels = 2;
// low pass coefficient: about 7 khz at 22050 hz
const lowpass = 0.86;
const echo_len = synth.rate * 80 / 1000;
const echo_feedback = 0.35;
const echo_wet = 0.3;
const echo_damp = 0.5;

pub const full = 255;
// pan range: -`side` hard left, 0 middle, `side` hard right
pub const side = 127;

sound: [voices][]const i16 = @splat(&.{}),
pos: [voices]u32 = @splat(0),
// per voice and side volume, `full` = as rendered
gain: [voices][channels]i32 = @splat(.{ full, full }),
lp: [channels]f32 = @splat(0),
echo: [echo_len]f32 = @splat(0),
echo_at: u32 = 0,
echo_lp: f32 = 0,

pub fn play(self: *Mixer, samples: []const i16, gain: u8, pan: i8) void {
    var pick: usize = 0;
    var least: usize = std.math.maxInt(usize);
    for (self.sound, self.pos, 0..) |s, p, i| {
        const left = s.len - p;
        if (left < least) {
            least = left;
            pick = i;
        }
    }
    const p: i32 = std.math.clamp(@as(i32, pan), -side, side);
    self.sound[pick] = samples;
    self.pos[pick] = 0;
    self.gain[pick] = .{
        @divTrunc(@as(i32, gain) * @min(side, side - p), side),
        @divTrunc(@as(i32, gain) * @min(side, side + p), side),
    };
}

// `out` holds left, right pairs
pub fn mix(self: *Mixer, out: []i16) void {
    const frames = out.len / channels;
    for (0..frames) |k| {
        var sum: [channels]i32 = .{ 0, 0 };
        for (self.sound, self.pos, self.gain) |s, p, g| {
            if (p + k >= s.len) continue;
            const v: i32 = s[p + k];
            for (&sum, g) |*c, gc| c.* += @divTrunc(v * gc, full);
        }
        for (&self.lp, sum) |*l, c| l.* += lowpass * (@as(f32, @floatFromInt(c)) - l.*);
        const delayed = self.echo[self.echo_at];
        self.echo_lp += echo_damp * (delayed - self.echo_lp);
        const mid = (self.lp[0] + self.lp[1]) / 2;
        self.echo[self.echo_at] = mid + echo_feedback * self.echo_lp;
        self.echo_at = (self.echo_at + 1) % echo_len;
        for (self.lp, 0..) |l, c| {
            const y = l + echo_wet * delayed;
            const clamped = std.math.clamp(@round(y), std.math.minInt(i16), std.math.maxInt(i16));
            out[k * channels + c] = @intFromFloat(clamped);
        }
    }
    for (&self.sound, &self.pos) |*s, *p| {
        p.* = @intCast(@min(s.len, p.* + frames));
    }
}

test "mix sums voices on both sides, clamps, and voices end" {
    const t = std.testing;
    var m: Mixer = .{};
    const steady: [400]i16 = @splat(1000);
    const loud: [400]i16 = @splat(30000);
    m.play(&steady, full, 0);
    m.play(&loud, full, 0);
    var out: [800 * channels]i16 = undefined;
    m.mix(&out);
    // the low pass settles on the sum within a few samples
    try t.expectEqual(@as(i16, 31000), out[300 * channels]);
    try t.expectEqual(@as(i16, 31000), out[300 * channels + 1]);
    // both voices ended (the echo is still quiet this early)
    try t.expect(@abs(out[600 * channels]) < 100);
    m.play(&loud, full, 0);
    m.play(&loud, full, 0);
    m.mix(out[0 .. 400 * channels]);
    try t.expectEqual(@as(i16, std.math.maxInt(i16)), out[300 * channels]);
}

test "the echo comes back late and softer" {
    const t = std.testing;
    var m: Mixer = .{};
    const click: [64]i16 = @splat(20000);
    m.play(&click, full, 0);
    var out: [(echo_len + 400) * channels]i16 = undefined;
    m.mix(&out);
    var early: u32 = 0;
    for (out[200 * channels .. echo_len * channels]) |s| early = @max(early, @abs(@as(i32, s)));
    var late: u32 = 0;
    for (out[echo_len * channels .. (echo_len + 200) * channels]) |s|
        late = @max(late, @abs(@as(i32, s)));
    try t.expect(early < 50);
    try t.expect(late > 1000 and late < 20000);
}

test "a new sound takes the voice closest to its end when all are busy" {
    var m: Mixer = .{};
    const long: [10]i16 = @splat(1);
    const short: [3]i16 = @splat(2);
    for (0..voices - 1) |_| m.play(&long, full, 0);
    m.play(&short, full, 0);
    const fresh: [5]i16 = @splat(7);
    m.play(&fresh, full, 0);
    try std.testing.expectEqual(@as(usize, 5), m.sound[voices - 1].len);
}

test "a quieter voice plays at its gain" {
    var m: Mixer = .{};
    const steady: [400]i16 = @splat(10000);
    m.play(&steady, full / 5, 0);
    var out: [300 * channels]i16 = undefined;
    m.mix(&out);
    try std.testing.expect(@abs(out[200 * channels] - 2000) <= 2);
}

test "pan: a hard side silences the other, halfway keeps the near side full" {
    const t = std.testing;
    const steady: [400]i16 = @splat(10000);
    var out: [300 * channels]i16 = undefined;
    var left: Mixer = .{};
    left.play(&steady, full, -side);
    left.mix(&out);
    try t.expect(@abs(out[200 * channels] - 10000) <= 2);
    try t.expect(@abs(out[200 * channels + 1]) <= 2);
    var half: Mixer = .{};
    half.play(&steady, full, side / 2 + 1);
    half.mix(&out);
    try t.expect(@abs(out[200 * channels] - 5000) <= 100);
    try t.expect(@abs(out[200 * channels + 1] - 10000) <= 2);
}
