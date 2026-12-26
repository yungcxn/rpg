//! where the iron strikes: rust, green water, black sheets, and what flies off it

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const splash = @import("splash.zig");
const Turn = @import("forged/Turn.zig");
const own_green = @import("own_green.zig");
const Color = palette.Color;

pub const Hit = struct {
    level: u2,
    /// the ground under the foe, `up` where it is struck
    at: [2]f64,
    up: f64,
    way: Way = .right,
    size: f64 = 1,
};

/// the way the blow goes
pub const Way = enum { right, left, down, up };

/// strip frames
pub const tongues_life = 5;

/// behind the foe. lit by the hour
pub fn tongues(pen: anytype, slap: Hit, age: u32, seed: u32) void {
    if (age >= tongues_life) return;
    const last = slap.level - 1;
    const root = @sqrt(slap.size);
    const far = ([3]f64{ 13, 19, 27 })[last] * root;
    const broad = ([3]f64{ 1.3, 2.3, 3 })[last] *
        number.power(0.4, slap.size * 0.5) * two_to_04;
    const tones = ([3][3]Color{
        .{ .sand, .orange, .rust }, .{ .snow, .sky, .green }, .{ .snow, .sky, .blue },
    })[last];
    var rolls: number.Rolls = .init(seed);
    const torn = rolls.below(99);
    const now = cyborg_ink.float(age);
    const out = turned(slap.way, .{ 7, 0 });
    // going up the field it breaks out from behind the struck body, over its back
    const over: f64 = if (slap.way == .up) 6 else 0;
    const place: [2]f64 = .{
        number.half_even(slap.at[0] + out[0]),
        number.half_even(slap.at[1] - 2 + out[1]) - number.half_even(slap.up + over),
    };
    // a blow along the field throws them up off it, one up or down it to both sides alike
    const middle: f64 = switch (slap.way) {
        .right, .left => -31,
        .down, .up => 0,
    };
    var weave: Weave = undefined;
    const grown = ([5]f64{ 0.7, 1, 1.12, 1.2, 1.25 })[age];
    const reach = far * 1.12 * grown + 6;
    weave.begin(
        .{ place[0] - reach, place[1] - reach },
        .{ place[0] + reach, place[1] + @min(far * 0.8, reach) + 12 },
    );
    const count = 2 + @as(usize, slap.level);
    for (0..count) |i| {
        const own: i32 = @intCast(i);
        const share = cyborg_ink.float(i) / cyborg_ink.float(count - 1);
        const fan = middle - 35 + 70 * share;
        const aim = std.math.degreesToRadians(fan + 9 * number.noise(own, torn, 0));
        const sheds = number.noise(own, @as(i32, torn) + 7, 0);
        const long = far * (0.62 + 0.5 * number.noise(own, @as(i32, torn) + 3, 0)) * grown;
        const from = long * ([5]f64{ 0, 0.12, 0.42, 0.62, 0.8 })[age];
        const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
        const lane: i32 = @intFromFloat(number.half_even(sheds * 40));
        const per_long = 1 / long;
        for (number.count_of(from * 2)..number.count_of(long * 2)) |j| {
            const r = cyborg_ink.float(j) * 0.5;
            const v = r * per_long;
            if (v > 0.55) {
                const holes = (v - 0.5) * 0.9 + now * 0.08;
                if (number.noise(@intCast(j / 3), lane, torn) < holes) continue;
            }
            const swell = trig.sin(@min(1, 0.2 + v * 0.95) * std.math.pi);
            const half = broad * number.power(0.6, swell) * (1 - now * 0.13);
            const bow = if (slap.level > 1) (4 + 3 * sheds) * v * v else 0;
            const wide = @floor(half);
            var across = -wide;
            while (across <= wide) : (across += 1) {
                const lit = across < -half * 0.3 or v > 0.85;
                const dark = across >= half * 0.45;
                const color = tones[if (lit) 0 else @as(usize, 1) + @intFromBool(dark)];
                const px = turned(slap.way, .{
                    along[0] * r - along[1] * across,
                    along[1] * r + along[0] * across,
                });
                const x = number.half_even(px[0]);
                const y = number.half_even(px[1] + bow);
                weave.put(place[0] + x, place[1] + y, color, true);
            }
        }
    }
    splash.lay_torn(&weave, pen, age < 3);
}

// a place as the blow to the right has it; up and down the field it is seen flat
fn turned(way: Way, at: [2]f64) [2]f64 {
    return switch (way) {
        .right => at,
        .left => .{ -at[0], at[1] },
        .down => .{ -at[1], at[0] * Turn.flat },
        .up => .{ at[1], -at[0] * Turn.flat },
    };
}

// 2 to the power .4: the table of powers ends at 1, a size at 2
const two_to_04 = 1.3195079107728942;

/// what flies off the iron: `count` of each kind, `way` a unit vector and `fan` how wide round it
pub const Scrap = struct {
    level: u2,
    up: f64 = 1,
    count: u32 = 3,
    power: f64 = 1.4,
    lift: f64 = 1.4,
    way: [2]f64 = .{ 1, 0 },
    fan: f64 = 360,
};
/// strip frames
pub const scrap_life = 50;

/// 1 rust and turf, 2 weed and drops, 3 drops
pub fn scrap(pen: anytype, at: [2]f64, how: Scrap, which: crumbs.Which, age: u32, seed: u32) void {
    if (age >= scrap_life) return;
    const throw: crumbs.Throw = .{
        .kind = .rust,
        .count = how.count,
        .power = how.power,
        .look = how.way,
        .fan = how.fan,
        .up = how.up,
        .lift = how.lift,
        .life = 24,
        .rest = 20,
    };
    var first = throw;
    var second = throw;
    switch (how.level) {
        1 => {
            second.kind = .turf;
            second.life = 22;
            second.rest = 8;
        },
        2 => {
            first.kind = .weed;
            first.life = 26;
            first.rest = 8;
            second.power *= 1.2;
            second.long = 4;
        },
        else => {
            second.count += 1;
            second.power *= 1.5;
            second.long = 6;
        },
    }
    if (how.level > 1) {
        second.kind = .water;
        second.life = 18;
        second.rest = 0;
    }
    const tears = if (how.level == 1) pen else own_green.on(pen);
    if (how.level < 3) crumbs.draw(tears, at, first, which, age + 1, seed);
    // drops are gone as they land
    if (which == .lying and second.rest == 0) return;
    crumbs.draw(pen, at, second, which, age + 1, crumbs.part_seed(seed, 1));
}

test "slap: it keeps the px compared with the picked strips' own drawing, gone at its end" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| {
        const slap: Hit = .{ .level = @intCast(level), .at = .{ 40, 60 }, .up = 9 };
        for (0..5) |age| tongues(pen, slap, @intCast(age), 5);
        for (0..30) |age| scrap(pen, slap.at, .{ .level = slap.level }, .flying, @intCast(age), 5);
        const so_far = sum;
        tongues(pen, slap, tongues_life, 5);
        for ([_]crumbs.Which{ .flying, .lying }) |which|
            scrap(pen, slap.at, .{ .level = slap.level }, which, scrap_life, 5);
        try t.expectEqual(so_far, sum);
    }
    try t.expectEqual(@as(u64, 11408227739560943902), sum);
}
