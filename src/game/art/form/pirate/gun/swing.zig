//! the air the gun tears on its way: ahead of a shove, behind a swing, round him in the turn

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const number = @import("../../../base/number.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const barrel = @import("barrel.zig");
const soft = @import("piece/soft.zig");
const BarrelSum = @import("barrel/BarrelSum.zig");
const Color = palette.Color;

pub const rush_life = 4;

/// ahead of the shove the air is torn open in three wedges, each frame farther out; `at` the
/// ground under the mouth as the shove lands, `up` the mouth's height
pub fn rush(pen: anytype, at: [2]f64, up: f64, look: [2]f64, level: u2, age: u32) void {
    if (age >= rush_life) return;
    const tones = ([3][3]Color{
        .{ .snow, .sky, .blue }, .{ .snow, .sand, .orange }, .{ .sand, .orange, .red },
    })[level - 1];
    const now = cyborg_ink.float(age);
    const own = cyborg_ink.float(level);
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1] + 1) - number.half_even(up);
    const reach = 32;
    var weave: Weave = undefined;
    weave.begin(.{ x - reach, y - reach }, .{ x + reach, y + reach });
    for ([3]f64{ -1, 0, 1 }) |wedge| {
        const long = ([rush_life]f64{ 10, 13, 11, 8 })[age] + 3 * own - 4 * @abs(wedge);
        const from = now * 5 - 8;
        const thin = 1 / long;
        var i = from;
        while (i < from + long) : (i += 1) {
            const swells = 1 - @abs(2 * (i - from) * thin - 1);
            const half = (1.6 + 0.5 * own) * swells * (1 - now * 0.15);
            var b: f64 = -3;
            while (b <= 3) : (b += 1) {
                if (@abs(b) > half) continue;
                const late = tones[if (age < 3) 1 else 2];
                const color = if (age < 2 and @abs(b) < half * 0.5) tones[0] else late;
                const across = number.half_even(wedge * (5 + own + i * 0.22) + b);
                const off = turned(look, i, across);
                weave.put(x + off[0], y + off[1], color, true);
            }
        }
    }
    weave.lay(pen, pen, .ink, std.math.inf(f64));
}

// what the strips draw to the right, the way he looks: left mirrors it
fn turned(look: [2]f64, along: f64, across: f64) [2]f64 {
    if (@abs(look[0]) >= @abs(look[1]))
        return .{ if (look[0] < 0) -along else along, across };
    return .{ across, if (look[1] < 0) -along else along };
}

/// how the gun lay on one strip frame
pub const Way = struct {
    /// his sword hand, world px as drawn
    hand: [2]f64,
    /// never jumping by a round: the swing goes from one to the next
    degrees: f64,
    long: f64 = 1,
    /// this frame tears the air: the shove's push, the swings
    tears: bool,
};

/// frames of its way that show
pub const swept_ways = 4;

/// the last `swept_ways` frames, oldest first, behind him: 1 a torn grey rag, 2 a broad gold moon,
/// 3 five burning claws; `soles` the world's line he stands on
pub fn swept(pen: anytype, level: u2, ways: []const Way, soles: f64) void {
    if (ways.len < 2) return;
    const last = ways[ways.len - 2 ..];
    if (!last[0].tears and !last[1].tears) return;
    const long = barrel.lengths[level - 1];
    const l = level - 1;
    const tip = long + ([3]f64{ 0, 1, 2 })[l];
    const root = ([3]f64{ 0.55, 0.35, 0.3 })[l] * long;
    var count: f64 = 0;
    var low = ways[0].hand;
    var high = low;
    for (ways[0 .. ways.len - 1], ways[1..]) |a, b| if (a.tears or b.tears) {
        count += pieces(a, b, long);
        for (&low, &high, a.hand, b.hand) |*least, *most, one, other| {
            least.* = @min(least.*, one, other);
            most.* = @max(most.*, one, other);
        }
    };
    var weave: Weave = undefined;
    const reach = tip + 2;
    weave.begin(.{ low[0] - reach, low[1] - reach }, .{ high[0] + reach, high[1] + reach });
    const ground = number.half_even(soles) + 4;
    const newer = 1 / count;
    var i: f64 = 0;
    for (ways[0 .. ways.len - 1], ways[1..]) |a, b| if (a.tears or b.tears) {
        const share = 1 / pieces(a, b, long);
        var piece: f64 = 0;
        while (piece < pieces(a, b, long)) : (piece += 1) {
            defer i += 1;
            const k = (i + 1) * newer;
            const between = piece * share;
            const hand = cyborg_ink.mix(a.hand, b.hand, between);
            const seen = number.mix(a.long, b.long, between);
            const aim = std.math.degreesToRadians(number.mix(a.degrees, b.degrees, between));
            const along: [2]f64 = .{ trig.cos(aim) * seen, trig.sin(aim) * seen };
            const from = number.mix(tip - 1, root, number.power(1.3, k));
            const thin = 1 / @max(1, tip - from);
            const whole = 0.35 + k * 1.1;
            var r = from;
            while (r <= tip) : (r += 0.5) {
                const y = hand[1] + along[1] * r;
                if (number.half_even(y) > ground) continue;
                if (level == 3 and cyborg_ink.wrap(r + 0.5, 5.5) > 1.6 + 3.6 * k) continue;
                if (whole < 1 and soft.at(i * 0.25, (r + 0.5) * 0.9, 3) > whole) continue;
                const color = swept_tone(level, k, (r - from) * thin);
                weave.put(hand[0] + along[0] * r, y, color, true);
            }
        }
    };
    weave.lay(pen, pen, .ink, std.math.inf(f64));
}

fn pieces(a: Way, b: Way, long: f64) f64 {
    return @max(8, @floor(@abs(b.degrees - a.degrees) * long / 30));
}

// `k` its age, 1 the newest; `out` 0 to 1 from its inner edge to the mouth's
fn swept_tone(level: u2, k: f64, out: f64) Color {
    switch (level) {
        1 => return if (k > 0.55 and out > 0.4) .sky else .blue,
        2 => {
            if (k > 0.5 and out > 0.62) return .snow;
            return if (k > 0.3 and out > 0.2) .sand else .orange;
        },
        else => {
            if (k > 0.8 and out > 0.5) return .snow;
            if (k > 0.6) return .sand;
            return if (k > 0.32) .orange else .red;
        },
    }
}

/// strip frames the turn's ring shows, from the first the gun hits on
const ring_life = 14;
const ring_turns = 11;
const ring_begins = -52;
const ring_steps: u32 = 12;
const ring_most = 40;

// where the gun is on each frame it turns, degrees on the ground from the way he looks
const ring_at = at: {
    var out: [ring_turns]f64 = undefined;
    const whole = 374 - ring_begins;
    for (&out, 1..) |*degrees, i| {
        const k = cyborg_ink.float(i) / ring_turns;
        const slows = 1 - (1 - k) * (1 - k) * 1.28 * 0.97;
        const goes = if (k < 0.55) std.math.pow(f64, k, 1.5) else slows;
        const far = if (k < 1) goes else 1;
        degrees.* = ring_begins + whole * far;
    }
    break :at out;
};

/// the turn's ring lies flat round him: what is up the field from him is behind him
pub const Half = enum { behind, before };

/// `feet` his place, `up` his height over it, `age` strip frames since the turn began to hit
pub const Ring = struct { level: u2, feet: [2]f64, up: f64 = 0, look: [2]f64, age: u32 };

pub fn ring(pen: anytype, one: Ring, half: Half) void {
    if (one.age >= ring_life) return;
    const tones = ([3][4]Color{
        .{ .sky, .sky, .blue, .blue },
        .{ .snow, .sand, .orange, .orange },
        .{ .sand, .orange, .orange, .red },
    })[one.level - 1];
    const drawn = (@min(one.age, ring_turns - 1) + 1) * ring_steps;
    const first = drawn -| ring_most + (one.age -| (ring_turns - 1)) * ring_steps;
    const newer = 1 / cyborg_ink.float(drawn - first);
    const outer = barrel.lengths[one.level - 1] + 6;
    const sideways = @abs(one.look[0]) >= @abs(one.look[1]);
    const mirror: f64 = if (sideways and one.look[0] < 0) -1 else 1;
    const upright: f64 = if (one.look[1] > 0) 90 else 270;
    const faces = if (sideways) 0 else upright;
    const x0 = number.half_even(one.feet[0]);
    const y0 = number.half_even(one.feet[1]) - number.half_even(one.up);
    var weave: Weave = undefined;
    const deep = @ceil(outer * 0.42) + 8;
    weave.begin(.{ x0 - outer, y0 - deep }, .{ x0 + outer, y0 + deep });
    for (first..drawn, 0..) |step, i| {
        const frame = step / ring_steps;
        const before = if (frame == 0) ring_begins else ring_at[frame - 1];
        const degrees = number.mix(
            before,
            ring_at[frame],
            cyborg_ink.float(step % ring_steps) / ring_steps,
        );
        const aim = std.math.degreesToRadians(degrees + faces);
        const down = trig.sin(aim);
        if ((down < 0) != (half == .behind)) continue;
        const across = trig.cos(aim) * mirror;
        const k = cyborg_ink.float(i + 1) * newer;
        const from = number.mix(outer - 1, outer * 0.55, k);
        const thin = 1 / (outer - from);
        var r = from;
        while (r < outer) : (r += 0.5) {
            if (one.level == 3 and cyborg_ink.wrap(r + 0.5, 6) > 2 + 4 * k) continue;
            if (0.3 + k < 1 and soft.at(cyborg_ink.float(i) * 0.2, r + 0.5, 3) > 0.3 + k) continue;
            const shines = k > 0.75 and (r - from) * thin > 0.45;
            const old: usize = if (k > 0.2) 2 else 3;
            const older = if (k > 0.45) 1 else old;
            const color = tones[if (shines) 0 else older];
            weave.put(x0 + across * r, y0 + number.half_even(down * r * 0.42 - 6), color, true);
        }
    }
    weave.lay(pen, pen, .ink, std.math.inf(f64));
}

const looks = [4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };

test "swing: the torn air keeps the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var print: BarrelSum = .{};
    const pen = &print;
    const ways = [swept_ways]Way{
        .{ .hand = .{ 3, 90 }, .degrees = -60, .tears = false },
        .{ .hand = .{ 1, 84 }, .degrees = -96, .tears = true },
        .{ .hand = .{ 5, 90 }, .degrees = -140, .tears = true },
        .{ .hand = .{ 9, 96 }, .degrees = -178, .tears = true },
    };
    for (1..4) |l| {
        const level: u2 = @intCast(l);
        for (2..swept_ways + 1) |count| swept(pen, level, ways[0..count], 100);
        for (looks) |look| for (0..ring_life) |i| {
            const age: u32 = @intCast(i);
            rush(pen, .{ 20.4, 80 }, 9.6, look, level, age);
            const one: Ring = .{ .level = level, .feet = .{ 0, 100 }, .look = look, .age = age };
            ring(pen, one, .behind);
            ring(pen, one, .before);
        };
    }
    try t.expectEqual(@as(u64, 14878346073504984184), print.sum);
}

test "swing: each is over at its life, only a way that tears is seen" {
    const t = std.testing;
    var print: BarrelSum = .{};
    const pen = &print;
    rush(pen, .{ 0, 0 }, 9, looks[0], 1, rush_life);
    const one: Ring = .{ .level = 2, .feet = .{ 0, 0 }, .look = looks[0], .age = ring_life };
    ring(pen, one, .behind);
    ring(pen, one, .before);
    const still: Way = .{ .hand = .{ 0, 0 }, .degrees = 0, .tears = false };
    var ways: [3]Way = @splat(still);
    ways[0].tears = true;
    swept(pen, 2, &ways, 10);
    try t.expectEqual(0, print.n);
    ways[1].tears = true;
    swept(pen, 2, &ways, 10);
    try t.expect(print.n > 0);
}
