//! f32 sin, cos, exp, log and pow and a whole number's split, with no call and no integer divide

// for the frame path (agent/tool/hot.zig counts both there); worked in f64, so a value is the
// toolchain's f32 one but for its last bits

const std = @import("std");
const trig = @import("engine:trig.zig");

pub fn sin(angle: f32) f32 {
    return @floatCast(trig.sin(angle));
}

pub fn cos(angle: f32) f32 {
    return @floatCast(trig.cos(angle));
}

const mantissa_bits = 52;
const exponent_bias = 1023;

fn exp_wide(x: f64) f64 {
    // past these an f32 is 0 or infinite
    const power = std.math.clamp(x, -110, 90);
    const twos = @round(power / std.math.ln2);
    const rest = power - twos * std.math.ln2;
    var sum: f64 = 1;
    comptime var term = 10;
    inline while (term > 0) : (term -= 1) {
        sum = 1 + sum * rest * (1.0 / @as(comptime_float, term));
    }
    const exponent: u64 = @intCast(@as(i64, @intFromFloat(twos)) + exponent_bias);
    return sum * @as(f64, @bitCast(exponent << mantissa_bits));
}

/// of a normal x over 0
fn log_wide(x: f64) f64 {
    const bits: u64 = @bitCast(x);
    const one: u64 = exponent_bias << mantissa_bits;
    const below_one = (1 << mantissa_bits) - 1;
    var twos = @as(f64, @floatFromInt(bits >> mantissa_bits)) - exponent_bias;
    var part: f64 = @bitCast(bits & below_one | one);
    if (part > std.math.sqrt2) {
        part /= 2;
        twos += 1;
    }
    const s = (part - 1) / (part + 1);
    const squared = s * s;
    var sum: f64 = 0;
    comptime var odd = 13;
    inline while (odd > 0) : (odd -= 2) sum = sum * squared + 1.0 / @as(comptime_float, odd);
    return twos * std.math.ln2 + 2 * s * sum;
}

pub fn exp(x: f32) f32 {
    return @floatCast(exp_wide(x));
}

/// of x over 0
pub fn log(x: f32) f32 {
    std.debug.assert(x > 0);
    return @floatCast(log_wide(x));
}

/// x from 0 on, to a power over 0
pub fn pow(x: f32, power: f32) f32 {
    return @floatCast(pow_wide(x, power));
}

/// the same of an f64: what it gives fits an f32's range
pub fn pow_wide(x: f64, power: f64) f64 {
    std.debug.assert(x >= 0 and power > 0);
    if (x == 0) return 0;
    return exp_wide(power * log_wide(x));
}

pub const Split = struct { times: u32, rest: u32 };

/// how many times `by` goes into `n`, and what is left: an f64 holds both whole, its quotient cut
/// off is the exact one
pub fn split(n: u32, by: u32) Split {
    std.debug.assert(by > 0);
    const wide = @as(f64, @floatFromInt(n)) / @as(f64, @floatFromInt(by));
    const times: u32 = @intFromFloat(wide);
    return .{ .times = times, .rest = n - times * by };
}

test "quick: the toolchain's sin, cos, exp, log and pow within a few of an f32's last bits" {
    const t = std.testing;
    const near = 4 * std.math.floatEps(f32);
    for (0..100_000) |k| {
        const at: f32 = @floatFromInt(k);
        const angle = (at - 50_000) * 0.0137;
        try t.expectApproxEqAbs(@sin(angle), sin(angle), near);
        try t.expectApproxEqAbs(@cos(angle), cos(angle), near);
        const power = (at - 50_000) * 0.0016;
        try t.expectApproxEqRel(@exp(power), exp(power), near);
        const over = at * at * 0.00037 + 0.0001;
        try t.expectApproxEqAbs(@log(over), log(over), near * @max(1, @abs(@log(over))));
        const share = at / 100_000;
        try t.expectApproxEqRel(std.math.pow(f32, share, 2.0 / 3.0), pow(share, 2.0 / 3.0), near);
    }
    try t.expectEqual(0, pow(0, 0.5));
}

test "quick: a split is the integer divide's, to the last number" {
    const t = std.testing;
    const last = std.math.maxInt(u32);
    for (1..3000) |k| {
        const by: u32 = @intCast(k * k * 7 % 4001 + 1);
        for ([_]u32{ 0, by - 1, by, last / by * by - 1, last / by * by, last, last - by }) |n| {
            try t.expectEqual(Split{ .times = n / by, .rest = n % by }, split(n, by));
        }
    }
    try t.expectEqual(Split{ .times = 1, .rest = 0 }, split(last, last));
    try t.expectEqual(Split{ .times = last, .rest = 0 }, split(last, 1));
}
