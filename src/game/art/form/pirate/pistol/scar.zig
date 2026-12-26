//! where a ball went into the turf: a short slant tear, dark in its middle, clods and grass off it

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const soft = @import("../gun/piece/soft.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const stamp = @import("stamp.zig");
const Color = palette.Color;

/// `ball`: a shot that met nobody; `stray`: the lead beside a foe under the skull, up to 9 px off
/// him and 3 before him
pub const Torn = enum { ball, stray };

pub const Tear = struct {
    at: [2]f64,
    /// the way of the ball, one of the four
    look: [2]f64,
    level: u2,
    torn: Torn = .ball,

    fn stays(scar: *const Tear) u32 {
        return switch (scar.torn) {
            .ball => 34,
            .stray => 16,
        };
    }

    /// strip frames, the last 8 the grass takes it back
    pub fn life(scar: *const Tear) u32 {
        return scar.stays() + 9;
    }
};

const reach = 14;

/// flat on the ground, all of it the ground's own shades
pub fn draw(on: anytype, scar: *const Tear, age: u32, seed: u32) void {
    if (age >= scar.life()) return;
    var rolls: number.Rolls = .init(seed);
    const grain: u32 = rolls.below(90);
    const share: f64 = if (scar.torn == .ball) 0.6 else 0.5;
    const half = ([3]f64{ 7, 9, 12 })[scar.level - 1] * share;
    const wide = ([3]f64{ 1.7, 2.2, 2.7 })[scar.level - 1];
    const gone = cyborg_ink.float(age -| scar.stays()) * 0.125;
    const upright = scar.look[0] == 0;
    const slant = 0.45 * if (upright) 1 else scar.look[0];
    const per_half = 1 / half;
    var grid: stamp.Grid(reach) = undefined;
    grid.begin();
    const ends: i32 = @intFromFloat(number.half_even(half) + 1);
    var a = -ends;
    while (a <= ends) : (a += 1) {
        const along = cyborg_ink.float(a);
        const q = @abs(along) * per_half;
        if (q >= 1) continue;
        const middle = along * slant + 3 * soft.at(along * 0.7, @floatFromInt(grain), 3) - 1.5;
        var b: i32 = -4;
        while (b <= 4) : (b += 1) {
            const ragged = 1.6 * (number.soft_noise(a, b, grain) - 0.5);
            const thick = wide * (1 - q * q) + ragged;
            const aside = cyborg_ink.float(b);
            if (@abs(aside) >= thick) continue;
            if (number.noise(@divFloor(a, 2), b, grain) <= gone) continue;
            const down = middle + aside * 0.8;
            const color: Color = if (b > 0 and thick > 1.4) .navy else .wine;
            const place = if (upright) .{ down, along * scar.look[1] } else .{ along, down };
            grid.put(place[0], place[1], color);
        }
    }
    const pen = scraps_shape.spot(cyborg_ink.in_light(on, &.{}), scar.at);
    for (grid.cells[1..], grid.cells[0 .. grid.cells.len - 1]) |*row, *over| {
        for (row, over) |*cell, above| {
            if (cell.* == .clear and above != .clear and above != .green) cell.* = .green;
        }
    }
    stamp.put(pen, &grid.cells);
}

/// `turf` is the ground's own shade
pub const Earth = enum(u1) { clods, turf };
pub const earth_life = 46;

pub fn earth(
    pen: anytype,
    scar: *const Tear,
    what: Earth,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    if (age >= earth_life) return;
    const ball = scar.torn == .ball;
    const how: crumbs.Throw = switch (what) {
        .clods => .{
            .kind = .dirt,
            .count = if (ball) 7 else 5,
            .power = if (ball) 1.8 else 1.3,
            .lift = if (ball) 2 else 2.9,
            .life = if (ball) 22 else 20,
            .rest = if (ball) 20 else 10,
        },
        .turf => .{
            .kind = .turf,
            .count = if (ball) 6 else 4,
            .power = if (ball) 1.8 else 1.6,
            .lift = if (ball) 1.6 else 2,
            .life = if (ball) 22 else 18,
            .rest = if (ball) 18 else 9,
        },
    };
    crumbs.draw(pen, scar.at, how, which, age + 1, crumbs.part_seed(seed, @backingInt(what)));
}

fn test_scar(look: [2]f64, level: usize, torn: Torn) Tear {
    return .{ .at = .{ 60.4, 70.6 }, .look = look, .level = @intCast(level), .torn = torn };
}

test "scar: tear and earth keep the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for ([_]Torn{ .ball, .stray }) |torn| for (1..4) |level| for (0..earth_life) |n| {
        const age: u32 = @intCast(n);
        for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
            draw(pen, &test_scar(look, level, torn), age, 5);
        }
        for ([_]Earth{ .clods, .turf }) |what| {
            earth(pen, &test_scar(.{ 1, 0 }, level, torn), what, .flying, age, 5);
        }
    };
    try std.testing.expectEqual(@as(u64, 6234673835258311719), sum);
}

test "scar: whole while it stays, then less every frame, gone at its time" {
    const t = std.testing;
    const Count = struct {
        px: *usize,
        pub fn put(count: @This(), _: f64, _: f64, _: Color) void {
            count.px.* += 1;
        }
    };
    for ([_]Torn{ .ball, .stray }) |torn| for (0..50) |seed| {
        const scar = test_scar(.{ 0, 1 }, 3, torn);
        var last: usize = 0;
        for (scar.stays()..scar.life() + 1) |age| {
            var px: usize = 0;
            draw(Count{ .px = &px }, &scar, @intCast(age), @intCast(seed));
            if (age > scar.stays()) try t.expect(px <= last);
            last = px;
        }
        try t.expectEqual(0, last);
    };
}
