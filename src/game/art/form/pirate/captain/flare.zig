//! what a power leaves in the air where it strikes: torn tongues of its color, thrown up and out

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const PoleFires = @import("PoleFires.zig");
const canvas = @import("canvas.zig");

pub const life = 10;
const count = 7;

pub const Burst = struct {
    power: PoleFires.Power,
    at: [2]f64,
    /// px over the ground it bursts at
    up: f64 = 3,
    size: f64 = 1,
    /// how far its tongues lean apart
    wide: f64 = 1,
};

/// a ball of the sky by level - 1; under it, the small ones after the first
pub const of_ball = [3]f64{ 0.6 * whole, 0.85 * whole, 1.25 * whole };
const whole = std.math.pow(f64, 1.05, 1.6);

pub fn draw(pen: anytype, flare: Burst, age: u32, seed: u32) void {
    if (age >= life) return;
    const colors = &PoleFires.colors[@backingInt(flare.power)];
    const grown = ([life]f64{ 0.5, 0.85, 1, 1.05, 1.08, 1.1, 1.1, 1.1, 1.1, 1.1 })[age];
    const time = cyborg_ink.float(age);
    const burnt = @max(0, time - 2) * (1.0 / 7.5);
    const most = 4;
    const thick = 2.6 * comptime_root * number.power(0.6, flare.size / most) *
        (1 - time * 0.05);
    var own: canvas.Of(128, 88) = undefined;
    own.begin(.{ -64, -76 });
    const apart = own.pen(.{ 0, 0 });
    var rolls: number.Rolls = .init(seed);
    for (0..count) |i| {
        const side = cyborg_ink.float(i) - count / 2;
        const degrees = -90 + side * 23 * flare.wide + rolls.between(-8, 8);
        const share = rolls.between(0.6, 1.15) * (1.15 - @abs(side) * 0.15);
        const bend = rolls.between(-1, 1);
        const long = 25 * flare.size * share * grown;
        const per_px = 1 / long;
        const aim = std.math.degreesToRadians(degrees);
        const way: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
        var half_px: usize = @intFromFloat(burnt * long * 2);
        while (half_px < @as(usize, @intFromFloat(long * 2))) : (half_px += 1) {
            const u = cyborg_ink.float(half_px) * 0.5;
            const far = u * per_px;
            const half = thick * number.power(0.7, 1 - far) + 0.3;
            const off = bend * far * far * 5;
            var j: f64 = -4;
            while (j <= 4) : (j += 1) {
                if (@abs(j) > half) continue;
                const heart = age < 4 and @abs(j) < half * 0.45 and far < 0.7;
                const cool: usize = if (far < 0.9) 2 else 3;
                const warm: usize = if (far < 0.6 and age < 6) 1 else cool;
                apart.put(
                    way[0] * u - way[1] * (j + off),
                    way[1] * u + way[0] * (j + off),
                    colors[if (heart) 0 else warm],
                );
            }
        }
    }
    own.lay(pen, .{ .at = .{
        number.half_even(flare.at[0]),
        number.half_even(flare.at[1] + 1) - number.half_even(flare.up),
    }, .ink = true });
}

const comptime_root = std.math.pow(f64, 4, 0.6);

test "flare: every power keeps the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (std.enums.values(PoleFires.Power)) |power| for ([_]f64{ 0.5, 1, 1.8 }) |size|
        for (0..life + 1) |age| draw(pen, .{
            .power = power,
            .at = .{ 100, 120 },
            .size = size,
            .wide = 0.8 + size * 0.2,
        }, @intCast(age), 5);
    try t.expectEqual(@as(u64, 9430684237508321720), sum);
}
