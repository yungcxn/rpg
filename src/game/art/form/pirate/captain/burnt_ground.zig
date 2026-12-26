//! what his blows leave on the ground, till the grass eats it from its rim and through its holes

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const soft = @import("../gun/piece/soft.zig");
const pens = @import("pens.zig");
const Color = palette.Color;

pub const life = 34;

/// a mark so many px wide to each side of its middle, on the ground: twice as wide as deep
const Eaten = struct {
    roll: u32,
    per_reach: f64,
    share: f64,

    fn init(roll: u32, reach: f64, age: u32) Eaten {
        return .{
            .roll = roll,
            .per_reach = 0.5 / reach,
            .share = (cyborg_ink.float(age) * (1.0 / @as(f64, life)) - 0.35) * 1.9,
        };
    }

    fn holes(eaten: Eaten, y: f64) soft.Row {
        return .init(y * 2, eaten.roll);
    }

    /// `row` the holes of the row `y`
    fn keeps(eaten: Eaten, row: *soft.Row, x: f64, y: f64) bool {
        const inner = 0.5 - @max(@abs(x), @abs(y) * 2) * eaten.per_reach;
        return row.at(x * 1.3 + cyborg_ink.float(eaten.roll)) * 0.8 + inner > eaten.share;
    }
};

/// the black under a ball; its rim is a shade of the ground; a ball's: 7 + 2 * level px, a small
/// one's 5, a salvo's 8 11 17 by its stage, the comet's 11
pub fn scorch(on: anytype, at: [2]f64, radius: f64, age: u32, seed: u32) void {
    if (age >= life) return;
    const pen = scraps_shape.spot(on, at).in_light(&.{});
    var rolls: number.Rolls = .init(seed);
    const black: Black = .{ .per_px = 1 / radius, .seed = rolls.below(99) };
    const roll = rolls.below(99);
    const wide = number.half_even(radius) + 3;
    const high = number.half_even(radius * 0.5) + 1;
    var reach: f64 = 1;
    var y = -high;
    while (y <= high) : (y += 1) {
        var noise: soft.Row = .init(y, black.seed);
        var x = -wide;
        while (x <= wide) : (x += 1) {
            if (black.at(&noise, x, y) < 1.05) reach = @max(reach, @abs(x), @abs(y) * 2);
        }
    }
    const eaten: Eaten = .init(roll, reach, age);
    y = -high;
    while (y <= high) : (y += 1) {
        var noise: soft.Row = .init(y, black.seed);
        var holes = eaten.holes(y);
        var x = -wide;
        while (x <= wide) : (x += 1) {
            const own = black.at(&noise, x, y);
            if (own >= 1.05 or !eaten.keeps(&holes, x, y)) continue;
            const burnt = number.kept(@intFromFloat(x), @intFromFloat(y), 0.6);
            const rim: Color = if (burnt) .wine else .green;
            pen.put(x, y, if (own < 0.62) .navy else rim);
        }
    }
}

const Black = struct {
    per_px: f64,
    seed: u32,

    fn at(black: Black, noise: *soft.Row, x: f64, y: f64) f64 {
        const down = y * 2.4;
        return @sqrt(x * x + down * down) * black.per_px + noise.at(x) * 0.5;
    }
};

/// the thin line his swing's points draw as they come down, from behind to 5 px on along `look`;
/// `at` the ground under them, 3 px down the screen from his feet as he looks along x; every fourth
/// px of it is a shade of the ground
pub fn scratch(on: anytype, at: [2]f64, look: [2]f64, level: u2, age: u32, seed: u32) void {
    if (age >= life) return;
    const pen = scraps_shape.spot(on, at).in_light(&.{});
    var rolls: number.Rolls = .init(seed);
    const back = 9 + 2 * @as(i32, level);
    const eaten: Eaten = .init(rolls.below(99), cyborg_ink.float(back), age);
    var i = -back;
    while (i < 6) : (i += 1) {
        const along = cyborg_ink.float(i);
        const across = cyborg_ink.float(@divFloor(i * i, 60));
        var holes = eaten.holes(across);
        if (!eaten.keeps(&holes, along, across)) continue;
        const place = pens.turned(look, along, across);
        pen.put(place[0], place[1], if (@mod(i, 4) == 0) .green else .wine);
    }
}

test "ground: scorch and scratch keep the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..life + 1) |age| for ([_]f64{ 5, 9, 17 }) |radius|
        scorch(pen, .{ 40, 60 }, radius, @intCast(age), 3);
    for (1..4) |level| for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        for (0..life + 1) |age|
            scratch(pen, .{ 40, 60 }, look, @intCast(level), @intCast(age), 3);
    };
    try t.expectEqual(@as(u64, 11841475661192229186), sum);
}
