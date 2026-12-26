//! one coin: thick, it turns; thrown it bounces, lies flat, glints and blinks away

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Hurl = @import("Hurl.zig");
const stamp = @import("stamp.zig");
const underfoot = @import("underfoot.zig");
const Color = palette.Color;

const largest = 4;
const span = 2 * largest + 3;
const middle = largest + 1;
const Cells = [span][span]Color;

// how wide a coin of 3 px looks, a sixth of a turn each
const turns = [6]f64{ 3, 2.6, 1.7, 0.6, 1.7, 2.6 };

/// `turn` counts sixths of a turn; `radius` 1 to `largest` px; `dull`: struck or bones, no gold
pub fn disc(spot: anytype, turn: u32, radius: u3, dull: bool) void {
    const discs = comptime blk: {
        @setEvalBranchQuota(200_000);
        var out: [2][largest][turns.len]Cells = undefined;
        for (&out[0], &out[1], 1..) |*golden, *dulls, r| {
            for (golden, dulls, turns) |*cells, *other, wide| {
                cells.* = turned(r, wide * r / 3.0);
                other.* = dulled(cells.*);
            }
        }
        break :blk out;
    };
    stamp.put(spot, &discs[@intFromBool(dull)][radius - 1][turn % turns.len]);
}

/// flat on the ground
fn flat(spot: anytype, radius: u3, dull: bool) void {
    const flats = comptime blk: {
        @setEvalBranchQuota(100_000);
        var out: [largest][2]Cells = undefined;
        for (&out, 1..) |*of_radius, r| for (of_radius, 0..) |*cells, gold| {
            cells.* = laid(r, gold == 0);
            if (gold == 1) cells.* = dulled(cells.*);
        };
        break :blk out;
    };
    stamp.put(spot, &flats[radius - 1][@intFromBool(dull)]);
}

fn turned(comptime r: i32, comptime wide: f64) Cells {
    var cells: Cells = @splat(@splat(.clear));
    for (&cells, 0..) |*row, j| for (row, 0..) |*cell, i| {
        const x = @as(i32, i) - middle;
        const y = @as(i32, j) - middle;
        if (@abs(y) > r or @abs(x) > r) continue;
        if (wide < 1) {
            if (x == 0) cell.* = if (y < 0) .snow else .sand;
            if (x == 1 and @abs(y) < r) cell.* = .orange;
            continue;
        }
        const across = cyborg_ink.float(x) / (wide + 0.3);
        const down = cyborg_ink.float(y) / (cyborg_ink.float(r) + 0.3);
        const out = across * across + down * down;
        if (out > 1) continue;
        cell.* = if (out > 0.5 and x + y < -1) .snow else .sand;
        if (out > 0.5 and x + y > 0) cell.* = .orange;
    };
    if (wide > 2) {
        cells[middle][middle] = .rust;
        cells[middle - 1][middle] = .orange;
    }
    stamp.edge(&cells);
    return cells;
}

fn laid(comptime r: i32, comptime lit: bool) Cells {
    var cells: Cells = @splat(@splat(.clear));
    for (cells[middle - 1 .. middle + 2], [3]i32{ -1, 0, 1 }) |*row, y| for (row, 0..) |*cell, i| {
        const x = @as(i32, i) - middle;
        if (2 * @abs(x) + 3 * @abs(y) > 2 * r + 1) continue;
        cell.* = if (y > 0) .orange else .sand;
        if (lit and x < -1 and y < 0) cell.* = .snow;
    };
    stamp.edge(&cells);
    return cells;
}

fn dulled(gold: Cells) Cells {
    var cells = gold;
    for (&cells) |*row| for (row) |*cell| switch (cell.*) {
        .snow, .sand => cell.* = .rust,
        .orange, .rust => cell.* = .wine,
        .clear, .ink, .wine, .navy, .red, .green => {},
        .lime, .purple, .blue, .pink, .sky, .peach => {},
    };
    return cells;
}

/// a glint, `far` px to each side
pub fn twinkle(pen: anytype, far: i32) void {
    var i = -far;
    while (i <= far) : (i += 1) {
        pen.put(cyborg_ink.float(i), 0, .snow);
        if (i != 0) pen.put(0, cyborg_ink.float(i), .snow);
    }
    if (far <= 2) return;
    for ([2]f64{ -1, 1 }) |x| for ([2]f64{ -1, 1 }) |y| pen.put(x, y, .sand);
}

pub const Toss = struct {
    flight: Hurl,
    radius: u3 = 2,
    /// strip frames it lies, the last 14 it blinks
    rest: u32,
    /// sixths of a turn a frame
    spin: f64,
    /// which sixth it is thrown with: 0 to 5
    turn: u32 = 0,
    dull: bool = false,
};

/// what a coin keeps as it comes down
pub const bounce: Hurl.Bounce = .{ .from = 1.2, .back = 0.42, .on = 0.55 };
pub const stays: Hurl.Bounce = .{ .from = std.math.inf(f64), .back = 0, .on = 0 };

/// over the field and on it; gold shines by itself, what is dull has the light of the hour
pub fn toss(on: anytype, how: *const Toss, which: crumbs.Which, age: u32) void {
    const steps = age + 1;
    const place = how.flight.after(steps);
    // on the frame it comes down it is still drawn as it flew
    const lies = (place.lain orelse 0) > 0;
    const shown = if (lies) which == .lying else flies: {
        var above = place;
        above.lain = null;
        break :flies above.shown(which);
    };
    if (!shown) return;
    const pen = if (how.dull) cyborg_ink.in_light(on, &.{}) else on;
    const x = number.half_even(place.at[0]);
    if (!lies) {
        const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
            x, number.half_even(place.at[1] + 1) - number.half_even(place.up),
        } };
        const sixths: u32 = @intFromFloat(cyborg_ink.float(steps + how.turn) * how.spin);
        return disc(spot, sixths, how.radius, how.dull);
    }
    const lain = place.lain.?;
    if (lain > how.rest or (lain + 14 > how.rest and lain % 4 < 2)) return;
    flat(scraps_shape.spot(pen, place.at), how.radius, how.dull);
    if (how.dull) return;
    // no two lying apart glint at once
    const beat = @mod(@as(i32, @intCast(lain)) + @as(i32, @intFromFloat(place.at[0])) * 7, 34);
    if (beat >= 6) return;
    const far = ([6]i32{ 1, 2, 3, 3, 2, 1 })[@intCast(beat)];
    const glint: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        x, number.half_even(place.at[1] + 1) - 2,
    } };
    twinkle(glint, far);
}

/// what an open x pays: a cluster up and away; `up` at most `pay_height` px
pub const pay_life = 95;
const pay_height = 48;

/// `look`: the way of the shot
pub fn pay(
    pen: anytype,
    at: [2]f64,
    up: f64,
    count: u32,
    look: [2]f64,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    if (age < pay_life) paid(pen, at, up, count, look, which, age, seed);
}

fn paid(
    pen: anytype,
    at: [2]f64,
    up: f64,
    count: u32,
    look: [2]f64,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    var rolls: number.Rolls = .init(seed);
    for (0..count) |i| toss(pen, &payed(&rolls, at, up, look, @intCast(i)), which, age);
}

/// under what flies of it, flat
pub fn pay_shade(
    pen: anytype,
    at: [2]f64,
    up: f64,
    count: u32,
    look: [2]f64,
    age: u32,
    seed: u32,
) void {
    var rolls: number.Rolls = .init(seed);
    for (0..count) |i| shade(pen, &payed(&rolls, at, up, look, @intCast(i)), age);
}

// the coin after the ones before it: each takes its share of the dice
fn payed(rolls: *number.Rolls, at: [2]f64, up: f64, look: [2]f64, i: u32) Toss {
    const third = cyborg_ink.float(i % 3);
    const far = 0.3 + 0.55 * cyborg_ink.float(i % 4);
    const along = far + rolls.between(-0.2, 0.2);
    const aside = rolls.between(-0.25, 0.3);
    return .{
        .flight = .{
            .at = .{ at[0] + (third - 1) * 3, at[1] + 1 + third },
            .up = up + cyborg_ink.float(i % 2) * 3,
            .drift = thrown(look, along, aside),
            .rise = 3.2 + 0.5 * third,
            .falls = 0.31,
            .bounce = bounce,
        },
        .radius = if (i % 3 == 0) 3 else 2,
        .rest = 4 + 2 * i,
        .spin = 0.5 + 0.1 * third,
        .turn = rolls.below(6),
    };
}

/// the ground under it as it flies, flat
pub fn shade(pen: anytype, how: *const Toss, age: u32) void {
    const place = how.flight.after(age + 1);
    if ((place.lain orelse 0) > 0 or place.up >= underfoot.highest_coin) return;
    underfoot.oval(pen, .{ place.at[0], place.at[1] + 1 }, cyborg_ink.float(how.radius) + 1);
}

/// `along` the look and `aside` of it on the field, up and down it shorter as the eye sees it
pub fn thrown(look: [2]f64, along: f64, aside: f64) [2]f64 {
    if (look[0] != 0) return .{ look[0] * along, aside };
    return .{ aside, look[1] * along * 0.55 };
}

test "coin: thrown, bounced, lying and paid out it keeps the px compared with the strips" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..60) |n| for (1..5) |r| for ([_]bool{ false, true }) |dull| {
        toss(pen, &.{
            .flight = .{
                .at = .{ 40.3, 60.6 },
                .up = 8,
                .drift = .{ 1.2, 0.2 },
                .rise = 3,
                .falls = 0.3,
                .bounce = bounce,
            },
            .radius = @intCast(r),
            .rest = 30,
            .spin = 0.6,
            .dull = dull,
        }, if (n % 2 == 0) .flying else .lying, @intCast(n));
    };
    for (0..pay_life) |age| for ([_]crumbs.Which{ .flying, .lying }) |which| {
        pay(pen, .{ 60, 70 }, 9, 6, .{ 1, 0 }, which, @intCast(age), 3);
    };
    try std.testing.expectEqual(@as(u64, 17593153409516418), sum);
}

test "coin: whatever is paid is up at once and gone at its time, every look" {
    const t = std.testing;
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| for (0..50) |n| {
        const seed: u32 = @intCast(n);
        var sum: u64 = 0;
        const pen: PxSum = .{ .sum = &sum };
        pay(pen, .{ 60, 70 }, pay_height, 6, look, .flying, 0, seed);
        try t.expect(sum != 0);
        var last: u32 = 0;
        for (0..pay_life + 20) |age| {
            sum = 0;
            paid(pen, .{ 60, 70 }, pay_height, 6, look, .lying, @intCast(age), seed);
            if (sum != 0) last = @intCast(age);
        }
        try t.expectEqual(pay_life - 1, last);
    };
}
