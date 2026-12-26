//! the anchor itself, a true body in space at any yaw and pitch, no chain on it

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const eight = @import("eight.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const discs = @import("forged/discs.zig");
const Turn = @import("forged/Turn.zig");
const Color = palette.Color;

// px: the middles of its discs lie 42.7 apart at most, rounded outward; free round them
const spread = 47;
const room = 4;
const side = spread + 2 * room;

pub const Anchor = struct {
    level: u2,
    /// the ground under its ring, and how high the ring is over it
    at: [2]f64,
    up: f64 = 0,
    turn: Turn,
    /// he looks left: it lies mirrored, `turn` stays as if he looked right
    left: bool = false,
    /// off where it is laid by the bodies' marks: else what is under the ground is not drawn
    sinks: bool = true,
    /// level 3's skull: how many of its eyes burn, `eyes_at`
    eyes: u2 = 0,

    pub fn length(anchor: Anchor) f64 {
        return discs.measures[anchor.level - 1].long;
    }

    fn mirror(anchor: Anchor) f64 {
        return if (anchor.left) -1 else 1;
    }
};

/// one eye burns for a while, over and over; `t`: strip frames, any count
pub fn eyes_at(level: u2, t: u32) u2 {
    return @intFromBool(level == 3 and t % 70 < 22);
}

/// a point of it: `u` px along from the ring, `v` out along the arms, `w` across: its place on the
/// ground and how high it is
pub fn point(anchor: Anchor, u: f64, v: f64, w: f64) [3]f64 {
    const p = anchor.turn.spread().at(u, v, w);
    return .{
        anchor.at[0] + p[0] * anchor.mirror(),
        anchor.at[1] + p[1] * Turn.flat,
        anchor.up + p[2],
    };
}

/// the end of the shank
pub fn crown(anchor: Anchor) [3]f64 {
    return point(anchor, anchor.length(), 0, 0);
}

/// lit by the hour, but the skull's eyes
pub fn draw(pen: anytype, anchor: Anchor) void {
    var weave: Weave = undefined;
    var own: Iron = .{
        .weave = &weave,
        .place = .{
            number.half_even(anchor.at[0]),
            number.half_even(anchor.at[1]) - number.half_even(anchor.up),
        },
        .mirror = anchor.mirror(),
        .axes = anchor.turn.stepped().spread(),
        .floor = if (anchor.sinks) number.half_even(anchor.up) else 99,
    };
    own.lay(discs.of[anchor.level - 1]);
    switch (anchor.level) {
        1 => for ([_][2]f64{ .{ 9, 0 }, .{ 13, 0.6 }, .{ anchor.length(), 0 } }) |bare|
            own.spot(.{ bare[0], bare[1], 0 }, &.{
                .{ .x = 0, .y = 0, .color = .blue }, .{ .x = 1, .y = 0, .color = .sky },
            }),
        2 => for ([_][3]f64{ .{ 24.5, -4, 1 }, .{ 13, 0.8, 0.5 } }) |at| own.spot(at, &shell),
        else => own.skull(anchor.eyes),
    }
    weave.lay(cyborg_ink.in_light(pen, &.{}), pen, .ink, Weave.no_floor);
}

const Spot = struct { x: f64, y: f64, color: Color };
const shell = [_]Spot{
    .{ .x = 0, .y = 0, .color = .snow },  .{ .x = 1, .y = 0, .color = .snow },
    .{ .x = 0, .y = 1, .color = .peach }, .{ .x = 1, .y = 1, .color = .pink },
    .{ .x = -1, .y = 0, .color = .snow }, .{ .x = -1, .y = 1, .color = .ink },
    .{ .x = 2, .y = 1, .color = .ink },
};

const lanes = eight.lanes;
// a row more of px than it has: the last disc's are eight too
const Depths = [side][side + 2 * lanes]f32;

fn all(comptime T: type, value: T) @Vector(lanes, T) {
    return @splat(value);
}

const Iron = struct {
    weave: *Weave,
    place: [2]f64,
    mirror: f64,
    axes: Turn.Axes,
    floor: f64,
    // the weave's first px, from the ring
    corner: [2]i32 = @splat(0),

    fn seen(p: [3]f64) [2]f64 {
        return .{ p[0], p[1] * Turn.flat - p[2] };
    }

    // the nearest disc at a px is the one that shows, of two as near the later one
    fn lay(iron: *Iron, of: []const discs.Disc) void {
        // the beam lies between out and across
        var beam = iron.axes;
        const flat_share = 1 - iron.axes.steep * 0.97;
        const per = 1 / trig.hypot(iron.axes.steep, flat_share);
        for (&beam.across, iron.axes.out, iron.axes.across) |*to, out, across|
            to.* = (out * iron.axes.steep + across * flat_share) * per;
        var rounds: [discs.most]Round = undefined;
        var n: usize = 0;
        var low: [2]f64 = @splat(0);
        var high: [2]f64 = @splat(0);
        for (of) |*disc| {
            const axes = if (disc.beam) &beam else &iron.axes;
            const p = axes.at(disc.at[0], disc.at[1], disc.at[2]);
            if (p[2] + iron.floor < -0.2) continue;
            const near = axes.at(disc.nearer[0], disc.nearer[1], disc.nearer[2]);
            const at = seen(p);
            rounds[n] = .{
                .at = at,
                .depth = @floatCast(near[1] - near[2] * disc.tall + disc.lead),
                .light = disc.light orelse lit_side(seen(
                    axes.at(disc.way[0], disc.way[1], disc.way[2]),
                )),
                .disc = disc,
            };
            n += 1;
            for (&low, &high, at) |*least, *most, own| {
                least.* = @min(least.*, own);
                most.* = @max(most.*, own);
            }
        }
        // the widest disc, half a px it is rounded by, what is set on it
        for (&low, &high) |*least, *most| {
            least.* = @floor(least.*) - room;
            most.* = @ceil(most.*) + room;
        }
        if (iron.mirror < 0) {
            const right = low[0];
            low[0] = -high[0];
            high[0] = -right;
        }
        iron.corner = .{ @intFromFloat(low[0]), @intFromFloat(low[1]) };
        iron.weave.begin(
            .{ iron.place[0] + low[0], iron.place[1] + low[1] },
            .{ iron.place[0] + high[0], iron.place[1] + high[1] },
        );
        var nearest: Depths = undefined;
        for (nearest[0..iron.weave.size[1]]) |*row| {
            var from: usize = 0;
            while (from < iron.weave.size[0] + lanes) : (from += lanes)
                row[from..][0..lanes].* = @splat(-std.math.inf(f32));
        }
        for (rounds[0..n]) |*one| iron.round(&nearest, one);
    }

    // across the way of a stroke, to its upper side
    fn lit_side(way: [2]f64) [2]f64 {
        const long = trig.hypot(way[0], way[1]);
        if (long == 0) return .{ 0, 0 };
        const per = 1 / long;
        const normal = [2]f64{ -way[1] * per, way[0] * per };
        const under = normal[0] * 0.4 + normal[1] > 0;
        return if (under) .{ -normal[0], -normal[1] } else normal;
    }

    const Round = struct { at: [2]f64, depth: f32, light: [2]f64, disc: *const discs.Disc };

    fn round(iron: *const Iron, nearest: *Depths, one: *const Round) void {
        const middle: [2]i32 = .{ Weave.px_of(one.at[0]), Weave.px_of(one.at[1]) };
        const off: [2]f64 = .{
            cyborg_ink.float(middle[0]) - one.at[0], cyborg_ink.float(middle[1]) - one.at[1],
        };
        const disc = one.disc;
        const half: i32 = @intFromFloat(@ceil(disc.radius));
        const wide = disc.radius * disc.radius + 0.3;
        const per = 1 / @max(0.6, disc.radius);
        const lit: [2]f64 = .{ one.light[0] * per, one.light[1] * per };
        const turned: i32 = @intFromFloat(iron.mirror);
        const first = middle[0] * turned - half - iron.corner[0];
        const depth: @Vector(lanes, f32) = @splat(one.depth);
        var j = -half;
        while (j <= half) : (j += 1) {
            const down = cyborg_ink.float(j) + off[1];
            const row: usize = @intCast(middle[1] + j - iron.corner[1]);
            var i: i32 = 0;
            while (i <= 2 * half) : (i += lanes) {
                const column: usize = @intCast(first + i);
                const places = eight.from(i - half) * all(i32, turned);
                const steps: @Vector(eight.lanes, f64) = @floatFromInt(places);
                const right = steps + all(f64, off[0]);
                const inside = right * right + all(f64, down * down) <= all(f64, wide);
                const nears = nearest[row][column..][0..lanes];
                const old: @Vector(lanes, f32) = nears.*;
                const shows = inside & (depth >= old);
                if (!@reduce(.Or, shows)) continue;
                nears.* = @select(f32, shows, depth, old);
                const over = right * all(f64, lit[0]) + all(f64, down * lit[1]);
                var tone = all(u8, @backingInt(disc.tones[0]));
                for ([3]f64{ 0.62, 0.05, -0.55 }, disc.tones[1..]) |under, darker|
                    tone = @select(u8, over <= all(f64, under), all(u8, @backingInt(darker)), tone);
                const px = iron.weave.px[row + 1][column + 1 ..][0..lanes];
                px.* = @select(u8, shows, tone, @as(@Vector(lanes, u8), px.*));
            }
        }
    }

    fn put(iron: Iron, x: f64, y: f64, color: Color, glows: bool) void {
        iron.weave.put(iron.place[0] + x * iron.mirror, iron.place[1] + y, color, glows);
    }

    // on a px of it alone
    fn spot(iron: Iron, at: [3]f64, spots: []const Spot) void {
        const p = seen(iron.axes.at(at[0], at[1], at[2]));
        const x = number.half_even(p[0]);
        const y = number.half_even(p[1]);
        const row = Weave.px_of(y) - iron.corner[1] + 1;
        const column = Weave.px_of(x * iron.mirror) - iron.corner[0] + 1;
        if (iron.weave.px[@intCast(row)][@intCast(column)] == 0) return;
        for (spots) |one| iron.put(x + one.x, y + one.y, one.color, false);
    }

    // it lies on the shank and turns with it
    fn skull(iron: Iron, eyes: u2) void {
        const middle = iron.axes.at(12, 0, 0);
        if (middle[2] + iron.floor <= 3) return;
        const p = seen(middle);
        const x0 = number.half_even(p[0]);
        const y0 = number.half_even(p[1]);
        const way = seen(iron.axes.along);
        const long = trig.hypot(way[0], way[1]);
        // a quarter less than the shank's own way
        const u = if (long > 0) way[1] / long else 0;
        const v = if (long > 0) -way[0] / long else -1;
        for ([2]bool{ true, false }) |inks| for (0..15) |j| for (0..15) |i| {
            const x = cyborg_ink.float(i) - 7;
            const y = cyborg_ink.float(j) - 7;
            const own = bone(u, v, x, y);
            if (inks) {
                if (own != null) continue;
                for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |by| {
                    const near = bone(u, v, x + by[0], y + by[1]) orelse continue;
                    if (near.color != .ink) iron.put(x0 + x, y0 + y, .ink, false);
                }
                continue;
            }
            const px = own orelse continue;
            const burns = px.color == .ink and px.y == 0 and switch (eyes) {
                0 => false,
                1 => px.x == -2 or px.x == 1,
                else => px.x == -3 or px.x == -2 or px.x == 0 or px.x == 1,
            };
            iron.put(x0 + x, y0 + y, if (burns) .sky else px.color, burns);
        };
    }
};

fn bone(u: f64, v: f64, x: f64, y: f64) ?Spot {
    if (@abs(x) > 6 or @abs(y) > 6) return null;
    const across = number.half_even(x * u + y * v);
    const down = number.half_even(-x * v + y * u);
    if (@abs(across) > 4 or @abs(down) > 4) return null;
    const row: usize = @intFromFloat(down + 4);
    const column: usize = @intFromFloat(across + 4);
    const color: Color = switch (skull_px[row][column]) {
        'W' => .snow,
        's' => .sand,
        'e' => .peach,
        'k' => .ink,
        else => return null,
    };
    return .{ .x = across, .y = down, .color = color };
}

const skull_px = [9]*const [9]u8{
    "..WWWWs..",
    ".WWWWWss.",
    "WWWWWWsse",
    "WkkWkkse.",
    "Wkkskkse.",
    ".WWkWse..",
    ".sWWWse..",
    "..kWkse..",
    "..seke...",
};

test "body: it keeps the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for (0..40) |i| {
        const step = cyborg_ink.float(i);
        var anchor: Anchor = .{
            .level = @intCast(level),
            .at = .{ 9, 60 },
            .up = step,
            .turn = .{ .yaw = step * 27 + 3, .pitch = step * 5 - 95 },
            .left = i % 3 == 0,
            .eyes = @intCast(i % 3),
        };
        draw(pen, anchor);
        anchor.turn = .seen(step * 9 - 180, 0.3 + step * 0.015);
        anchor.sinks = false;
        draw(pen, anchor);
    };
    try t.expectEqual(@as(u64, 2344756290065730845), sum);
}

test "body: nothing of it in the ground, its crown where it ends, left is right mirrored" {
    const t = std.testing;
    const Box = struct {
        low: *f64,
        across: *f64,
        pub fn put(box: @This(), x: f64, y: f64, _: Color) void {
            box.low.* = @max(box.low.*, y);
            box.across.* += x;
        }
    };
    for (1..4) |level| {
        var anchor: Anchor = .{
            .level = @intCast(level),
            .at = .{ 0, 100 },
            .up = 12,
            .turn = .{ .yaw = 0, .pitch = -60 },
        };
        const end = crown(anchor);
        try t.expectApproxEqAbs(anchor.length() * 0.5, end[0], 1e-9);
        try t.expect(end[2] < 0);
        var low: [2]f64 = @splat(0);
        var across: [2]f64 = @splat(0);
        for (&low, &across, [_]bool{ false, true }) |*l, *a, left| {
            anchor.left = left;
            draw(Box{ .low = l, .across = a }, anchor);
        }
        try t.expect(low[0] < 100 + 13 * Turn.flat + 5);
        try t.expectEqual(low[0], low[1]);
        try t.expectEqual(across[0], -across[1]);
    }
}
