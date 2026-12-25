//! the leap on the gun's recoil: its flame up or down the field, that flame's smoke, his wake

// up or down the field he lies on the gun and hides it: one flame out of the mouth between his
// boots, drawn under his body. a leap to the side has blast.zig's fire. `leap` is the way he goes

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const number = @import("../../../base/number.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const soft = @import("piece/soft.zig");
const PxSum = @import("piece/PxSum.zig");
const Puff = @import("piece/Puff.zig");
const Ray = @import("piece/Ray.zig");
const crumbs = @import("piece/crumbs.zig");
const fire_glow = @import("piece/fire_glow.zig");
const Color = palette.Color;

/// up or down the field; his feet on it, his height
pub const Lying = struct { feet: [2]f64, up: f64, down: bool, level: u2 };

/// frames of his flight, the shot and the first of the skid with it
const flame_life = [3]u32{ 10, 11, 13 };
pub const smoke_life = 18;
pub const embers_life = 15;
pub const glow_life = 4;

// the mouth as the bodies hold it, px from his feet
const mouth_down = [3]f64{ -26.2, -27.68, -30.5 };
const mouth_up = [3]f64{ -3.5, -2.78, -0.5 };

// how big the flame is at each frame: the shot, then less and less through the flight
const flames: [3][13]f64 = table: {
    @setEvalBranchQuota(100_000);
    var out: [3][13]f64 = @splat(@splat(0));
    for (&out, [3]f64{ 8, 9, 11 }) |*row, flight| for (row, 0..) |*grown, age| {
        const far = @min(1, @as(f64, @floatFromInt(age)) / flight);
        grown.* = 1.15 - 0.9 * std.math.pow(f64, far, 1.5);
    };
    break :table out;
};

/// it streams off against his way, thins out as he flies; under his body
pub fn flame(pen: anytype, lying: Lying, age: u32) void {
    const level = lying.level - 1;
    if (age >= flame_life[level]) return;
    const back: f64 = if (lying.down) -1 else 1;
    const grown = flames[level][age];
    const long = ([3]f64{ 15, 25, 34 })[level] * grown;
    const wide = ([3]f64{ 3.6, 4.6, 5.4 })[level] * (0.55 + 0.45 * grown);
    const ramp = ([3][4]Color{
        .{ .snow, .sand, .orange, .orange },
        .{ .snow, .snow, .sand, .orange },
        .{ .snow, .sand, .orange, .red },
    })[level];
    const mouth = (if (lying.down) mouth_down else mouth_up)[level];
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{
        .pen = pen,
        .at = .{
            number.half_even(lying.feet[0]),
            // a px back in the barrel
            number.half_even(lying.feet[1]) - number.half_even(lying.up) +
                @floor(mouth) - back,
        },
    };
    var scratch: Scratch = undefined;
    const apart = spot.apart(&scratch, 44);
    const now = cyborg_ink.float(age);
    const share = 1 / long;
    var ray: Ray = .init(.{ 0, back }, 0, long, wide * 1.5 + 2.2);
    while (ray.next()) |px| {
        const far = px.along * share;
        const across = px.across + 2.2 * trig.sin(px.along * 0.32 - now * 1.3) * far;
        const body = wide * @min(1, far * 3 + 0.5) * number.power(0.6, 1 - far);
        const torn = soft.at(px.along * 0.6 - now * 2.4, across * 0.8, 5);
        const out = @abs(across) / @max(0.1, body) + (torn - 0.45) * 1.1 * far;
        if (out > 1) continue;
        const outer = if (out < 0.9) ramp[2] else ramp[3];
        const inner = if (out < 0.7 and far < 0.85) ramp[1] else outer;
        apart.put(px.x, px.y, if (out < 0.42 and far < 0.7) ramp[0] else inner);
    }
    spot.edged(&scratch, .ink);
}

// the place on the field the mouth's fire comes from, 11 px under it at the shot
fn root(lying: Lying) [2]f64 {
    const mouth = (if (lying.down) mouth_down else mouth_up)[lying.level - 1];
    return .{ lying.feet[0], lying.feet[1] + mouth + 8 };
}

/// five puffs where he left the ground: `lying` as it was at the shot. behind him when he goes down
/// the field, before him when he goes up
pub fn smoke(on: anytype, lying: Lying, age: u32, seed: u32) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const back: f64 = if (lying.down) -1 else 1;
    const at = root(lying);
    const asides = [_]f64{ -7, 6, 0, 9, -9 };
    const radii = [_]f64{ 4.6, 4, 5, 3.2, 3 };
    const drifts = [_]f64{ -0.6, 0.6, 0.1, 0.8, -0.9 };
    for (asides, radii, drifts, 0..) |aside, radius, drift, i| {
        const puff: Puff = .{
            .at = .{ at[0] + aside, at[1] + back * (3 + 2 * cyborg_ink.float(i)) },
            .up = 3,
            .radius = radius,
            .ramp = ([3][]const Color{
                &.{ .sky, .sky, .blue, .navy },
                &.{ .snow, .snow, .sky, .blue },
                &.{ .rust, .wine, .navy, .ink },
            })[lying.level - 1],
            .life = 14,
            .drift = .{ drift, back * 0.5 },
            .rise = 0.1,
            .grows = 1.3,
            .waits = @intCast(2 + i / 2),
        };
        puff.draw(pen, age, crumbs.part_seed(seed, @intCast(i)));
    }
}

/// `lying` as it was at the shot
pub fn embers(pen: anytype, lying: Lying, age: u32, seed: u32) void {
    crumbs.draw(pen, root(lying), .{
        .kind = .ember,
        .count = 5 + 4 * @as(u32, lying.level),
        .power = 3,
        .lift = 1,
        .fan = 60,
        .look = .{ 0, if (lying.down) -1 else 1 },
        .up = lying.up + 8,
        .life = 13,
    }, .flying, age + 1, seed);
}

/// the light of the shot on the grass; `lying` as it was at the shot
pub fn glow(pen: anytype, lying: Lying, age: u32) void {
    fire_glow.draw(pen, .{
        .at = root(lying),
        .radius = 20 + 6 * cyborg_ink.float(lying.level),
        .color = .sand,
        .life = glow_life,
    }, age);
}

/// a piece of his way to the side or slantwise: it stays where he was that frame
const Wake = struct {
    feet: [2]f64,
    up: f64,
    // the way he leaps, a unit vector
    leap: [2]f64,
    level: u2,
    // 0 to 1, whole once he is 40 px out: no rag is longer than the way he came
    share: f64,
};

/// a new one every second frame of the flight, from its second on
pub const wake_every = 2;
pub const wake_life = 5;

const longest_rag = 32;
const shortest_piece = 9;
const Pieces = std.StaticBitSet(longest_rag);

// which px along a rag the noise leaves, older less; what is left shorter than a piece is gone:
// it would be a lone square with an edge round it
fn pieces(long: f64, aside: f64, now: f64, roll: u32) Pieces {
    var out: Pieces = .empty;
    var from: usize = 0;
    const count: usize = @intFromFloat(@ceil(long));
    for (0..count + 1) |i| {
        const along = cyborg_ink.float(i) * 0.5 + cyborg_ink.float(roll);
        if (i < count and soft.at(along, aside * 9, roll) > now * 0.14) continue;
        if (i - from >= shortest_piece) out.setRangeValue(.{ .start = from, .end = i }, true);
        from = i + 1;
    }
    return out;
}

/// three rags of torn air behind him, at level 3 of fire
pub fn wake(pen: anytype, how: Wake, age: u32, seed: u32) void {
    if (age >= wake_life) return;
    var rolls: number.Rolls = .init(seed);
    const roll = rolls.below(99);
    const now = cyborg_ink.float(age);
    const level = cyborg_ink.float(how.level);
    const sunk: f64 = if (how.leap[1] > 0) 7 else 11.9;
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        number.half_even(how.feet[0] - 12 * how.leap[0]),
        number.half_even(how.feet[1] - sunk * how.leap[1]) - number.half_even(10 + how.up),
    } };
    const ramp = ([3][3]Color{
        .{ .snow, .sky, .blue },
        .{ .snow, .sand, .orange },
        .{ .sand, .orange, .red },
    })[how.level - 1];
    const wide = (1.2 + 0.5 * level) * (1 - now * 0.15);
    var scratch: Scratch = undefined;
    const apart = spot.apart(&scratch, 42);
    for ([_]f64{ -1, 0, 1 }) |aside| {
        const long = (16 + 5 * level - 5 * @abs(aside)) * (1 - now * 0.17) * how.share;
        const share = 1 / @max(1, long);
        const whole = pieces(long, aside, now, roll);
        var ray: Ray = .init(.{ -how.leap[0], -how.leap[1] }, 0, long, wide + 6 + 0.06 * long);
        while (ray.next()) |px| {
            if (px.along >= long) continue;
            const off = px.across - aside * (6 + px.along * 0.06);
            if (@abs(off) > wide * (1 - px.along * share)) continue;
            if (!whole.isSet(@intFromFloat(@max(0, px.along)))) continue;
            const old: Color = if (age < 3) ramp[1] else ramp[2];
            apart.put(px.x, px.y, if (age < 2 and px.along < long * 0.4) ramp[0] else old);
        }
    }
    spot.edged(&scratch, .ink);
}

test "leap_fire: flame, smoke, embers and wake keep the px compared with the strips'" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..smoke_life) |n| for (1..4) |l| for ([_]bool{ true, false }) |down| {
        const age: u32 = @intCast(n);
        const lying: Lying = .{
            .feet = .{ 60.4, 70.7 },
            .up = 3,
            .down = down,
            .level = @intCast(l),
        };
        glow(pen, lying, age);
        smoke(pen, lying, age, 9);
        flame(pen, lying, age);
        embers(pen, lying, age, 9);
        wake(pen, .{
            .feet = lying.feet,
            .up = 6.2,
            .leap = if (down) .{ 1, 0 } else .{ 0.6, -0.8 },
            .level = lying.level,
            .share = 1,
        }, age, 9);
    };
    try std.testing.expectEqual(@as(u64, 10362436106763724105), sum);
}

test "leap_fire: the flame shows through its whole flight, all is over at its time" {
    const t = std.testing;
    for (1..4) |l| for ([_]bool{ true, false }) |down| {
        const lying: Lying = .{ .feet = .{ 60, 70 }, .up = 3, .down = down, .level = @intCast(l) };
        var last: u64 = 0;
        flame(PxSum{ .sum = &last }, lying, flame_life[l - 1] - 1);
        try t.expect(last != 0);
        var sum: u64 = 0;
        const pen: PxSum = .{ .sum = &sum };
        flame(pen, lying, flame_life[l - 1]);
        glow(pen, lying, glow_life);
        for (0..100) |seed| {
            smoke(pen, lying, smoke_life, @intCast(seed));
            embers(pen, lying, embers_life, @intCast(seed));
        }
        try t.expectEqual(0, sum);
    };
}
