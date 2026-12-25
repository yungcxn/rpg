//! the cable car there and back: where its cabin hangs, how low the weights, by the tick

const std = @import("std");

const CableCar = @This();

/// where the upper cable hangs, and px of cable up to here
pub const Hang = struct { x: i32, y: i32, key: i32, way: f32 };

/// an end's shaft: the middle of its front edge, and the row what stands there is sorted by
pub const End = struct { x: i32, y: i32, key: i32 };

/// from the high end to the beach
hangs: []const Hang,
ends: [2]End,
/// px of cable where the cabin stands at each end
stops: [2]f32,

/// a cable sags one px in so many
pub const sag_way = 17;
/// px of cable that sink the weight as deep as it goes
const weight_drop = 23;

pub const rest_ticks = 40 * 60;
// it gathers speed over these, then a px a tick
const ramp_ticks = 90;

const journey_px = 7.85;
pub const wheel_looks = 4;

const Cabin = struct { x: i32, cable: i32, key: i32 };

/// px of cable between the two stops
pub fn long(car: CableCar) f32 {
    return @floor(car.stops[1] - car.stops[0]);
}

/// px it is away from the high end. a new game finds it at the beach
pub fn away(car: CableCar, tick: u32) f32 {
    const travel: u32 = @as(u32, @intFromFloat(car.long())) + ramp_ticks;
    const now = tick % (2 * (rest_ticks + travel));
    const leg = now % (rest_ticks + travel);
    const gone = car.gone_after(leg -| rest_ticks, travel);
    return if (now < rest_ticks + travel) car.long() - gone else gone;
}

fn gone_after(car: CableCar, ticks: u32, travel: u32) f32 {
    const t: f32 = @floatFromInt(ticks);
    const left: f32 = @floatFromInt(travel - ticks);
    if (ticks < ramp_ticks) return @floor(t * t / (2 * ramp_ticks));
    if (travel - ticks < ramp_ticks) return @ceil(car.long() - left * left / (2 * ramp_ticks));
    return t - ramp_ticks / 2;
}

/// a journey: which way along the cable, the ticks since it left and those it takes
pub const Leg = struct { heads: f32, since: f32, travel: f32 };

/// the one under way, or the one it rests from
pub fn leg_at(car: CableCar, tick: u32) Leg {
    const travel: u32 = @as(u32, @intFromFloat(car.long())) + ramp_ticks;
    const now = tick % (2 * (rest_ticks + travel));
    const into = now % (rest_ticks + travel);
    const is_up = (now < rest_ticks + travel) == (into >= rest_ticks);
    return .{
        .heads = if (is_up) -1 else 1,
        .since = @floatFromInt(if (into >= rest_ticks) into - rest_ticks else travel + into),
        .travel = @floatFromInt(travel),
    };
}

/// ticks after it left until so many px of cable are behind it
pub fn ticks_to(car: CableCar, px: f32) f32 {
    const left = car.long() - px;
    const ramp_px = ramp_ticks / 2;
    if (px < ramp_px) return @sqrt(2 * ramp_ticks * @max(0, px));
    if (left < ramp_px) return car.long() + ramp_ticks - @sqrt(2 * ramp_ticks * @max(0, left));
    return px + ramp_px;
}

/// px a tick it goes down the way to the beach, less than 0 up it
pub fn pace(car: CableCar, tick: u32) f32 {
    const travel: u32 = @as(u32, @intFromFloat(car.long())) + ramp_ticks;
    const now = tick % (2 * (rest_ticks + travel));
    const leg = now % (rest_ticks + travel);
    if (leg < rest_ticks) return 0;
    const ticks: f32 = @floatFromInt(@min(leg - rest_ticks, travel - (leg - rest_ticks)));
    const fast = @min(1, ticks / ramp_ticks);
    return if (now < rest_ticks + travel) -fast else fast;
}

pub fn cabin(car: CableCar, gone: f32) Cabin {
    const way = car.stops[0] + gone;
    const after = std.sort.partitionPoint(Hang, car.hangs, way, is_before);
    const to = car.hangs[std.math.clamp(after, 1, car.hangs.len - 1)];
    const from = car.hangs[std.math.clamp(after, 1, car.hangs.len - 1) - 1];
    const part = (way - from.way) / (to.way - from.way);
    const sag = 4 * (to.way - from.way) / sag_way * part * (1 - part);
    return .{
        .x = @round(between(from.x, to.x, part)),
        .cable = @round(between(from.y, to.y, part) + sag),
        .key = @max(from.key, to.key),
    };
}

fn is_before(way: f32, hang: Hang) bool {
    return hang.way < way;
}

fn between(from: i32, to: i32, part: f32) f32 {
    const a: f32 = @floatFromInt(from);
    return a + (@as(f32, @floatFromInt(to)) - a) * part;
}

/// px each end's weight hangs lower than over its shaft: the cabin near it lets it down
pub fn drops(car: CableCar, gone: f32) [2]i32 {
    return .{
        @intFromFloat(@max(0, weight_drop - gone)),
        @intFromFloat(@max(0, weight_drop - (car.long() - gone))),
    };
}

/// which drawing of the wheel, a third of a turn in all of them
pub fn wheel(gone: f32) usize {
    return @as(usize, @intFromFloat(gone / journey_px)) % wheel_looks;
}

const testing = std.testing;

const short: CableCar = .{
    .hangs = &.{
        .{ .x = 0, .y = 0, .key = 10, .way = 0 },
        .{ .x = 300, .y = 400, .key = 500, .way = 500 },
        .{ .x = 300, .y = 1000, .key = 1100, .way = 1100 },
    },
    .ends = .{ .{ .x = 0, .y = 120, .key = 10 }, .{ .x = 300, .y = 1120, .key = 1100 } },
    .stops = .{ 100, 1000 },
};

test "it waits at the beach, goes up, waits, comes back; never more than a px a tick" {
    const travel = 900 + ramp_ticks;
    const round = 2 * (rest_ticks + travel);
    try testing.expectEqual(900, short.away(0));
    try testing.expectEqual(900, short.away(rest_ticks));
    try testing.expectEqual(0, short.away(rest_ticks + travel));
    try testing.expectEqual(0, short.away(2 * rest_ticks + travel));
    try testing.expectEqual(900, short.away(round));
    var last = short.away(0);
    for (1..round + 1) |tick| {
        const now = short.away(@intCast(tick));
        try testing.expect(@abs(now - last) <= 1);
        const was = short.cabin(last);
        const at = short.cabin(now);
        try testing.expect(@abs(at.x - was.x) <= 1 and @abs(at.cable - was.cable) <= 2);
        last = now;
    }
}

test "a journey's ticks lead back to the px it has gone" {
    for ([_]u32{ rest_ticks + 30, rest_ticks + 400, rest_ticks + 960 }) |tick| {
        const leg = short.leg_at(tick);
        try testing.expectEqual(-1, leg.heads);
        try testing.expectApproxEqAbs(leg.since, short.ticks_to(900 - short.away(tick)), 12);
    }
    const rests = short.leg_at(5);
    try testing.expectEqual(1, rests.heads);
    try testing.expectEqual(rests.travel + 5, rests.since);
}

test "the weight is down where the cabin stands and up as it leaves" {
    try testing.expectEqual([2]i32{ weight_drop, 0 }, short.drops(0));
    try testing.expectEqual([2]i32{ 0, weight_drop }, short.drops(900));
    try testing.expectEqual([2]i32{ 0, 0 }, short.drops(450));
    try testing.expectEqual([2]i32{ 13, 0 }, short.drops(10));
}
