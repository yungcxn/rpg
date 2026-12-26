//! what his cut throws off a foe, by level: sparks; red silk with them; and a coin

const std = @import("std");
const number = @import("../../../base/number.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const coin = @import("coin.zig");

/// off a middle up to 12 px over the ground
pub const life = 78;

/// `at` the foe, `up` his middle; `look`: the way of the cut
pub fn draw(
    pen: anytype,
    at: [2]f64,
    up: f64,
    look: [2]f64,
    level: u2,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    if (age >= life) return;
    const place: [2]f64 = .{ at[0], at[1] + 1 };
    crumbs.draw(pen, place, .{
        .kind = .spark,
        .count = 4 + 2 * @as(u32, level),
        .power = 2.8,
        .look = look,
        .fan = 90,
        .up = up,
        .lift = 1.5,
        .life = 13,
    }, which, age + 1, crumbs.part_seed(seed, 0));
    if (level < 2) return;
    crumbs.draw(pen, place, .{
        .kind = .silk,
        .count = 2 + @as(u32, level),
        .power = 2.2,
        .look = look,
        .fan = 120,
        .up = up,
        .lift = 1.8,
        .life = 22,
        .rest = 14,
    }, which, age + 1, crumbs.part_seed(seed, 1));
    if (level < 3) return;
    coin.toss(pen, &loose_coin(place, up, look, seed), which, age);
}

/// under its coin as it flies, flat
pub fn shade(pen: anytype, at: [2]f64, up: f64, look: [2]f64, level: u2, age: u32, seed: u32) void {
    if (level < 3) return;
    coin.shade(pen, &loose_coin(.{ at[0], at[1] + 1 }, up, look, seed), age);
}

fn loose_coin(place: [2]f64, up: f64, look: [2]f64, seed: u32) coin.Toss {
    var rolls: number.Rolls = .init(crumbs.part_seed(seed, 2));
    const along = rolls.between(0.8, 2.6);
    const aside = rolls.between(-0.2, 0.25);
    return .{
        .flight = .{
            .at = place,
            .up = up + 3,
            .drift = coin.thrown(look, along, aside),
            .rise = rolls.between(2.2, 3.8),
            .falls = 0.27,
            .bounce = coin.bounce,
        },
        .rest = 12,
        .spin = 0.7,
        .turn = rolls.below(6),
    };
}

test "spray: each level keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for (0..life) |n| for ([_]crumbs.Which{ .flying, .lying }) |which| {
        const at: [2]f64 = .{ 60.4, 70.6 };
        draw(pen, at, 9, .{ 1, 0 }, @intCast(level), which, @intCast(n), 5);
    };
    try std.testing.expectEqual(@as(u64, 18439328568234204334), sum);
}

test "spray: it is over at its time, whatever flew" {
    var last: u32 = 0;
    for (0..400) |seed| for (0..life) |n| {
        var sum: u64 = 0;
        const pen: PxSum = .{ .sum = &sum };
        draw(pen, .{ 60, 70 }, 12, .{ 1, 0 }, 3, .lying, @intCast(n), @intCast(seed));
        if (sum != 0) last = @max(last, @as(u32, @intCast(n)));
    };
    try std.testing.expectEqual(life - 1, last);
}
