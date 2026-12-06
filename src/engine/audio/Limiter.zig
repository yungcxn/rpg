//! the soft limiter on the master bus: untouched below the ceiling, a tanh knee above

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

// the same limiter in integers: gain in 1/2^30, the knee from a tanh table
pub const Int = struct {
    pub const one: i64 = 1 << 30;
    const ceil_i: i64 = @intFromFloat(ceiling);
    const top_i: i64 = @intFromFloat(top);
    const attack_i: i64 = @intFromFloat(@round(attack * one));
    const release_i: i64 = @intFromFloat(@round(release * one));
    // tanh(i / 64) in 1/32768, i over 0..4 rooms
    const table = blk: {
        @setEvalBranchQuota(10000);
        var t: [257]i32 = undefined;
        for (&t, 0..) |*v, i| v.* = @intFromFloat(@round(32768 * std.math.tanh(@as(f64, i) / 64)));
        break :blk t;
    };

    gain: i64 = one,

    pub fn frame(self: *Int, pair: *[2]i32) void {
        const peak: i64 = @max(@abs(pair[0]), @abs(pair[1]));
        const need = if (peak * self.gain > ceil_i * one) @divTrunc(ceil_i * one, peak) else one;
        if (need < self.gain) {
            self.gain += (need - self.gain) * attack_i >> 30;
        } else if (self.gain < one) {
            self.gain = @min(one, self.gain + ((one - self.gain) * release_i >> 30) + 1074);
        }
        if (self.gain == one and peak <= ceil_i) return;
        for (pair) |*s| s.* = knee_int(@intCast(@as(i64, s.*) * self.gain >> 30));
    }

    fn knee_int(x: i32) i32 {
        const over: i64 = @as(i64, @abs(x)) - ceil_i;
        if (over <= 0) return x;
        const room = top_i - ceil_i;
        const at = @divTrunc(over * 64 * 256, room);
        const i: usize = @intCast(@min(at >> 8, 256));
        const frac = at & 255;
        const lo: i64 = table[i];
        const hi: i64 = table[@min(i + 1, 256)];
        const t = if (i == 256) lo else lo + ((hi - lo) * frac >> 8);
        const v: i32 = @intCast(ceil_i + (room * t >> 15));
        return if (x < 0) -v else v;
    }
};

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

test "the integer limiter: quiet passes exactly, loud stays under the top, then gain 1" {
    var l: Int = .{};
    var pair = [2]i32{ 20000, -20000 };
    l.frame(&pair);
    try std.testing.expectEqual([2]i32{ 20000, -20000 }, pair);
    var loudest: i32 = 0;
    for (0..2000) |_| {
        pair = .{ 90000, -90000 };
        l.frame(&pair);
        loudest = @max(loudest, @as(i32, @intCast(@abs(pair[1]))));
    }
    try std.testing.expect(loudest <= @as(i32, @intFromFloat(top)));
    for (0..synth.rate) |_| {
        pair = .{ 1000, 1000 };
        l.frame(&pair);
    }
    try std.testing.expectEqual(Int.one, l.gain);
}

test "the integer knee follows the float knee within a sample" {
    var x: i32 = 28000;
    while (x < 200000) : (x += 37) {
        const f = knee(@floatFromInt(x));
        try std.testing.expect(@abs(@as(f32, @floatFromInt(Int.knee_int(x))) - f) <= 1.5);
        try std.testing.expectEqual(-Int.knee_int(x), Int.knee_int(-x));
    }
}
