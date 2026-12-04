// the soft limiter on the master bus, after the mix: stereo linked, no latency. below the
// ceiling the gain is exactly 1 and the signal passes untouched. a peak over it pulls the gain
// down with a fast attack (a quarter of a millisecond) and lets it back over a slow release;
// what the attack lets through meanwhile is bent into the headroom above the ceiling by a
// tanh knee, so the output never reaches full scale and never wraps or hard clips.
const std = @import("std");
const synth = @import("synth");

const Limiter = @This();

pub const ceiling: f32 = 29205;
const top: f32 = 30000;
const attack_ms = 0.25;
const release_ms = 120.0;
const attack = coefficient(attack_ms);
const release = coefficient(release_ms);

gain: f32 = 1,

fn coefficient(ms: f32) f32 {
    return 1 - @exp(-1000 / (ms * @as(f32, synth.rate)));
}

// one frame in place (left, right)
pub fn frame(self: *Limiter, pair: *[2]f32) void {
    const peak = @max(@abs(pair[0]), @abs(pair[1]));
    const need = if (peak * self.gain > ceiling) ceiling / peak else 1;
    if (need < self.gain) {
        self.gain += (need - self.gain) * attack;
    } else if (self.gain < 1) {
        self.gain = @min(1, self.gain + (1 - self.gain) * release + 1e-6);
    }
    if (self.gain == 1 and peak <= ceiling) return;
    for (pair) |*s| s.* = knee(s.* * self.gain);
}

fn knee(x: f32) f32 {
    const over = @abs(x) - ceiling;
    if (over <= 0) return x;
    const room = top - ceiling;
    return std.math.copysign(ceiling + room * std.math.tanh(over / room), x);
}

test "below the ceiling nothing changes, the gain stays exactly 1" {
    var l: Limiter = .{};
    for (0..1000) |i| {
        const v: f32 = @floatFromInt(@as(i32, @intCast(i)) * 29 - 14500);
        var pair = [2]f32{ v, -v };
        l.frame(&pair);
        try std.testing.expectEqual(v, pair[0]);
        try std.testing.expectEqual(-v, pair[1]);
    }
    try std.testing.expectEqual(@as(f32, 1), l.gain);
}

test "a loud stack comes out under full scale, then the gain returns to 1" {
    var l: Limiter = .{};
    var loudest: f32 = 0;
    for (0..4000) |i| {
        const v: f32 = if (i < 2000) 90000 else 1000;
        var pair = [2]f32{ v, v };
        l.frame(&pair);
        loudest = @max(loudest, pair[0]);
        if (i >= 2000) try std.testing.expect(pair[0] <= 1000);
    }
    try std.testing.expect(loudest <= top);
    var pair = [2]f32{ 1000, 1000 };
    for (0..synth.rate) |_| {
        pair = .{ 1000, 1000 };
        l.frame(&pair);
    }
    try std.testing.expectEqual(@as(f32, 1), l.gain);
}
