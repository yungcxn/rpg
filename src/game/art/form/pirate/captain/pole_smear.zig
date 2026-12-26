//! the way his pole's points tore through the air: a stroke, or a fire a point side by side

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const PoleFires = @import("PoleFires.zig");
const canvas = @import("canvas.zig");
const pole_metal = @import("fire_pole/pole_metal.zig");
const fire_pole = @import("fire_pole.zig");
const Color = palette.Color;

/// how the pole was held on one strip frame
pub const Way = struct {
    /// the hand it is in, world px
    hand: [2]f64,
    /// never jumping by a round: the smear goes from one to the next
    degrees: f64,
    long: f64 = 1,
    /// this frame tears the air
    tears: bool,

    // how far from his hand the points' root is; looking at us they are under his fist
    fn far(way: Way, level: u2) f64 {
        const own = pole_metal.spans[level - 1].ahead;
        if (way.long >= fire_pole.end_on) return @max(12, own * way.long);
        return 6;
    }
};

/// strip frames of its way that show
pub const ways_shown = 5;

/// the last `ways_shown` frames, oldest first, over him; `soles` the world's line he stands on
pub fn draw(pen: anytype, level: u2, ways: []const Way, soles: f64) void {
    if (ways.len < 2) return;
    const last = ways[ways.len - 2 ..];
    if (!last[0].tears and !last[1].tears) return;
    var count: f64 = 0;
    var low = ways[0].hand;
    var high = low;
    for (ways[0 .. ways.len - 1], ways[1..]) |a, b| if (tears(level, a, b)) {
        count += pieces(level, a, b);
        for (&low, &high, a.hand, b.hand) |*least, *most, one, other| {
            least.* = @min(least.*, one, other);
            most.* = @max(most.*, one, other);
        }
    };
    if (count == 0) return;
    const l = level - 1;
    const wide = ([3]f64{ 3.4, 9, 15 })[l];
    const over = ([3]f64{ 0, 3, 6 })[l];
    var own: canvas.Of(128, 128) = undefined;
    own.begin_round(.{ (low[0] + high[0]) * 0.5, (low[1] + high[1]) * 0.5 });
    const apart = own.pen(.{ 0, 0 });
    const ground = number.half_even(soles) + 3;
    const newer = 1 / count;
    const per_wide = 1 / wide;
    var i: f64 = 0;
    for (ways[0 .. ways.len - 1], ways[1..]) |a, b| if (tears(level, a, b)) {
        const share = 1 / pieces(level, a, b);
        var piece: f64 = 0;
        while (piece < pieces(level, a, b)) : (piece += 1) {
            defer i += 1;
            const k = (i + 1) * newer;
            const between = piece * share;
            const hand = cyborg_ink.mix(a.hand, b.hand, between);
            const degrees = number.mix(a.degrees, b.degrees, between);
            const aim = std.math.degreesToRadians(degrees);
            const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
            const tip = number.mix(a.far(level), b.far(level), between) + over;
            const turn: i32 = @intFromFloat(@floor(degrees * 0.2));
            var r = @max(1, tip - wide * (0.12 + 0.88 * number.power(0.9, k)));
            while (r <= tip) : (r += 0.5) {
                const y = number.half_even(hand[1] + along[1] * r);
                if (y > ground) continue;
                const torn = number.noise(turn, @intFromFloat(r * 0.5), 4);
                if (torn > k * 1.5 + 0.12) continue;
                const color = tone(level, k, (tip - r) * per_wide) orelse continue;
                apart.put(hand[0] + along[0] * r, y, color);
            }
        }
    };
    own.lay(pen, .{ .ink = true });
}

// one that comes at us or goes back, more than it turns, tears nothing across our sight
fn tears(level: u2, a: Way, b: Way) bool {
    if (!a.tears and !b.tears) return false;
    const nearer = @abs(b.long - a.long) * pole_metal.spans[level - 1].ahead;
    const turned = @abs(b.degrees - a.degrees) * (std.math.pi / 180.0) * b.far(level);
    return nearer <= turned or a.long == b.long;
}

fn pieces(level: u2, a: Way, b: Way) f64 {
    const long = pole_metal.spans[level - 1].ahead;
    return @max(6, @floor(@abs(b.degrees - a.degrees) * long * (1.0 / 32.0)));
}

// `k` its age, 1 the newest; `in` 0 to 1 from the points' end inward
fn tone(level: u2, k: f64, in: f64) ?Color {
    switch (level) {
        1 => {
            if (k > 0.6 and in < 0.5) return .snow;
            return if (k > 0.35) .sand else .orange;
        },
        // gold and red with the air between them
        2 => {
            if (in > 0.38 and in < 0.62) return null;
            const heat = [2]f64{ if (in <= 0.38) 0.75 else 0.8, if (in <= 0.38) 0.3 else 0.35 };
            const own: *const [3]Color = if (in <= 0.38)
                &.{ .snow, .sand, .orange }
            else
                &.{ .sand, .orange, .red };
            return own[lane(k, &heat)];
        },
        else => {
            const fire = @min(2, @floor(in * 3));
            if (in * 3 - @floor(in * 3) > 0.8 and k < 0.8) return null;
            return PoleFires.colors[@intFromFloat(fire)][lane(k, &.{ 0.72, 0.42, 0.2 })];
        },
    }
}

fn lane(k: f64, over: []const f64) usize {
    for (over, 0..) |least, i| if (k > least) return i;
    return over.len;
}

test "smear: every level keeps the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for (0..6) |i| {
        var ways: [ways_shown]Way = undefined;
        for (&ways, 0..) |*way, j| way.* = .{
            .hand = .{ 20 + cyborg_ink.float(j), 40 },
            .degrees = cyborg_ink.float(j * (12 + i * 4)) - 120,
            .long = if (i > 3) 0.3 + cyborg_ink.float(j) * 0.15 else 1,
            .tears = j > i / 2,
        };
        draw(pen, @intCast(level), ways[i / 3 ..], 54);
    };
    try t.expectEqual(@as(u64, 3457323531727174432), sum);
    // tipped toward us without a turn, then turned as far
    var ways = [2]Way{
        .{ .hand = .{ 20, 40 }, .degrees = -102, .tears = true },
        .{ .hand = .{ 20, 40 }, .degrees = -98, .long = 0.6, .tears = true },
    };
    const before = sum;
    draw(pen, 3, &ways, 54);
    try t.expectEqual(before, sum);
    ways[1].degrees = -40;
    draw(pen, 3, &ways, 54);
    try t.expect(before != sum);
}
