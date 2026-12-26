//! water, earth or black water thrown up in tongues, and columns of them

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const own_green = @import("own_green.zig");
const Color = palette.Color;

/// from their lit side to their dark one
pub const water: [3]Color = .{ .snow, .sky, .blue };
pub const black: [3]Color = .{ .blue, .navy, .ink };
pub const earth: [3]Color = .{ .orange, .rust, .wine };
pub const mud: [3]Color = .{ .rust, .wine, .navy };
pub const weed: [3]Color = .{ .green, .rust, .wine };

pub const Tongues = struct {
    size: f64 = 1,
    /// two at least, `most_tongues` at most
    tongues: u8 = 7,
    wide: f64 = 1,
    tone: [3]Color = water,
    tall: f64 = 1,
    /// so much longer it takes
    slow: f64 = 1,

    /// strip frames
    pub fn life(splash: Tongues) u32 {
        return @as(u32, @intFromFloat(@floor(15 * splash.slow))) + 1;
    }
};
const most_tongues = 12;

/// each tongue rises, bows outward, tears into drops. lit by the hour
pub fn draw(pen: anytype, at: [2]f64, splash: Tongues, age: u32, seed: u32) void {
    if (age >= splash.life()) return;
    var rolls: number.Rolls = .init(seed);
    var tongues: [most_tongues]Tongue = undefined;
    const last = 1 / cyborg_ink.float(splash.tongues - 1);
    const now = cyborg_ink.float(age) / splash.slow;
    var tallest: f64 = 0;
    for (tongues[0..splash.tongues], 0..) |*tongue, i| {
        const out = cyborg_ink.float(i) * last - 0.5;
        const share = rolls.between(0.45, 1.2) * (1 - 0.4 * @abs(out) * 2);
        const q = now - rolls.between(0, 2);
        const swell = trig.sin(@min(1, (q + 1.5) * (1.0 / 13.0)) * std.math.pi);
        tongue.* = .{
            .way = out * 2 * splash.wide,
            .tall = 26 * splash.size * splash.tall * share * number.power(0.8, swell),
            .q = q,
        };
        tallest = @max(tallest, tongue.tall);
    }
    const torn = rolls.below(99);
    const place: [2]f64 = .{ number.half_even(at[0]), number.half_even(at[1] + 1) };
    // no farther than the outermost bows by now, no higher than the highest
    const bowed = splash.wide * (4 + 21 * (0.35 + now * 0.085)) * splash.size + 6;
    const reach = @min(86, 38 * splash.size * splash.wide + 8, bowed);
    var weave: Weave = undefined;
    weave.begin(
        .{
            place[0] - reach,
            place[1] - @min(160, 32 * splash.size * splash.tall + 4, tallest + 2),
        },
        .{ place[0] + reach, place[1] + 6 },
    );
    const broad = 2.3 * @sqrt(splash.size);
    const middle: [2]i32 = .{ Weave.px_of(place[0]), Weave.px_of(place[1]) };
    var tones: [3]@Vector(Weave.across, u8) = undefined;
    for (&tones, splash.tone) |*tone, color| tone.* = @splat(@backingInt(color));
    for (tongues[0..splash.tongues]) |tongue| {
        const q = tongue.q;
        const tall = tongue.tall;
        if (q < 0) continue;
        const eaten = (q - 5) * (1.0 / 8.0);
        if (eaten > 1) continue;
        const gone = number.power(1.2, eaten);
        const spread = 0.35 + q * 0.085;
        const side: f64 = if (tongue.way > 0) 1 else -1;
        const per_step = 1 / @max(1, tall * 1.6);
        const lane: i32 = @intFromFloat(number.half_even(tongue.way * 9));
        // it sways from step to step: turned on, a sine asked at its tip alone
        const on = [2]f64{ trig.sin(5 * per_step), trig.cos(5 * per_step) };
        var sine = trig.sin(tongue.way * 7);
        var cosine = trig.cos(tongue.way * 7);
        for (0..number.count_of(tall * 1.6) + 1) |j| {
            const past = cyborg_ink.float(j) * per_step > 1;
            const swayed = if (past) trig.sin(5 + tongue.way * 7) else sine;
            const turned = sine * on[1] + cosine * on[0];
            cosine = cosine * on[1] - sine * on[0];
            sine = turned;
            const v = @min(1, cyborg_ink.float(j) * per_step);
            if (v < gone) continue;
            if (v > 0.5 and q > 5) {
                if (number.noise(@intCast(j / 2), lane, torn) < (q - 5) * 0.12) continue;
            }
            const half = (broad * number.power(0.8, 1 - v) + 0.45) * (1 - 0.4 * gone);
            const cube = v * v * v;
            const x = tongue.way * (4 + (6 * v + 15 * cube) * spread) * splash.size +
                swayed * 1.3;
            const y = number.half_even(
                -tall * (1 - number.power(1.5, 1 - v)) * (1 - 0.22 * cube),
            );
            const out = @Vector(Weave.across, f64){ -3, -2, -1, 0, 1, 2, 3, 4 } * all(side);
            const lit = @as(@Vector(Weave.across, bool), @splat(v > 0.72)) |
                (out > all(half * 0.35));
            const under = @select(u8, out > all(-half * 0.4), tones[1], tones[2]);
            weave.put_across(
                middle[0] + Weave.px_of(x),
                middle[1] + Weave.px_of(y),
                @select(u8, lit, tones[0], under),
                @abs(out) <= all(@min(3, half)),
                true,
            );
        }
    }
    lay_torn(&weave, if (splash.tone[0] == weed[0]) own_green.on(pen) else pen, now < 12);
}

/// lit by the hour; torn into drops it has no ink any more. all its px are put as glowing, so what
/// comes the other way is the ink
pub fn lay_torn(weave: *const Weave, pen: anytype, whole: bool) void {
    const light = cyborg_ink.in_light(pen, &.{});
    const Nothing = struct {
        pub fn put(_: @This(), _: f64, _: f64, _: Color) void {}
        pub fn put_row(_: @This(), _: [2]i32, _: u64, _: *const [Weave.word]u8) void {}
    };
    if (whole)
        weave.lay(light, light, .ink, Weave.no_floor)
    else
        weave.lay(Nothing{}, light, .ink, Weave.no_floor);
}

// `tall` px, `q` frames since it broke out
const Tongue = struct { way: f64, tall: f64, q: f64 };

/// strip frames
pub const drops_life = 33;

/// what flies off it: drops off water, chips off earth
pub fn drops(
    pen: anytype,
    at: [2]f64,
    splash: Tongues,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    crumbs.draw(pen, at, .{
        .kind = if (splash.tone[0] == .snow) .water else .rust,
        .count = @intCast(number.count_of(5 * splash.size)),
        .power = 2.4,
        .up = 6,
        .lift = 2.8 * @sqrt(splash.tall),
        .life = 22,
        .rest = 6,
        .long = 4,
    }, which, age + 1, seed);
}

/// what the ground throws up: earth; water with earth at its foot; black water under white
pub const Column = struct {
    stage: u2,
    size: f64,
    tall: f64 = 1,
    /// the anchor's own level: a better one throws water at the first stage too
    level: u2 = 1,

    /// back to front
    pub fn splashes(column: Column) [2]?Tongues {
        const size = column.size;
        const tall = column.tall;
        return switch (column.stage) {
            1 => .{
                if (column.level > 1)
                    .{ .size = size * 0.55, .tongues = 5, .wide = 1.1, .tall = tall }
                else
                    null,
                .{
                    .size = size,
                    .tongues = 9,
                    .wide = 0.9,
                    .tone = if (column.level == 3) mud else earth,
                    .tall = tall,
                    .slow = 1.2,
                },
            },
            2 => .{
                .{ .size = size * 0.75, .wide = 1.3, .tone = weed, .tall = tall * 0.7 },
                .{ .size = size, .wide = 0.75, .tall = tall * 1.15, .slow = 1.2 },
            },
            else => .{
                .{
                    .size = size * 1.05,
                    .tongues = 9,
                    .wide = 1.15,
                    .tone = black,
                    .tall = tall * 0.85,
                    .slow = 1.25,
                },
                .{ .size = size, .tongues = 9, .wide = 0.7, .tall = tall * 1.2, .slow = 1.3 },
            },
        };
    }
};
pub const column_life = 20;

pub fn rise(pen: anytype, at: [2]f64, column: Column, age: u32, seed: u32) void {
    for (column.splashes(), 0..) |splash, i|
        draw(pen, at, splash orelse continue, age, crumbs.part_seed(seed, @intCast(i)));
}

fn all(value: f64) @Vector(Weave.across, f64) {
    return @splat(value);
}

test "splash: it keeps the px compared with the picked strips' own drawing, gone at its end" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |stage| {
        const column: Column = .{ .stage = @intCast(stage), .size = 1.2, .tall = 1.25, .level = 3 };
        for (0..column_life) |age| rise(pen, .{ 40, 60 }, column, @intCast(age), 7);
        for (column.splashes()) |splash| try t.expect(splash.?.life() <= column_life);
        drops(pen, .{ 40, 60 }, column.splashes()[1].?, .flying, 5, 9);
        const so_far = sum;
        rise(pen, .{ 40, 60 }, column, column_life, 7);
        drops(pen, .{ 40, 60 }, column.splashes()[1].?, .flying, drops_life, 9);
        try t.expectEqual(so_far, sum);
    }
    try t.expectEqual(@as(u64, 12189980287510602709), sum);
}
