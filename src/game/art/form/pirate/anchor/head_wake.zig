//! the way of the anchor's head: a rusty hook, a wet broad arm, a black wave

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const soft = @import("../gun/piece/soft.zig");
const discs = @import("forged/discs.zig");
const Turn = @import("forged/Turn.zig");
const Color = palette.Color;

/// where it was in a strip frame: its ring (x, y on the ground, how high), how it lay
pub const Way = struct {
    ring: [3]f64,
    turn: Turn,
    /// his hand, when it hangs `Sweep.chain` px from it: it runs round that, not straight
    hand: ?[3]f64 = null,
};

/// how many of the last ways are looked at, two at least
pub const ways = 3;

pub const Sweep = struct {
    level: u2,
    /// oldest first
    ways: []const Way,
    chain: f64 = 0,
    left: bool = false,
    /// its ways lie on the screen (Turn.seen, ring and hand no height): no ground cuts it there,
    /// each hangs as far from its hand as it does, and `chain` counts no more
    seen: bool = false,
};

const wides = [3]f64{ 0.24, 0.4, 0.62 };
const most_steps = 256;
// places from its rim in
const lanes = 40;
const rim = 1.12;

// the ring as it is seen, and the px a shank's length goes from it, on the screen and up
const Step = struct { at: [2]f64, along: [2]f64, up: f64, rises: f64, torn: f64 };

/// nearer than he is where sin(yaw) is over -.1, else behind him; it is gone with the blow
pub fn draw(pen: anytype, sweep: Sweep) void {
    var kept: [ways]Way = undefined;
    const last = kept[0..@min(ways, sweep.ways.len)];
    const newest = sweep.ways[sweep.ways.len - last.len ..];
    // one by one: of a length not known here it is a call
    inline for (0..ways) |i| if (i < last.len) {
        kept[i] = newest[i];
    };
    if (last.len < 2) return;
    // its angle on the screen jumps at 180: from way to way it goes the short way round
    if (sweep.seen) for (last[0 .. last.len - 1], last[1..]) |*before, *way| {
        const turned = way.turn.pitch - before.turn.pitch;
        way.turn.pitch -= 360 * @round(turned * (1.0 / 360.0));
    };
    const long = discs.measures[sweep.level - 1].long;
    var steps: [most_steps]Step = undefined;
    var now = steps_of(last[last.len - 2], last[last.len - 1]);
    // the newest piece may be half a strip frame's: the others keep their steps
    if (sweep.seen) for (last[0 .. last.len - 1], last[1..]) |from, to| {
        now = @max(now, steps_of(from, to));
    };
    const pieces = last.len - 1;
    // no divide by a count
    comptime std.debug.assert(ways == 3);
    const room: usize = if (pieces == 1) most_steps else most_steps / 2;
    const each = @min(room, now);
    const count = each * pieces;
    const per_each = 1 / cyborg_ink.float(each);
    const per_count = 1 / cyborg_ink.float(count);
    const tears: f64 = if (sweep.level == 3) 0.16 else 0.06;
    var low: [2]f64 = @splat(std.math.inf(f64));
    var high: [2]f64 = @splat(-std.math.inf(f64));
    for (0..pieces) |from| for (0..each) |part| {
        const i = from * each + part;
        const step = &steps[i];
        const share = cyborg_ink.float(part) * per_each;
        step.* = step_at(sweep, last[from], last[from + 1], share, long);
        step.torn = (soft.at(cyborg_ink.float(i + 1) * 0.9, 0, 7) - 0.5) * tears;
        for ([2]f64{ 0.4, 1.4 }) |u| for (&low, &high, step.at, step.along) |*a, *b, at, along| {
            a.* = @min(a.*, at + along * u);
            b.* = @max(b.*, at + along * u);
        };
    };
    var weave: Weave = undefined;
    weave.begin(low, high);
    for (steps[0..count], 1..) |*step, n| {
        const w = cyborg_ink.float(n) * per_count;
        const wide = 0.05 + wides[sweep.level - 1] * number.power(0.8, w);
        for (0..lanes) |q| {
            const v = cyborg_ink.float(q) * (1.0 / @as(f64, lanes - 1));
            const u = rim + step.torn * w - v * wide;
            if (step.up + step.rises * u <= -1) continue;
            const x = number.half_even(step.at[0] + step.along[0] * u);
            const y = number.half_even(step.at[1] + step.along[1] * u);
            if (w < 0.45) {
                const column: i32 = @intFromFloat(@floor(x * 0.5));
                const row: i32 = @intFromFloat(@floor(y * 0.5));
                if (number.noise(column, row, 5) > w * 2.2 + 0.15) continue;
            }
            weave.put(x, y, tone(sweep.level, v, w, n, q), false);
        }
    }
    if (sweep.level == 3) for (steps[0..count], 1..) |*step, n| {
        if (n % 4 != 0 or cyborg_ink.float(n) * per_count <= 0.4) continue;
        const u = 1.2 + step.torn * 2;
        if (step.up + step.rises * u <= 0) continue;
        const x = number.half_even(step.at[0] + step.along[0] * u);
        const y = number.half_even(step.at[1] + step.along[1] * u);
        for ([_][2]f64{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 }, .{ 1, 1 }, .{ -1, 1 } }) |by|
            weave.put_under(x + by[0], y + by[1], .snow);
    };
    const light = cyborg_ink.in_light(pen, &.{});
    weave.lay(light, light, .ink, Weave.no_floor);
}

fn steps_of(a: Way, b: Way) usize {
    const turned = @abs(b.turn.yaw - a.turn.yaw) + @abs(b.turn.pitch - a.turn.pitch);
    const went = @abs(b.ring[0] - a.ring[0]) + @abs(b.ring[2] - a.ring[2]);
    return @max(9, number.count_of(turned) * 7 / 8 + number.count_of(went));
}

fn step_at(sweep: Sweep, a: Way, b: Way, share: f64, long: f64) Step {
    const mirror: f64 = if (sweep.left) -1 else 1;
    const along = Turn.between(a.turn, b.turn, share).spread().along;
    const way = [3]f64{ along[0] * mirror, along[1] * Turn.flat, along[2] };
    if (sweep.seen) return seen_at(a, b, share, .{ way[0] * long, (way[1] - way[2]) * long });
    var ring = mixed(a.ring, b.ring, share);
    if (a.hand != null and b.hand != null) {
        ring = mixed(a.hand.?, b.hand.?, share);
        for (&ring, way) |*place, go| place.* += go * (sweep.chain + 3);
        ring[2] = @max(1, ring[2]);
    }
    return .{
        .at = .{ ring[0], ring[1] - ring[2] },
        .along = .{ way[0] * long, (way[1] - way[2]) * long },
        .up = ring[2],
        .rises = way[2] * long,
        .torn = 0,
    };
}

// round his hand on the screen: at either way its ring is where it was
fn seen_at(a: Way, b: Way, share: f64, along: [2]f64) Step {
    const ring = mixed(a.ring, b.ring, share);
    var at: [2]f64 = .{ ring[0], ring[1] };
    if (a.hand != null and b.hand != null) {
        const hand = mixed(a.hand.?, b.hand.?, share);
        const from = hung(a);
        const to = hung(b);
        const off = [2]f64{ number.mix(from[0], to[0], share), number.mix(from[1], to[1], share) };
        const pitch = number.mix(a.turn.pitch, b.turn.pitch, share);
        at = turned_by(off, -pitch);
        for (&at, hand[0..2]) |*place, from_hand| place.* += from_hand;
    }
    return .{ .at = at, .along = along, .up = 1, .rises = 0, .torn = 0 };
}

// its ring from his hand: how far along its shank, how far beside it
fn hung(way: Way) [2]f64 {
    const hand = way.hand.?;
    return turned_by(.{ way.ring[0] - hand[0], way.ring[1] - hand[1] }, way.turn.pitch);
}

fn turned_by(at: [2]f64, degrees: f64) [2]f64 {
    const angle = std.math.degreesToRadians(degrees);
    const cos = trig.cos(angle);
    const sin = trig.sin(angle);
    return .{ at[0] * cos - at[1] * sin, at[0] * sin + at[1] * cos };
}

fn mixed(a: [3]f64, b: [3]f64, share: f64) [3]f64 {
    var out: [3]f64 = undefined;
    for (&out, a, b) |*to, from, end| to.* = number.mix(from, end, share);
    return out;
}

// `v` 0 at its rim to 1, `w` 0 old to 1 now
fn tone(level: u2, v: f64, w: f64, n: usize, q: usize) Color {
    switch (level) {
        1 => {
            if (w > 0.55 and v < 0.5) return .sand;
            return if (w > 0.3) .orange else .rust;
        },
        2 => {
            if (w > 0.5 and v < 0.22) return .snow;
            if (w > 0.3 and v < 0.55) return .sky;
            if (v > 0.85 or w < 0.25) return .navy;
            const stripe: u32 = @intFromFloat(v * 9 + cyborg_ink.float(n) * 0.08);
            return if (stripe % 2 == 1) .green else .sky;
        },
        else => {
            if (v < 0.1 + 0.16 * w and w > 0.2) return .snow;
            if (v < 0.34 and w > 0.3) return .sky;
            if (v < 0.55 or w < 0.3) return .blue;
            return if ((n + q) % 13 > 1) .navy else .blue;
        },
    }
}

test "swept: it keeps the px compared with the picked strips' own, one way alone is none" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for (0..12) |i| {
        var last: [ways]Way = undefined;
        for (&last, 0..) |*way, j| way.* = .{
            .ring = .{ cyborg_ink.float(j) * 6, 60, 20 },
            .turn = .{ .yaw = cyborg_ink.float(i * 30 + j * 25), .pitch = 4 },
            .hand = if (i % 2 == 0) .{ 0, 60, 12 } else null,
        };
        const sweep: Sweep = .{
            .level = @intCast(level),
            .ways = &last,
            .chain = 9,
            .left = i % 3 == 0,
        };
        draw(pen, sweep);
        const so_far = sum;
        var one = sweep;
        one.ways = last[0..1];
        draw(pen, one);
        try t.expectEqual(so_far, sum);
    };
    try t.expectEqual(@as(u64, 17787014780037475955), sum);
}

test "swept: seen on the screen it ends at the crown and goes round as far as the iron, no more" {
    const t = std.testing;
    const long = discs.measures[2].long;
    // over the jump at 180, both ways round
    for ([_][2]f64{ .{ -170, 160 }, .{ 170, -160 }, .{ -20, 15 } }) |angles| {
        var last: [2]Way = undefined;
        for (&last, angles, [_]f64{ 1, 0.9 }) |*way, degrees, shows| {
            const angle = std.math.degreesToRadians(degrees);
            way.* = .{
                .ring = .{ 100 + 12 * trig.cos(angle), 80 + 12 * trig.sin(angle), 0 },
                .turn = .seen(degrees, shows),
                .hand = .{ 100, 80, 0 },
            };
        }
        const Far = struct {
            crown: [2]f64,
            middle: f64,
            nearest: *f64,
            widest: *f64,
            pub fn put(far: @This(), x: f64, y: f64, _: Color) void {
                far.nearest.* = @min(far.nearest.*, trig.hypot(x - far.crown[0], y - far.crown[1]));
                const angle = std.math.radiansToDegrees(std.math.atan2(y - 80, x - 100));
                const off = angle - far.middle;
                far.widest.* = @max(far.widest.*, @abs(off - 360 * @round(off / 360)));
            }
        };
        const end = std.math.degreesToRadians(angles[1]);
        const reach = 12 + long * 0.9;
        var nearest: f64 = 99;
        var widest: f64 = 0;
        const turned = angles[1] - angles[0];
        const short = turned - 360 * @round(turned / 360);
        draw(Far{
            .crown = .{ 100 + reach * trig.cos(end), 80 + reach * trig.sin(end) },
            .middle = angles[0] + short / 2,
            .nearest = &nearest,
            .widest = &widest,
        }, .{ .level = 3, .ways = &last, .seen = true });
        try t.expect(nearest < 1.5);
        try t.expect(widest < @abs(short) / 2 + 9);
    }
}
