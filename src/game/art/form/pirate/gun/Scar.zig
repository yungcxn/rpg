//! grass torn open in ragged blots one after the other: behind a ball, under his heels; its fires

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("piece/crumbs.zig");
const Mark = @import("piece/Mark.zig");
const PxSum = @import("piece/PxSum.zig");
const soft = @import("piece/soft.zig");
const struck_foe = @import("struck_foe.zig");
const Color = palette.Color;

const Scar = @This();

// its near end; it runs `long` px along the look, one of the four
at: [2]f64,
look: [2]f64,
long: f64,
level: u2,

pub const life = Mark.life;

/// flat on the ground: whole at first, then the grass takes it back bit by bit
pub fn draw(torn: Scar, on: anytype, age: u32, seed: u32) void {
    if (age >= life) return;
    const mark: Mark = .init(crumbs.part_seed(seed, 1), age);
    const pen: scraps_shape.Spot(@TypeOf(on)) = .{
        .pen = cyborg_ink.in_light(on, &.{}),
        .at = .{ number.half_even(torn.at[0]), number.half_even(torn.at[1] + 1) },
    };
    const upright = torn.look[0] == 0;
    var blots: Blots = .init(torn, seed);
    while (blots.next()) |blot| {
        const bend = 0.12 * trig.sin(blots.grain + cyborg_ink.float(blot.index));
        const per_half = 1 / blot.half;
        const per_wide = 1 / blot.wide;
        var j: f64 = -5;
        while (j <= 5) : (j += 1) {
            const down = j * per_wide;
            var noise: soft.Row = .init(j * 1.6 + blots.grain, @intFromFloat(blots.grain));
            var i: f64 = -9;
            while (i <= 9) : (i += 1) {
                const across = i * per_half;
                const square = across * across + down * down;
                // the noise pulls it in by .55 at most
                if (square > 1.55 * 1.55) continue;
                const out = @sqrt(square) + (noise.at(blot.far + i) - 0.5) * 1.1;
                if (out >= 1) continue;
                const place = torn.turned(blot.far + i, blot.aside + i * bend + j);
                const x = number.half_even(place[0]);
                const y = number.half_even(place[1]);
                var row = mark.row(y);
                if (!row.keeps(x)) continue;
                // its lower lip in the picture, whichever way it runs
                const sunk = if (upright) i * torn.look[1] else j;
                pen.put(x, y, earth(torn.level, out, sunk));
            }
        }
    }
}

fn turned(torn: Scar, far: f64, aside: f64) [2]f64 {
    if (torn.look[0] == 0) return .{ aside, far * torn.look[1] };
    return .{ far * torn.look[0], aside };
}

fn earth(level: u2, out: f64, sunk: f64) Color {
    const deep = out < 0.62;
    const lip: Color = if (sunk < 1) .wine else .green;
    const rim: Color = if (out > 0.9 and sunk > 0) .wine else .green;
    const charred: Color = if (out < 0.45) .ink else .wine;
    const over: Color = if (sunk > 0) .wine else .green;
    return switch (level) {
        0 => unreachable,
        1 => if (deep) .green else rim,
        2 => if (deep) lip else .green,
        3 => if (deep) charred else over,
    };
}

/// level 3: every second blot burns, the fires stand in the grass
pub fn fires(torn: Scar, pen: anytype, age: u32, seed: u32) void {
    var blots: Blots = .init(torn, seed);
    while (blots.next()) |blot| {
        const i = blot.index;
        if (i % 2 != 0 or age < i) continue;
        const place = torn.turned(blot.far, blot.aside);
        struck_foe.burning(pen, .{ torn.at[0] + place[0], torn.at[1] + place[1] + 2 }, .{
            .high = 3 + cyborg_ink.float(i % 3),
            .life = 18 + 5 * i,
        }, age - i, crumbs.part_seed(seed, i + 2));
    }
}

// of a scar 56 px long: at level 3 a blot takes 12 px at least
const last_blot = 4;
pub const fires_life = last_blot + 18 + 5 * last_blot + struck_foe.ash_life;

// one torn blot after the other, no two alike
const Blots = struct {
    rolls: number.Rolls,
    level: f64,
    long: f64,
    grain: f64,
    far: f64 = 0,
    count: u32 = 0,

    // `half` its length
    const Blot = struct { far: f64, aside: f64, half: f64, wide: f64, index: u32 };

    fn init(torn: Scar, seed: u32) Blots {
        var rolls: number.Rolls = .init(crumbs.part_seed(seed, 0));
        const grain = cyborg_ink.float(rolls.below(99));
        const level = cyborg_ink.float(torn.level);
        return .{ .rolls = rolls, .level = level, .long = torn.long, .grain = grain };
    }

    fn next(blots: *Blots) ?Blot {
        if (blots.count > 0) blots.far += blots.rolls.between(3, 11);
        if (blots.far >= blots.long - 3) return null;
        const half = blots.rolls.between(3, 6.5) + 0.5 * blots.level;
        const wide = blots.rolls.between(1.1, 1.9) + 0.3 * blots.level;
        const aside = blots.rolls.between(-2.6, 2.6);
        const blot: Blot = .{
            .far = blots.far + half,
            .aside = aside,
            .half = half,
            .wide = wide,
            .index = blots.count,
        };
        blots.far += 2 * half;
        blots.count += 1;
        return blot;
    }
};

const here: [2]f64 = .{ 60.4, 70.7 };

test "scar: it keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..fires_life) |n| for (1..4) |l| {
        const age: u32 = @intCast(n);
        const torn: Scar = .{
            .at = here,
            .look = .{ 1, 0 },
            .long = 26 + 10 * cyborg_ink.float(l),
            .level = @intCast(l),
        };
        torn.draw(pen, age, 9);
        if (l == 3) torn.fires(pen, age, 9);
    };
    try std.testing.expectEqual(@as(u64, 3291918800279593200), sum);
}

test "scar: over at its time, its fires too, in all four looks" {
    const t = std.testing;
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| for (0..200) |n| {
        const seed: u32 = @intCast(n);
        var sum: u64 = 0;
        const pen: PxSum = .{ .sum = &sum };
        const torn: Scar = .{ .at = here, .look = look, .long = 56, .level = 3 };
        torn.draw(pen, life, seed);
        torn.fires(pen, fires_life, seed);
        try t.expectEqual(0, sum);
        torn.draw(pen, 0, seed);
        try t.expect(sum != 0);
    };
}
