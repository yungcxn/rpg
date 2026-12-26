//! the ground gives in along the x and takes the foe: a pit of an x, and what lay in it comes up

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const fire_glow = @import("../gun/piece/fire_glow.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const brush = @import("brush.zig");
const coin = @import("coin.zig");
const stamp = @import("stamp.zig");
const underfoot = @import("underfoot.zig");
const Tumble = @import("Tumble.zig");
const Turns = @import("Turns.zig");
const Color = palette.Color;

pub const Dug = struct {
    /// the ground under the foe
    at: [2]f64,
    /// away from him who shot
    look: [2]f64,
    /// a skull, a thigh bone; 4: a cup and a coin too
    things: u3 = 2,

    fn thrown(grave: *const Dug, i: usize) Tumble {
        const thing = &heap[i];
        return .{
            .flight = .{
                .at = grave.mouth(thing.ahead, 1),
                .up = 3,
                .drift = coin.thrown(grave.look, thing.along * far, thing.aside),
                .rise = thing.rise,
                .falls = 0.38,
                .bounce = Tumble.bounce,
            },
            .spin = if (grave.look[0] < 0) -thing.spin else thing.spin,
            .rest = 18,
        };
    }

    fn mouth(grave: *const Dug, ahead: f64, down: f64) [2]f64 {
        return .{
            grave.at[0] + ahead * grave.look[0],
            grave.at[1] + ahead * grave.look[1] + down,
        };
    }
};

// what the strips open under a foe
const size = 0.95;
const far = 0.9;

const Loot = struct { ahead: f64, along: f64, aside: f64, rise: f64, spin: f64 };
const heap = [_]Loot{
    .{ .ahead = 0, .along = 0.9, .aside = -0.1, .rise = 4.4, .spin = 0 },
    .{ .ahead = 6, .along = 2.3, .aside = 0.12, .rise = 3.2, .spin = 0.18 },
    .{ .ahead = 4, .along = 1.6, .aside = 0.1, .rise = 3.8, .spin = 0.14 },
};

/// strip frames the pit is open, the last 7 it closes
const pit_life = 23;
const closes_from = 16;
// px from its middle no shade falls
const pit_half = 23 * size;

/// flat, behind all that stands
pub fn pit(on: anytype, at: [2]f64, age: u32, seed: u32) void {
    if (age >= pit_life) return;
    var rolls: number.Rolls = .init(seed);
    const grain: i32 = rolls.below(90);
    const k = cyborg_ink.float(age);
    const closed = @max(0, k - closes_from) * (1.0 / 7.0);
    const half = 25 * size * @min(1, 0.55 + k * 0.15) * (1 - closed);
    const spot = scraps_shape.spot(cyborg_ink.in_light(on, &.{}), at);
    var grid: stamp.Grid(reach) = undefined;
    grid.begin();
    cross(&grid, half + 2, 11, .rust, grain);
    cross(&grid, half, 7.5, .ink, grain);
    if (age < 15) {
        const gold: Deep = .{ .grid = &grid, .heart = half * 0.3 };
        const shrinks = 1 - @max(0, k - 8) * 0.1;
        for ([2]f64{ 1, -1 }) |slope| brush.stroke(gold, .{
            .slope = slope,
            .half = half * 0.6 * shrinks,
            .thick = 2.4,
            .tones = @splat(.sand),
            .flat = 0.5,
        });
    }
    stamp.edge(&grid.cells);
    stamp.put_burning(spot, on, &.{ .sand, .orange }, &grid.cells);
}

fn cross(pen: anytype, half: f64, thick: f64, color: Color, grain: i32) void {
    for ([2]i32{ 1, -1 }) |way| brush.stroke(pen, .{
        .slope = cyborg_ink.float(way),
        .half = half,
        .thick = thick,
        .tones = @splat(color),
        .seed = grain + way,
        .flat = 0.5,
    });
}

const reach = 30;
// what shines out of the dark, 2 px down in it and nowhere else
const Deep = struct {
    grid: *stamp.Grid(reach),
    heart: f64,

    pub fn put(deep: Deep, x: f64, y: f64, _: Color) void {
        const cell = deep.grid.at(x, number.half_even(y) + 2);
        if (cell.* != .ink) return;
        cell.* = if (@abs(number.half_even(x)) < deep.heart) .sand else .orange;
    }
};

const skull = stamp.inked(&.{
    "..WWWWWW..",
    ".WWWWWWWW.",
    "WWWWWWWWWy",
    "WWWWWWWWWy",
    "WkkkWWkkky",
    "WkskWWksky",
    "WWkkWWkkyy",
    ".WWWkkWWy.",
    "..WWWWWy..",
    "..WkWkWy..",
    "..WkWkWy..",
});
const thigh = stamp.inked(&.{
    ".WW........WW.",
    "WWWW......WWWW",
    "WWWWWWWWWWWWWy",
    ".WWWWWWWWWWWy.",
    "WWWyyyyyyyWWWy",
    "WWy........Wyy",
    ".y..........y.",
});
const cup = stamp.inked(&.{
    "Wssssssso",
    "sWsssssoo",
    ".sWsssoo.",
    ".sWsssoo.",
    "..sssoo..",
    "...soo...",
    "....o....",
    "...sso...",
    "..Wssoo..",
});

const pictures = [_]Turns{
    .of(&skull, stamp.middle_of(&skull)),
    .of(&thigh, stamp.middle_of(&thigh)),
    .of(&cup, stamp.middle_of(&cup)),
};

/// strip frames after the pit opens
pub const throws_after = 8;
pub const loot_life = 60;

/// from `throws_after` on: up out of the pit, away from the thief
pub fn loot(on: anytype, grave: *const Dug, which: crumbs.Which, age: u32) void {
    if (age >= loot_life) return;
    const pen = cyborg_ink.in_light(on, &.{});
    for (pictures[0..@min(grave.things, pictures.len)], 0..) |*picture, i| {
        const place = grave.thrown(i).after(which, age + 1) orelse continue;
        place.lay(pen, picture);
    }
    if (grave.things < 4) return;
    coin.toss(on, &.{
        .flight = .{
            .at = grave.mouth(5, 2),
            .up = 3,
            .drift = coin.thrown(grave.look, 2.3 * far, -0.12),
            .rise = 3.5,
            .falls = 0.27,
            .bounce = coin.bounce,
        },
        .radius = 4,
        .rest = 18,
        .spin = 0.5,
    }, which, age);
}

/// under what flies of it, flat, but over the open pit
pub fn loot_shade(on: anytype, grave: *const Dug, age: u32) void {
    if (age >= loot_life) return;
    const open = age + throws_after < pit_life;
    for (0..@min(grave.things, heap.len)) |i| {
        const place = grave.thrown(i).flight.after(age + 1);
        if (place.lain != null or place.up >= underfoot.highest) continue;
        const over_pit = @abs(place.at[0] - grave.at[0]) < pit_half + 6 and
            @abs(place.at[1] - grave.at[1]) < pit_half * 0.5 + 6;
        if (!open or !over_pit) underfoot.oval(on, place.at, if (i == 0) 6 else 7);
    }
}

/// what flies as the pit opens, `thrown` as it throws; `turf` is the ground's own shade
pub const Earth = enum(u2) { turf, clods, crumbs, thrown };
pub const earth_life = 68;

pub fn earth(
    pen: anytype,
    at: [2]f64,
    what: Earth,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    if (age >= earth_life) return;
    var how: crumbs.Throw = switch (what) {
        .turf => .{ .kind = .turf, .count = 7, .power = 2.09, .lift = 1.65, .life = 22 },
        .clods => .{ .kind = .dirt, .count = 8, .power = 1.87, .lift = 2.09, .life = 22 },
        .crumbs => .{ .kind = .dirt, .count = 6, .power = 2.2, .up = 2, .lift = 2, .life = 24 },
        .thrown => .{ .kind = .dirt, .count = 3, .power = 1.6, .up = 4, .lift = 2.4, .life = 24 },
    };
    how.rest = ([4]u32{ 24, 30, 10, 10 })[@backingInt(what)];
    crumbs.draw(pen, at, how, which, age + 1, crumbs.part_seed(seed, @backingInt(what)));
}

pub const glow_life = 6;

/// as it throws: flat, under all
pub fn glow(pen: anytype, at: [2]f64, age: u32) void {
    const shine: fire_glow.Glow = .{
        .at = at,
        .radius = 38 * size,
        .color = .sand,
        .life = glow_life,
    };
    fire_glow.draw(pen, shine, age);
}

const here: [2]f64 = .{ 60.4, 70.6 };

test "grave: pit, loot and earth keep the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..earth_life) |n| for ([_]crumbs.Which{ .lying, .flying }) |which| {
        const age: u32 = @intCast(n);
        pit(pen, here, age, 5);
        glow(pen, here, age);
        for ([_]u3{ 2, 4 }) |things| for ([_]f64{ 1, -1 }) |look| {
            const grave: Dug = .{ .at = here, .look = .{ look, 0 }, .things = things };
            loot(pen, &grave, which, age);
        };
        for (std.enums.values(Earth)) |what| earth(pen, here, what, which, age, 5);
    };
    try std.testing.expectEqual(@as(u64, 11258435344848481177), sum);
}

test "grave: all of it is over at its time and not a frame sooner, every look" {
    const t = std.testing;
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| {
        var last = [2]u32{ 0, 0 };
        const grave: Dug = .{ .at = here, .look = look, .things = 4 };
        for (0..60) |n| {
            var sums = [2]u64{ 0, 0 };
            const age: u32 = @intCast(n);
            loot(PxSum{ .sum = &sums[0] }, &grave, .lying, age);
            pit(PxSum{ .sum = &sums[1] }, here, age, 5);
            for (&last, sums) |*seen, sum| {
                if (sum != 0) seen.* = age;
            }
        }
        try t.expectEqual([2]u32{ loot_life - 1, pit_life - 1 }, last);
    }
}
