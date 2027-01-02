//! Fallow by rule: a scythe tied with straw, one hemlock grows on, a black one held by bone

// ported from agent/workfiles/art/weapons/fallow.py Scythe, the look the user picked: its head is
// a place from his ground point and two ways, as the camera sees it; drawn round that point

const std = @import("std");
const Color = @import("palette").Color;
const trig = @import("engine:trig.zig");
const quick = @import("engine:quick.zig");
const grain = @import("../base/grain.zig").at;
const Cutout = @import("Cutout.zig");

/// how much of the ground's depth the camera leaves
pub const depth = 0.55;
/// by level: his feet to its head, the blade's length, how far its point hooks in
pub const pole = [3]f64{ 22, 26, 30 };
pub const long = [3]f64{ 17, 22, 29 };
pub const deep = [3]f64{ 6, 9, 13 };
const butt = [3]f64{ 3, 6, 7 };

/// where its head is and how it is turned; degrees on the screen: 0 right, 90 down
pub const Place = struct {
    degrees: f64,
    far: f64,
    /// 1: the edge runs on the way the degrees grow
    way: f64 = 1,
    /// px over the grass it lies along, null: held up, round his hand
    up: ?f64 = 2,

    pub fn flat(degrees: f64, far: f64, way: f64, up: f64) Place {
        return .{ .degrees = degrees, .far = far, .way = way, .up = up };
    }

    pub fn aloft(degrees: f64, far: f64, way: f64) Place {
        return .{ .degrees = degrees, .far = far, .way = way, .up = null };
    }

    pub fn seen(place: Place, hand: [2]f64) Head {
        const angle = std.math.degreesToRadians(place.degrees);
        const u = trig.cos(angle);
        const v = trig.sin(angle);
        const along = [2]f64{ -place.way * v, place.way * u };
        if (place.up) |up| return .{
            .at = .{ u * place.far, v * place.far * depth - up },
            .along = .{ along[0], along[1] * depth },
            .edge = .{ -u, -v * depth },
        };
        return .{
            .at = .{ hand[0] + u * place.far, hand[1] + v * place.far },
            .along = along,
            .edge = .{ -u, -v },
        };
    }

    /// its head on the way from one place to another: round him, or straight if it turns over
    pub fn between(from: Place, to: Place, share: f64, hand: [2]f64) Head {
        const same = (from.up == null) == (to.up == null) and from.way == to.way;
        if (!same) return Head.between(from.seen(hand), to.seen(hand), share);
        const up = if (from.up) |low| low + (to.up.? - low) * share else null;
        return (Place{
            .degrees = from.degrees + (to.degrees - from.degrees) * share,
            .far = from.far + (to.far - from.far) * share,
            .way = from.way,
            .up = up,
        }).seen(hand);
    }
};

/// as the camera sees it: px from his ground point, the way the blade points, its edge looks
pub const Head = struct {
    at: [2]f64,
    along: [2]f64,
    edge: [2]f64,

    fn between(from: Head, to: Head, share: f64) Head {
        var out: Head = undefined;
        inline for (.{ "at", "along", "edge" }) |name| {
            for (&@field(out, name), @field(from, name), @field(to, name)) |*v, a, b| {
                v.* = a + (b - a) * share;
            }
        }
        return out;
    }

    /// px `p` along the blade from its heel and `q` across to the edge
    pub fn point(head: Head, p: f64, q: f64) [2]f64 {
        return .{
            head.at[0] + head.along[0] * p + head.edge[0] * q,
            head.at[1] + head.along[1] * p + head.edge[1] * q,
        };
    }

    /// the blade's point
    pub fn tip(head: Head, level: u2) [2]f64 {
        return head.point(long[level], deep[level]);
    }
};

pub const Seen = struct {
    level: u2,
    head: Head,
    hand: [2]f64,
    /// film frames it lives: the straw sways, the drop swells
    beat: f64 = 0,
    /// px he goes a film frame: the straw's loose ends trail
    pace: f64 = 0,
    /// 0 to 1: how full the drop at the point of the green one hangs
    drop: f64 = 0,
};

pub noinline fn draw(cutout: *Cutout, seen: Seen) void {
    handle(cutout, seen);
    blade(cutout, seen.level, seen.head);
    if (seen.level == 0) loose_ends(cutout, seen);
    if (seen.level == 1 and seen.drop > 0) hanging(cutout, seen);
}

fn color_of(level: u2, p: f64, q: f64) Color {
    const l = long[level];
    if (p < -4 or p > l + 1) return .clear;
    const k: f64 = @max(0, p / l);
    const across = q - deep[level] * if (k > 0) quick.pow_wide(k, 1.9) else 0;
    const thick = ([3]f64{ 2.2, 2.6, 3.4 })[level];
    const thins = if (k > 0) quick.pow_wide(k, 2.2) else 0;
    const wide = if (p < 0) 2.2 else thick * (1 - thins) + 0.5;
    const whole: i32 = @intFromFloat(@trunc(p));
    return switch (level) {
        0 => straw_tied(p, across, wide),
        1 => hemlock(p, across, wide, whole, l),
        2 => blight(p, across, wide, whole, l),
        else => unreachable,
    };
}

fn noise(p: f64, q: f64, seed: i64) f64 {
    return grain(@intFromFloat(@trunc(p)), @intFromFloat(@trunc(q + 9)), seed);
}

fn straw_tied(p: f64, q: f64, wide: f64) Color {
    if (p < 0) {
        if (@abs(q) >= 2.6) return .clear;
        return if (@rem(@as(i32, @intFromFloat(@trunc(p + 9))), 2) != 0) .sand else .orange;
    }

    if (@abs(q) > wide) return .clear;
    if (q > wide - 1.1) return .snow;
    if (q > wide - 2.2) return .sand;
    return if (q < -wide + 1.2 or noise(p, q, 4) < 0.22) .rust else .orange;
}

fn hemlock(p: f64, q: f64, wide: f64, whole: i32, l: f64) Color {
    if (p < 0) return if (@abs(q) < 2.4) .green else .clear;
    const leafs = p > 3 and p < l * 0.8 and @rem(whole, 6) < 2;
    if (-wide - 1.6 < q and q < -wide + 0.4 and leafs) return .lime;
    if (@abs(q) > wide) return .clear;
    if (q > wide - 1.2) return .snow;
    if (q > wide - 2.6) return .lime;
    if (q < -wide + 1.1) return .navy;
    return if (noise(p, q, 6) > 0.16) .green else .rust;
}

fn blight(p: f64, q: f64, wide: f64, whole: i32, l: f64) Color {
    const tooth = 2.6 - (p - 5 * @floor(p / 5)) * 0.62;
    const toothed = p > 1 and p < l * 0.86;
    if (toothed and -wide - @max(0, tooth) < q and q <= -wide + 0.3) return .navy;
    if (p < 0) {
        if (@abs(q) >= 3) return .clear;
        return if (q < 0) .snow else .sky;
    }
    if (@abs(q) > wide) return .clear;
    const seventh = @rem(whole, 7);
    if (@abs(q + 0.5) < 1 and p > 4 and seventh <= 1 and p < l * 0.8) return .pink;
    if (q > wide - 1.2) return .snow;
    if (q > wide - 2.8) return .lime;
    if (q > -wide + 2.4 and (seventh == 6 or seventh == 2)) return .purple;
    return if (q < -wide + 2.6) .navy else .green;
}

// a blade seen on its edge is kept a little open, or nothing of it was left
const thinnest = 0.34;

fn blade(cutout: *Cutout, level: u2, head: Head) void {
    // turned in steps the picked clips turned in
    const along = [2]f64{ stepped(head.along[0]), stepped(head.along[1]) };
    var edge = [2]f64{ stepped(head.edge[0]), stepped(head.edge[1]) };
    var open = along[0] * edge[1] - along[1] * edge[0];
    if (@abs(open) < thinnest) {
        const side: f64 = if (open >= 0) 0.4 else -0.4;
        edge = .{ edge[0] - along[1] * side, edge[1] + along[0] * side };
        open = along[0] * edge[1] - along[1] * edge[0];
        if (@abs(open) <= 0.2) open = if (open >= 0) 0.2 else -0.2;
    }
    var steel: Cutout = undefined;
    steel.begin();
    const reach: i32 = @intFromFloat(long[level] + 6);
    var y = -reach;
    while (y <= reach) : (y += 1) {
        const down: f64 = @floatFromInt(y);
        var left: f64 = @floatFromInt(-reach);
        var right: f64 = @floatFromInt(reach);
        narrow(&left, &right, edge[1] / open, -down * edge[0] / open, -4, long[level] + 1);
        const across = [2]f64{ -along[1] / open, along[0] * down / open };
        narrow(&left, &right, across[0], across[1], -7, deep[level] + 6);
        var x = left;
        while (x <= right) : (x += 1) {
            const p = (x * edge[1] - down * edge[0]) / open;
            const q = (along[0] * down - along[1] * x) / open;
            const color = color_of(level, p, q);
            if (color != .clear) steel.set(.{ @intFromFloat(x), y }, color);
        }
    }
    steel.outline();
    cutout.lay_at(&steel, .{ Cutout.half_even(head.at[0]), Cutout.half_even(head.at[1]) });
}

fn stepped(v: f64) f64 {
    return @as(f64, @floatFromInt(Cutout.half_even(v * 24))) / 24;
}

// keeps of a row where slope * x + at lies between two bounds, a px more to be safe
fn narrow(left: *f64, right: *f64, slope: f64, at: f64, low: f64, high: f64) void {
    if (@abs(slope) < 1e-6) {
        if (at < low or at > high) right.* = left.* - 1;
        return;
    }
    const one = (low - at) / slope;
    const other = (high - at) / slope;
    left.* = @max(left.*, @floor(@min(one, other)) - 1);
    right.* = @min(right.*, @ceil(@max(one, other)) + 1);
}

// from the butt behind his hand to the head: ash wood, a green stalk, a black one in bone knuckles
fn handle(cutout: *Cutout, seen: Seen) void {
    const level = seen.level;
    const hand = seen.hand;
    const way = [2]f64{ seen.head.at[0] - hand[0], seen.head.at[1] - hand[1] };
    const apart = trig.hypot(way[0], way[1]);
    const far = if (apart == 0) 1 else apart;
    const u = way[0] / far;
    const v = way[1] / far;
    const behind = butt[level] * @min(1, far / 14);
    const bend = ([3]f64{ 1.1, 0.7, 1.4 })[level] * @min(1, far / 16);
    const steps = @round((far + behind) * 1.5);
    const beside: [2]i32 = if (@abs(v) > @abs(u)) .{ 1, 0 } else .{ 0, 1 };
    // what stands off it lies under it
    for ([2]bool{ true, false }) |knots| {
        var i: f64 = 0;
        while (i <= steps) : (i += 1) {
            const t = i / steps;
            const e = t * (far + behind) - behind;
            const off = trig.sin(t * std.math.tau) * bend;
            const at = [2]i32{
                Cutout.half_even(hand[0] + u * e - v * off),
                Cutout.half_even(hand[1] + v * e + u * off),
            };
            const whole: i32 = @intFromFloat(@trunc(e));
            if (knots) {
                knot(cutout, level, at, .{ u, v }, e, whole, far);
                continue;
            }
            const wood = wood_of(level, whole);
            cutout.set(at, wood[0]);
            cutout.set(.{ at[0] + beside[0], at[1] + beside[1] }, wood[1]);
        }
    }
    cutout.outline();
}

fn wood_of(level: u2, whole: i32) [2]Color {
    return switch (level) {
        0 => .{ if (@rem(whole, 7) != 0) .sand else .orange, .rust },
        1 => .{ if (@mod(whole, 6) <= 1) .lime else .green, .wine },
        2 => if (@rem(whole, 8) == 0) .{ .sky, .snow } else .{ .navy, .wine },
        else => unreachable,
    };
}

fn knot(
    cutout: *Cutout,
    level: u2,
    at: [2]i32,
    way: [2]f64,
    e: f64,
    whole: i32,
    far: f64,
) void {
    if (level == 2 and @rem(whole, 8) == 4 and e > 2 and e < far - 4) {
        cutout.set(aside(at, way, 2), .sky);
    }
    if (level == 1 and @rem(whole, 9) == 3 and e > 0 and e < far - 3) {
        const side: f64 = if (@rem(whole, 18) == 3) 1 else -1;
        for ([3]f64{ 1, 2, 3 }) |out| {
            const leaf = aside(at, way, out * side);
            cutout.set(.{ leaf[0], leaf[1] - @intFromBool(out > 2) }, .lime);
        }
    }
    if (@abs(e - far * 0.55) < 0.6 or @abs(e) < 0.6) for ([3]f64{ 1, 2, 3 }) |out| {
        cutout.set(aside(at, way, out), ([3]Color{ .rust, .wine, .snow })[level]);
    };
}

fn aside(at: [2]i32, way: [2]f64, out: f64) [2]i32 {
    return .{ at[0] + Cutout.half_even(-way[1] * out), at[1] + Cutout.half_even(way[0] * out) };
}

// the loose ends of the straw band swing late
fn loose_ends(cutout: *Cutout, seen: Seen) void {
    var ends: Cutout = undefined;
    ends.begin();
    const at = [2]i32{
        Cutout.half_even(seen.head.at[0]), Cutout.half_even(seen.head.at[1]),
    };
    for ([3]i32{ -2, 0, 2 }, 0..) |off, i| {
        const nth: f64 = @floatFromInt(i);
        for (0..8 + i % 2) |j| {
            const down: f64 = @floatFromInt(j);
            const sway = trig.sin(seen.beat * 0.22 + nth) * down * 0.3 - seen.pace * down * 0.16;
            ends.set(.{
                at[0] + off + Cutout.half_even(sway), at[1] - 1 + @as(i32, @intCast(j)),
            }, if (j > 4) .orange else .sand);
        }
    }
    ends.outline();
    cutout.lay(&ends);
}

// a drop swells at the point of the green one: a purple belly, one white px, an ink rim
fn hanging(cutout: *Cutout, seen: Seen) void {
    const point = seen.head.point(long[1], deep[1]);
    const at = [2]i32{ Cutout.half_even(point[0]), Cutout.half_even(point[1]) + 2 };
    var drop: Cutout = undefined;
    drop.begin();
    if (seen.drop > 0.5) drop.set(.{ at[0], at[1] - 2 }, .purple);
    drop.set(.{ at[0], at[1] - 1 }, .purple);
    drop.set(at, .snow);
    drop.set(.{ at[0] + 1, at[1] }, .purple);
    drop.set(.{ at[0], at[1] + 1 }, .purple);
    drop.set(.{ at[0] + 1, at[1] + 1 }, if (seen.drop > 0.8) .lime else .purple);
    drop.outline();
    cutout.lay(&drop);
}

test "fallow: its blade hooks in farther a level, its point stays within the cutout" {
    const t = std.testing;
    for (0..3) |level| {
        var degrees: f64 = -180;
        var most: u32 = 0;
        while (degrees < 180) : (degrees += 15) {
            const far = pole[level] + 4;
            const head = Place.flat(degrees, far, 1, 2).seen(.{ 0, -7 });
            var cutout: Cutout = undefined;
            cutout.begin();
            draw(&cutout, .{ .level = @intCast(level), .head = head, .hand = .{ 0, -7 } });
            var drawn: u32 = 0;
            for (cutout.from[0]..cutout.to[0]) |row| {
                for (cutout.px[row][cutout.from[1]..cutout.to[1]]) |px| {
                    drawn += @intFromBool(px != .clear);
                }
            }
            most = @max(most, drawn);
            try t.expect(drawn > 90);
            const tip = head.tip(@intCast(level));
            try t.expect(@abs(tip[0]) < Cutout.middle and @abs(tip[1]) < Cutout.middle);
        }
        try t.expect(most < 1000);
    }
}

test "fallow: its head goes round him in one way, straight where the wrist turns it over" {
    const t = std.testing;
    const hand = [2]f64{ 2, -7 };
    const from: Place = .flat(-90, 20, 1, 2);
    const round = from.between(.flat(90, 20, 1, 2), 0.5, hand);
    try t.expectApproxEqAbs(20, round.at[0], 0.01);
    const over = from.between(.flat(90, 20, -1, 2), 0.5, hand);
    try t.expectApproxEqAbs(0, over.at[0], 0.01);
}
