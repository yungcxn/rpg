// sums up to `voices` sounds into one stream, pure and allocation free. a new sound takes a
// free voice or the one closest to its end. the sum goes through a one pole low pass and a
// short feedback echo (low passed in its loop): the cheap 16 bit console room (snes echo
// numbers, kb/sfx-design.md).
const std = @import("std");
const synth = @import("synth.zig");

const Mixer = @This();

pub const voices = 8;
// low pass coefficient: about 7 khz at 22050 hz
const lowpass = 0.86;
const echo_len = synth.rate * 80 / 1000;
const echo_feedback = 0.35;
const echo_wet = 0.3;
const echo_damp = 0.5;

sound: [voices][]const i16 = @splat(&.{}),
pos: [voices]u32 = @splat(0),
// per voice volume, `full` = as rendered (far sources play quieter)
gain: [voices]i32 = @splat(full),
lp: f32 = 0,
echo: [echo_len]f32 = @splat(0),
echo_at: u32 = 0,
echo_lp: f32 = 0,

pub const full = 255;

pub fn play(self: *Mixer, samples: []const i16, gain: u8) void {
    var pick: usize = 0;
    var least: usize = std.math.maxInt(usize);
    for (self.sound, self.pos, 0..) |s, p, i| {
        const left = s.len - p;
        if (left < least) {
            least = left;
            pick = i;
        }
    }
    self.sound[pick] = samples;
    self.pos[pick] = 0;
    self.gain[pick] = gain;
}

pub fn mix(self: *Mixer, out: []i16) void {
    for (out, 0..) |*o, k| {
        var sum: i32 = 0;
        for (self.sound, self.pos, self.gain) |s, p, g| {
            if (p + k < s.len) sum += @divTrunc(@as(i32, s[p + k]) * g, full);
        }
        self.lp += lowpass * (@as(f32, @floatFromInt(sum)) - self.lp);
        const delayed = self.echo[self.echo_at];
        self.echo_lp += echo_damp * (delayed - self.echo_lp);
        self.echo[self.echo_at] = self.lp + echo_feedback * self.echo_lp;
        self.echo_at = (self.echo_at + 1) % echo_len;
        const y = self.lp + echo_wet * delayed;
        o.* = @intFromFloat(std.math.clamp(@round(y), std.math.minInt(i16), std.math.maxInt(i16)));
    }
    for (&self.sound, &self.pos) |*s, *p| {
        p.* = @intCast(@min(s.len, p.* + out.len));
    }
}

test "mix sums voices, clamps, and voices end" {
    const t = std.testing;
    var m: Mixer = .{};
    const steady: [400]i16 = @splat(1000);
    const loud: [400]i16 = @splat(30000);
    m.play(&steady, full);
    m.play(&loud, full);
    var out: [800]i16 = undefined;
    m.mix(&out);
    // the low pass settles on the sum within a few samples
    try t.expectEqual(@as(i16, 31000), out[300]);
    // both voices ended (the echo is still quiet this early)
    try t.expect(@abs(out[600]) < 100);
    m.play(&loud, full);
    m.play(&loud, full);
    m.mix(out[0..400]);
    try t.expectEqual(@as(i16, std.math.maxInt(i16)), out[300]);
}

test "the echo comes back late and softer" {
    const t = std.testing;
    var m: Mixer = .{};
    const click: [64]i16 = @splat(20000);
    m.play(&click, full);
    var out: [echo_len + 400]i16 = undefined;
    m.mix(&out);
    var early: u32 = 0;
    for (out[200..echo_len]) |s| early = @max(early, @abs(@as(i32, s)));
    var late: u32 = 0;
    for (out[echo_len .. echo_len + 200]) |s| late = @max(late, @abs(@as(i32, s)));
    try t.expect(early < 50);
    try t.expect(late > 1000 and late < 20000);
}

test "a new sound takes the voice closest to its end when all are busy" {
    var m: Mixer = .{};
    const long: [10]i16 = @splat(1);
    const short: [3]i16 = @splat(2);
    for (0..voices - 1) |_| m.play(&long, full);
    m.play(&short, full);
    const fresh: [5]i16 = @splat(7);
    m.play(&fresh, full);
    try std.testing.expectEqual(@as(usize, 5), m.sound[voices - 1].len);
}

test "a quieter voice plays at its gain" {
    var m: Mixer = .{};
    const steady: [400]i16 = @splat(10000);
    m.play(&steady, full / 5);
    var out: [300]i16 = undefined;
    m.mix(&out);
    try std.testing.expect(@abs(out[200] - 2000) <= 2);
}
