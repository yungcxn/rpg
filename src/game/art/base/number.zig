//! the rolls, the noise, the powers and the dither that fx drawn px by px are made of

const std = @import("std");
const Rng = @import("engine:Rng.zig");
const dither = @import("engine:shader/dither.zig");

/// one roll after the other out of one seed
pub const Rolls = struct {
    rng: Rng,

    pub fn init(seed: u32) Rolls {
        return .{ .rng = .init(seed) };
    }

    /// 0 to 1, never 1
    pub fn unit(rolls: *Rolls) f64 {
        return @as(f64, @floatFromInt(rolls.rng.next())) / 4294967296.0;
    }

    pub fn between(rolls: *Rolls, low: f64, high: f64) f64 {
        return low + (high - low) * rolls.unit();
    }

    /// 0 to `count` - 1
    pub fn below(rolls: *Rolls, count: u8) u8 {
        return @intFromFloat(rolls.unit() * @as(f64, @floatFromInt(count)));
    }

    /// a whole number, both ends in
    pub fn whole(rolls: *Rolls, low: i32, high: i32) i32 {
        const count: f64 = @floatFromInt(high - low + 1);
        return low + @as(i32, @intFromFloat(rolls.unit() * count));
    }
};

/// a half to the even px, as every pen rounds
pub fn half_even(value: f64) f64 {
    const whole_only = 0x1.8p52;
    return (value + whole_only) - whole_only;
}

pub fn count_of(value: f64) usize {
    return @intFromFloat(half_even(@max(0, value)));
}

/// 0 to 1, always the same at a px
pub fn noise(x: i32, y: i32, seed: u32) f64 {
    var v = @as(u32, @bitCast(x)) *% 374761393 +% @as(u32, @bitCast(y)) *% 668265263 +%
        seed *% 1442695041;
    v = (v ^ (v >> 13)) *% 1274126177;
    return @as(f64, @floatFromInt((v ^ (v >> 16)) & 1023)) / 1023;
}

/// noise without steps, its cells 3 px
pub fn soft_noise(x: i32, y: i32, seed: u32) f64 {
    return soft_noise_at(@floatFromInt(x), @floatFromInt(y), seed);
}

/// the same between the px
pub fn soft_noise_at(x: f64, y: f64, seed: u32) f64 {
    const across = x / 3;
    const down = y / 3;
    const i: i32 = @intFromFloat(@floor(across));
    const j: i32 = @intFromFloat(@floor(down));
    const u = across - @floor(across);
    const over = mix(noise(i, j, seed), noise(i + 1, j, seed), u);
    const under = mix(noise(i, j + 1, seed), noise(i + 1, j + 1, seed), u);
    return mix(over, under, down - @floor(down));
}

/// the 4x4 dither keeps `share` of the px round 0, 0
pub fn kept(x: i32, y: i32, share: f64) bool {
    const rank = dither.bayer4(@bitCast(x), @bitCast(y));
    return @as(f64, @floatFromInt(rank)) < share * 16;
}

/// x past the last whole `round` under it: no call, as @mod of a float is
pub fn past(x: f64, round: f64) f64 {
    return x - round * @floor(x / round);
}

pub fn mix(a: f64, b: f64, share: f64) f64 {
    return a + (b - a) * share;
}

/// `share` 0 to 1 to the power `exponent`, off a table: no math call while it draws
pub fn power(comptime exponent: f64, share: f64) f64 {
    const steps = 512;
    const table = comptime table: {
        @setEvalBranchQuota(100_000);
        var out: [steps + 2]f64 = undefined;
        for (&out, 0..) |*value, i| {
            value.* = std.math.pow(f64, @as(f64, @floatFromInt(i)) / steps, exponent);
        }
        break :table out;
    };
    const at = std.math.clamp(share, 0, 1) * steps;
    const step: usize = @intFromFloat(at);
    return mix(table[step], table[step + 1], at - @floor(at));
}

test "number: rolls stay in their bounds, a half goes even, a power is one" {
    const t = std.testing;
    var rolls: Rolls = .init(7);
    var seen: [4]bool = @splat(false);
    for (0..200) |_| {
        const rolled = rolls.whole(-1, 2);
        seen[@intCast(rolled + 1)] = true;
        const between = rolls.between(-2, 3);
        try t.expect(between >= -2 and between < 3);
    }
    try t.expectEqual([4]bool{ true, true, true, true }, seen);
    try t.expectEqual([4]f64{ 0, 2, 2, -2 }, .{
        half_even(0.5), half_even(1.5), half_even(2.5), half_even(-1.5),
    });
    try t.expectApproxEqAbs(std.math.pow(f64, 0.3, 1.7), power(1.7, 0.3), 1e-5);
    try t.expectEqual(@as(f64, 1), power(0.8, 1));
}
