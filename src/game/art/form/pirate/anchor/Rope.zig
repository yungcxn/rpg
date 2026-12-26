//! how the anchor's chain hangs: between his hand and the ring, on the grass where it is long

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Turn = @import("forged/Turn.zig");
const Rope = @This();

const parts = 10;
const gravity = 0.6;
const rounds = 22;
// past this share of its length it is drawn straight
const taut = 0.96;

/// its ends: x, y on the ground, how high over it
from: [3]f64,
to: [3]f64,
/// px of it there are
long: f64,
/// how far it swings to and fro, a blow or a jerk sets it: 4, 5
hum: f64 = 0,
// x and how high, from his hand on
points: [parts + 1][2]f64,
last: [parts + 1][2]f64,
odd: bool = false,

pub fn init(from: [3]f64, to: [3]f64, long: f64) Rope {
    var rope: Rope = undefined;
    rope.long = long;
    rope.hang(from, to);
    rope.last = rope.points;
    return rope;
}

/// a straight line between its ends, at rest: all of it a drawing asks for
pub fn hang(rope: *Rope, from: [3]f64, to: [3]f64) void {
    rope.from = from;
    rope.to = to;
    rope.hum = 0;
    rope.odd = false;
    for (&rope.points, shares) |*point, share| {
        point.* = .{ number.mix(from[0], to[0], share), number.mix(from[2], to[2], share) };
    }
}

const shares = shares: {
    var out: [parts + 1]f64 = undefined;
    for (&out, 0..) |*share, i| share.* = @as(f64, @floatFromInt(i)) / parts;
    break :shares out;
};

/// a strip frame on, its ends where they are now
pub fn step(rope: *Rope, from: [3]f64, to: [3]f64) void {
    rope.from = from;
    rope.to = to;
    rope.odd = !rope.odd;
    for (&rope.points, &rope.last) |*point, *last| {
        const moved: [2]f64 = .{ (point[0] - last[0]) * 0.9, (point[1] - last[1]) * 0.9 };
        last.* = point.*;
        // on the ground it drags
        point[0] += moved[0] * @as(f64, if (point[1] <= 0.3) 0.4 else 1);
        point[1] += moved[1] - gravity;
    }
    const across = to[0] - from[0];
    const rises = to[2] - from[2];
    const down = (to[1] - from[1]) * Turn.flat;
    const long = @max(1, rope.long);
    const far = across * across + rises * rises + down * down;
    if (far > (taut * long) * (taut * long)) {
        for (&rope.points, &rope.last, shares) |*point, *last, share| {
            point[0] = number.mix(point[0], from[0] + across * share, 0.75);
            point[1] = number.mix(point[1], from[2] + rises * share, 0.75);
            last.* = point.*;
        }
    }
    for (0..rounds) |_| rope.pull(long * (1.0 / @as(f64, parts)));
    rope.points[0] = .{ from[0], from[2] };
    rope.points[parts] = .{ to[0], to[2] };
    rope.hum *= 0.84;
}

// no part longer than `most`
fn pull(rope: *Rope, most: f64) void {
    rope.points[0] = .{ rope.from[0], rope.from[2] };
    rope.points[parts] = .{ rope.to[0], rope.to[2] };
    for (rope.points[0..parts], rope.points[1..]) |*a, *b| {
        const across = b[0] - a[0];
        const rises = b[1] - a[1];
        const far = across * across + rises * rises;
        if (far <= most * most) continue;
        const share = (1 - most / @sqrt(far)) * 0.5;
        a[0] += across * share;
        a[1] += rises * share;
        b[0] -= across * share;
        b[1] -= rises * share;
    }
    for (&rope.points) |*point| point[1] = @max(point[1], 0);
}

/// a place on it as it is seen: px on the world, the way it runs there; `line`: where on the
/// field it lies
pub const Link = struct { at: [2]f64, way: [2]f64, line: f64 };
pub const most_links = 64;

/// places at even steps along it, from his hand on
pub fn way(rope: *const Rope, gap: f64, out: *[most_links]Link) []const Link {
    var seen: [parts + 1][2]f64 = undefined;
    const swings = if (rope.odd) rope.hum else -rope.hum;
    for (&seen, &rope.points, shares, bows) |*place, point, share, bow| {
        const line = number.mix(rope.from[1], rope.to[1], share);
        place.* = .{ point[0], line - point[1] + bow * swings };
    }
    var n: usize = 0;
    var at = gap / 2;
    for (seen[0..parts], seen[1..]) |a, b| {
        const across = b[0] - a[0];
        const down = b[1] - a[1];
        const far = trig.hypot(across, down);
        const per = if (far > 0) 1 / far else 0;
        const along: [2]f64 = if (far > 0) .{ across * per, down * per } else .{ 1, 0 };
        while (at < far and n < out.len) : (at += gap) {
            const place = [2]f64{ a[0] + along[0] * at, a[1] + along[1] * at };
            out[n] = .{ .at = place, .way = along, .line = 0 };
            n += 1;
        }
        at -= far;
    }
    const last = 1 / @as(f64, @floatFromInt(@max(2, n) - 1));
    for (out[0..n], 0..) |*link, i| {
        const share = @as(f64, @floatFromInt(i)) * last;
        const under: f64 = if (i > 1) 3 else 0;
        link.line = number.half_even(number.mix(rope.from[1], rope.to[1], share)) - under;
    }
    return out[0..n];
}

const bows = bows: {
    var out: [parts + 1]f64 = undefined;
    for (&out, shares) |*bow, share| bow.* = @sin(share * std.math.pi);
    break :bows out;
};

/// the grass under it where it hangs low or lies
pub fn shade(rope: *const Rope, on: anytype) void {
    const pen = cyborg_ink.in_light(on, &.{});
    for (rope.points[1..parts], shares[1..parts]) |point, share| {
        if (point[1] >= 9) continue;
        const y = number.half_even(number.mix(rope.from[1], rope.to[1], share)) + 1;
        const x = number.half_even(point[0]);
        for (0..5) |i| pen.put(x + @as(f64, @floatFromInt(i)) - 2, y, .green);
    }
}

test "rope: long it lies on the grass, short it is a line, no link of it apart from the next" {
    const t = std.testing;
    var rope: Rope = .init(.{ 0, 50, 12 }, .{ 40, 50, 2 }, 60);
    var links: [most_links]Link = undefined;
    for (0..60) |_| rope.step(.{ 0, 50, 12 }, .{ 40, 50, 2 });
    try t.expect(rope.points[parts / 2][1] < 0.7);
    for ([_]f64{ 60, 41 }) |long| {
        rope.long = long;
        for (0..40) |_| rope.step(.{ 0, 50, 12 }, .{ 40, 50, 2 });
        const all = rope.way(3.9, &links);
        try t.expect(all.len > 8 and all.len < 20);
        for (all[0 .. all.len - 1], all[1..]) |a, b| {
            const far = std.math.hypot(b.at[0] - a.at[0], b.at[1] - a.at[1]);
            try t.expect(far < 3.91);
        }
    }
    // from hand to ring in a line
    for (rope.points, shares) |point, share|
        try t.expectApproxEqAbs(12 - 10 * share, point[1], 0.4);
}
