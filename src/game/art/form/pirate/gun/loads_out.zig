//! what flies out of the swivel gun: the ball with its torn tail, the whirling chain, a grape shard

// each is drawn at the place it has now: `at` on the field, `up` over it; age 0 is the first frame
// it is seen, one step out of the mouth

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const number = @import("../../../base/number.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const soft = @import("piece/soft.zig");
const PxSum = @import("piece/PxSum.zig");
const crumbs = @import("piece/crumbs.zig");
const iron_px = @import("piece/iron_px.zig");
const Color = palette.Color;

fn spot_of(pen: anytype, at: [2]f64, up: f64) scraps_shape.Spot(@TypeOf(pen)) {
    return .{ .pen = pen, .at = .{
        number.half_even(at[0]),
        number.half_even(at[1] + 1) - number.half_even(up),
    } };
}

// px a frame, as the strips' ball leaves its tail
const ball_speed = 10;
const balls = [3]iron_px.Ball{ iron_px.of(3.1), iron_px.of(3.6), iron_px.of(4.1) };

const tails = [3][4]Color{
    .{ .snow, .snow, .sky, .blue },
    .{ .snow, .sand, .sand, .sky },
    .{ .snow, .sand, .orange, .red },
};

/// the iron itself with the torn air behind it: 20, 27, 34 px once it is that far out
pub fn ball(pen: anytype, at: [2]f64, up: f64, look: [2]f64, level: u2, age: u32) void {
    const now = cyborg_ink.float(age + 1);
    const radius = 2.6 + 0.5 * cyborg_ink.float(level);
    const long = @min(now * ball_speed, 13 + 7 * cyborg_ink.float(level));
    const share = 1 / long;
    const spot = spot_of(pen, at, up);
    var scratch: Scratch = undefined;
    const apart = spot.apart(&scratch, 40);
    for (0..number.count_of(long)) |i| {
        const back = cyborg_ink.float(i);
        const far = back * share;
        const lump = soft.at(back * 0.6, now * 1.5, 4);
        const body = radius * number.power(0.8, 1 - far) * (0.7 + 0.6 * lump);
        const thinner = 1 / @max(1, body);
        var across: f64 = -4;
        while (across <= 4) : (across += 1) {
            if (@abs(across) > body) continue;
            if (soft.at(back * 0.5 + now, across, 7) <= far * 0.75) continue;
            const shade: usize = @intFromFloat(far * 3 + @abs(across) * thinner);
            apart.put(
                -back * look[0] - across * look[1],
                -back * look[1] + across * @abs(look[0]),
                tails[level - 1][@min(3, shade)],
            );
        }
    }
    spot.edged(&scratch, .ink);
    iron_px.ball(pen, spot.at, &balls[level - 1]);
}

/// two balls on links that turn flat over the grass, two torn arcs behind them
pub fn chain(pen: anytype, at: [2]f64, up: f64, level: u2, age: u32) void {
    const radius = 8 + cyborg_ink.float(level);
    const now = cyborg_ink.float(age + 1) * 1.15;
    const spot = spot_of(pen, at, up);
    var scratch: Scratch = undefined;
    const air = spot.apart(&scratch, 14);
    const arc = [_]Color{ .snow, .snow, .sky, .sky, .blue };
    for ([_]f64{ 0, std.math.pi }) |half| for (0..15) |i| {
        const aim = now + half - cyborg_ink.float(i) * 0.13;
        const fresh = 1 - cyborg_ink.float(i) / 15;
        const x = trig.cos(aim);
        const y = trig.sin(aim) * 0.5;
        for (0..number.count_of(3 * fresh) + 1) |j| {
            const inner = cyborg_ink.float(j);
            const shade: usize = @intFromFloat((1 - fresh) * 4 + inner * 0.5);
            air.put(x * (radius - inner), y * (radius - inner), arc[@min(4, shade)]);
        }
    };
    spot.edged(&scratch, .ink);

    const links = spot.apart(&scratch, 16);
    const end = [2]f64{ trig.cos(now) * radius, trig.sin(now) * radius * 0.5 };
    const middle = [2]f64{ number.half_even(end[0]), number.half_even(end[1]) };
    for (0..15) |i| {
        const far = 1 - cyborg_ink.float(i) / 7;
        const x = number.half_even(end[0] * far);
        const y = number.half_even(end[1] * far);
        // a link under a ball has no ink of its own
        if (@abs(@abs(x) - @abs(middle[0])) + @abs(@abs(y) - @abs(middle[1])) <= 3) continue;
        links.put(x, y, if (i / 2 % 2 == 0) .sky else .blue);
    }
    spot.in_light(&.{}).edged(&scratch, .ink);
    for ([2]f64{ 1, -1 }) |side| iron_px.ball(pen, .{
        spot.at[0] + middle[0] * side,
        spot.at[1] + middle[1] * side,
    }, &iron_px.small);
}

/// a red hot shard 6 to 10 px long; `drifts` px aside a px ahead, across the look
pub fn grape(pen: anytype, at: [2]f64, up: f64, look: [2]f64, drifts: f64, seed: u32) void {
    const ramp = [_]Color{ .snow, .sand, .orange, .red, .red };
    var rolls: number.Rolls = .init(seed);
    const long: usize = @intCast(rolls.whole(6, 10));
    const spot = spot_of(pen, at, up);
    var scratch: Scratch = undefined;
    const apart = spot.apart(&scratch, 14);
    // red at its tail: a step down the ramp each fifth of it
    var cooled: usize = 0;
    for (0..long) |i| {
        while ((cooled + 1) * long <= i * ramp.len) cooled += 1;
        const back = cyborg_ink.float(i);
        const thick: usize = if (i * 5 < long * 3) 2 else 1;
        for (0..thick) |j| {
            const across = number.half_even(-back * drifts) + cyborg_ink.float(j);
            apart.put(
                -back * look[0] - across * look[1],
                -back * look[1] + across * @abs(look[0]),
                ramp[cooled],
            );
        }
    }
    spot.edged(&scratch, .ink);
}

/// a chain's whole way: where it left the mouth, how many frames it flew
pub const Flight = struct { from: [2]f64, look: [2]f64, frames: u32, speed: f64 = 6.5 };

/// frames the grass a chain mowed is seen after its last one
pub const turf_life = 33;

/// the grass the chain throws up under it all along its way; `age` since its first frame
pub fn turf(pen: anytype, flight: Flight, age: u32, seed: u32, which: crumbs.Which) void {
    const leaves: crumbs.Throw = .{
        .kind = .turf,
        .count = 2,
        .power = 1.8,
        .lift = 1.6,
        .life = 16,
        .rest = 14,
    };
    var frame = age -| turf_life;
    while (frame < flight.frames and frame <= age) : (frame += 1) {
        const far = flight.speed * cyborg_ink.float(frame + 1);
        crumbs.draw(pen, .{
            flight.from[0] + flight.look[0] * far,
            flight.from[1] + flight.look[1] * far,
        }, leaves, which, age - frame, crumbs.part_seed(seed, frame));
    }
}

pub const dirt_life = 25;

/// the earth a shard of grape throws up where it ends
pub fn dirt(pen: anytype, at: [2]f64, age: u32, seed: u32, which: crumbs.Which) void {
    crumbs.draw(pen, at, .{
        .kind = .dirt,
        .count = 2,
        .power = 1,
        .lift = 1.6,
        .life = 14,
        .rest = 8,
    }, which, age, seed);
}

const both = [_]crumbs.Which{ .flying, .lying };

test "shots: ball, chain and shard keep the px compared with the strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    const at: [2]f64 = .{ 60.4, 70.7 };
    for (0..12 + turf_life) |n| {
        const age: u32 = @intCast(n);
        for (1..4) |l| {
            ball(pen, at, 7.4, .{ 1, 0 }, @intCast(l), age);
            chain(pen, at, 5, @intCast(l), age);
        }
        grape(pen, at, 7.4, .{ 1, 0 }, 0.09 * (@as(f64, @floatFromInt(n % 7)) - 3), age);
        for (both) |which| {
            turf(pen, .{ .from = at, .look = .{ 1, 0 }, .frames = 12 }, age, 9, which);
            dirt(pen, at, age, 9, which);
        }
    }
    try std.testing.expectEqual(@as(u64, 3827917604561613142), sum);
}

test "shots: the last grass of a chain and the earth of a shard are gone at their time" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    const flight: Flight = .{ .from = .{ 60, 70 }, .look = .{ 0, 1 }, .frames = 12 };
    for (0..200) |seed| for (both) |which| {
        turf(pen, flight, flight.frames - 1 + turf_life, @intCast(seed), which);
        dirt(pen, flight.from, dirt_life, @intCast(seed), which);
    };
    try std.testing.expectEqual(0, sum);
}
