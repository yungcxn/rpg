//! the coin that decides: up off his thumb over his open palm, then its face to the view

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const fire_glow = @import("../gun/piece/fire_glow.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const coin = @import("coin.zig");
const stamp = @import("stamp.zig");
const Color = palette.Color;

/// strip frames from his thumb to over his palm
pub const flies = 11;
const high = 33;

pub const Spot = struct { at: [2]f64, up: f64 };

/// `thumb` as he throws, `palm`: 8 px over his open hand; the same ticks looking any way
pub const Way = struct {
    thumb: Spot,
    palm: Spot,

    /// where it is, from its throw on; from `flies` on over his palm
    pub fn spot(flip: *const Way, steps: u32) Spot {
        const k = cyborg_ink.float(@min(steps, flies)) * (1.0 / @as(f64, flies));
        return .{
            .at = .{
                number.mix(flip.thumb.at[0], flip.palm.at[0], k),
                number.mix(flip.thumb.at[1], flip.palm.at[1], k),
            },
            .up = number.mix(flip.thumb.up, flip.palm.up, k) + 4 * high * k * (1 - k),
        };
    }
};

// its two px three times behind it
const trail = [3][2]Color{ .{ .snow, .sand }, .{ .sand, .orange }, .{ .orange, .orange } };

/// till its face is known; no side is seen
pub fn draw(pen: anytype, flip: *const Way, age: u32) void {
    const steps = age + 1;
    const now = flip.spot(steps);
    const x = number.half_even(now.at[0]);
    if (steps < flies) {
        const old = flip.spot(age);
        for (trail, 1..) |dot, i| {
            const back = 0.8 * cyborg_ink.float(i);
            const left = number.half_even(now.at[0] - (now.at[0] - old.at[0]) * back);
            const over = number.half_even(now.at[1]) -
                number.half_even(now.up - (now.up - old.up) * back);
            for (dot, 0..) |color, down| pen.put(left, over + cyborg_ink.float(down), color);
        }
    }
    const turn = cyborg_ink.float(steps) * @as(f64, if (steps < flies) 0.8 else 0.34);
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        x, number.half_even(now.at[1] + 1) - number.half_even(now.up),
    } };
    coin.disc(spot, @intFromFloat(turn), 3, false);
}

pub const Side = enum { skull, bones };

const skull = stamp.inked(&.{
    "...WWsss...",
    "..Wssssso..",
    ".WsWWWWWoo.",
    "WsWWWWWWWoo",
    "WsWkkWkkWoo",
    "ssWkkWkkWoo",
    "ssWWWkWWWoo",
    ".ssWWWWWoo.",
    ".ssWkWkWoo.",
    "..sssssoo..",
    "...ooooo...",
});
const bones = stamp.inked(&.{
    "...uuuuu...",
    "..uuuuuuw..",
    ".uyyuuuyyw.",
    "uWWyuuyWWww",
    "uuuyyyyuuww",
    "uuuuyyuuuww",
    "uuuyyyyuuww",
    "uWWyuuyWWww",
    ".uyyuuuyyw.",
    "..uuuuuww..",
    "...wwwww...",
});

const white = blk: {
    var out = skull;
    for (&out) |*row| for (row) |*cell| {
        if (cell.* != .clear and cell.* != .ink) cell.* = .snow;
    };
    break :blk out;
};

/// never drawn before it is known, `age` from there on: it hangs over his palm till the first draw
pub fn face(on: anytype, over: Spot, side: Side, age: u32) void {
    const x = number.half_even(over.at[0]);
    const middle = number.half_even(over.at[1] + 2);
    switch (side) {
        .bones => {
            const pen: scraps_shape.Spot(@TypeOf(on)) = .{
                .pen = cyborg_ink.in_light(on, &.{}),
                .at = .{ x, middle - number.half_even(over.up) },
            };
            stamp.put(pen, &bones);
        },
        .skull => {
            const jumps = ([4]f64{ 1, 2, 1, 0 })[@min(3, age)];
            const pen: scraps_shape.Spot(@TypeOf(on)) = .{
                .pen = on,
                .at = .{ x, middle - number.half_even(over.up + jumps) },
            };
            stamp.put(pen, if (age == 0) &white else &skull);
            if (age % 7 >= 5) return;
            const glint: scraps_shape.Spot(@TypeOf(on)) = .{ .pen = on, .at = .{
                number.half_even(over.at[0] - 4),
                number.half_even(over.at[1] + 3) - number.half_even(over.up + 5),
            } };
            coin.twinkle(glint, ([5]i32{ 1, 3, 4, 3, 1 })[age % 7]);
        },
    }
}

pub const glow_life = 4;
/// the skull lights the ground under it: flat, under all
pub fn glow(pen: anytype, over: Spot, age: u32) void {
    const shine: fire_glow.Glow = .{
        .at = over.at,
        .radius = 26,
        .color = .sand,
        .life = glow_life,
    };
    fire_glow.draw(pen, shine, age);
}

/// the gold that flies: as the skull is seen, as it bursts at the first draw
pub const Gold = enum { seen, bursts };
pub const gold_life = 14;

pub fn gold(pen: anytype, over: Spot, moment: Gold, which: crumbs.Which, age: u32, seed: u32) void {
    if (age >= gold_life) return;
    const seen = moment == .seen;
    crumbs.draw(pen, over.at, .{
        .kind = .goo,
        .count = if (seen) 9 else 7,
        .power = if (seen) 2.2 else 2.4,
        .up = over.up,
        .lift = if (seen) 0.9 else 1,
        .life = 12,
    }, which, age + 1, seed);
}

/// how the coin leaves him when it decides nothing: bones off his palm, or struck out of the air
pub const Drop = enum { bones, struck };

/// for `coin.toss`: dull, into the grass; `look`: his, or the way of the blow that struck it
pub fn dropped(from: Spot, how: Drop, look: [2]f64, turn: u32) coin.Toss {
    const struck = how == .struck;
    return .{
        .flight = .{
            .at = from.at,
            .up = from.up,
            .drift = if (struck) coin.thrown(look, 2.8, 0.45) else coin.thrown(look, 0.8, 0.2),
            .rise = if (struck) 2.4 else 1.4,
            .falls = if (struck) 0.5 else 0.3,
            .bounce = if (struck) coin.stays else coin.bounce,
        },
        .radius = if (struck) 4 else 3,
        .rest = if (struck) 34 else 12,
        .spin = if (struck) 0.4 else 0.5,
        .turn = turn,
        .dull = true,
    };
}

const test_flip: Way = .{
    .thumb = .{ .at = .{ 48.4, 70 }, .up = 16.3 },
    .palm = .{ .at = .{ 59, 70 }, .up = 16 },
};

test "flip: its way, its faces and its gold keep the px compared with the strips" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..gold_life) |n| {
        const age: u32 = @intCast(n);
        draw(pen, &test_flip, age);
        for ([_]Side{ .skull, .bones }) |side| face(pen, test_flip.palm, side, age);
        glow(pen, test_flip.palm, age);
        for ([_]Gold{ .seen, .bursts }) |moment| {
            gold(pen, test_flip.palm, moment, .flying, age, 5);
        }
        for ([_]Drop{ .bones, .struck }) |how| {
            coin.toss(pen, &dropped(test_flip.palm, how, .{ 1, 0 }, 2), .flying, age);
        }
    }
    try std.testing.expectEqual(@as(u64, 5288808545204641876), sum);
}

test "flip: it starts at his thumb, ends over his palm, 33 px higher between" {
    const t = std.testing;
    try t.expectEqual(test_flip.thumb, test_flip.spot(0));
    try t.expectApproxEqAbs(test_flip.palm.up, test_flip.spot(flies).up, 1e-9);
    try t.expectEqual(test_flip.spot(flies), test_flip.spot(flies + 9));
    var top: f64 = 0;
    for (0..flies) |n| top = @max(top, test_flip.spot(@intCast(n)).up);
    try t.expect(top > 16 + 32 and top <= 16.3 + 33);
}
