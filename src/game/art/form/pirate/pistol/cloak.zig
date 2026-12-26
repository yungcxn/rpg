//! his coat torn open in the whirl, under his body, and the pistols he throws away out of it

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Apart = @import("Apart.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Tumble = @import("Tumble.zig");
const Turns = @import("Turns.zig");
const stamp = @import("stamp.zig");
const coin = @import("coin.zig");
const underfoot = @import("underfoot.zig");
const firearm = @import("firearm.zig");
const Color = palette.Color;

pub const widest = 24;

pub const Coat = struct {
    feet: [2]f64,
    /// px it is open to each side, up to `widest`
    half: i32,
    level: u2,
    /// his back to the view: cloth, no pistols
    behind: bool = false,
};

/// lit by the hour; `t`: strip frames, any count, its hem waves
pub fn draw(on: anytype, cloak: Coat, t: u32) void {
    if (cloak.half <= 0) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const spot = scraps_shape.spot(pen, cloak.feet);
    var apart: Apart = undefined;
    const shape = apart.begin(spot.at, widest + 2);
    const time = cyborg_ink.float(t);
    const per_half = 1 / cyborg_ink.float(cloak.half);
    const shifts: i32 = @intCast(t % 2);
    var column = -cloak.half;
    while (column <= cloak.half) : (column += 1) {
        const x = cyborg_ink.float(column);
        const k = @abs(x) * per_half;
        const beats = trig.sin(time * 0.9 + @as(f64, if (column > 0) 1 else -1));
        const over: i32 = @intFromFloat(number.half_even(2 * k + 2.4 * k * beats));
        const waves = number.half_even(2 * k * trig.sin(x * 0.62 + time * 1.7));
        const under: i32 = @intFromFloat(number.half_even(5 * k * k) + waves);
        const top = -14 + over;
        const hem = -1 - under;
        const out: i32 = @intCast(@abs(column));
        const fold = out == 8 + shifts or out == 15;
        const lining: Color = if (fold) .ink else .wine;
        const cloth: Color = if (fold) .wine else .red;
        const middle = if (cloak.behind) cloth else lining;
        var y = top;
        while (y <= hem) : (y += 1) {
            const rim = y >= hem - 1 or y <= top or out > cloak.half - 2;
            const edge: Color = if (cloak.level > 1 and y == hem) .sand else .red;
            shape.put(x, cyborg_ink.float(y), if (rim) edge else middle);
        }
    }
    apart.lay(spot.pen);
    if (cloak.behind) return;
    for ([2]f64{ -1, 1 }) |side| firearm.draw(on, .{
        .kind = firearm.of_coat(cloak.level),
        .hand = .{
            spot.at[0] + side * cyborg_ink.float(cloak.half - 7),
            spot.at[1] - 9,
        },
        .degrees = 90 - 25 * side,
    });
}

/// a pistol shot empty and thrown away, under the skull
pub const Thrown = struct {
    feet: [2]f64,
    /// the way his arm shows: a unit vector on the field, one of the four
    way: [2]f64,
    level: u2,
    /// 0 his sword hand, 1 the other; which beat of the whirl: no two lie on one line
    hand: u1,
    beat: u32,
};

pub const thrown_life = 35;
// out of the hand fast, then this many frames later as slow as it is heavy
const fast_for = 3;
const fast = 6;

pub fn thrown(pen: anytype, gun: *const Thrown, which: crumbs.Which, age: u32, seed: u32) void {
    if (age >= thrown_life) return;
    const place = flung(gun, age, seed).after(which, age + 1) orelse return;
    const picture = &pictures[gun.level - 1][way_index(gun.way)];
    place.lay(cyborg_ink.in_light(pen, &.{}), picture);
}

/// under it as it flies, flat
pub fn thrown_shade(pen: anytype, gun: *const Thrown, age: u32, seed: u32) void {
    if (age >= thrown_life) return;
    const place = flung(gun, age, seed).flight.after(age + 1);
    if (place.lain != null or place.up >= underfoot.highest) return;
    underfoot.oval(pen, place.at, 6);
}

fn flung(gun: *const Thrown, age: u32, seed: u32) Tumble {
    var rolls: number.Rolls = .init(seed);
    const slow = rolls.between(1, 2.2);
    const quick = age < fast_for;
    const ahead: f64 = 15 + if (quick) 0 else fast_for * (fast - slow);
    const off = coin.thrown(gun.way, ahead, 0);
    const line = 2 + 3 * @as(u32, gun.hand) + gun.beat % 3 * 2;
    return .{
        .flight = .{
            .at = .{ gun.feet[0] + off[0], gun.feet[1] + off[1] + cyborg_ink.float(line) },
            .up = 13,
            .drift = coin.thrown(gun.way, if (quick) fast else slow, 0.2),
            .rise = 3.3,
            .falls = 0.92,
            .bounce = .{ .from = Tumble.bounce.from, .back = 0.25, .on = Tumble.bounce.on },
        },
        .spin = if (gun.way[0] + gun.way[1] < 0) -0.4 else 0.4,
        .rest = 20,
    };
}

const ways = [4][2]f64{ .{ 1, 0 }, .{ 0, 1 }, .{ -1, 0 }, .{ 0, -1 } };

fn way_index(way: [2]f64) usize {
    if (way[0] != 0) return if (way[0] > 0) 0 else 2;
    return if (way[1] > 0) 1 else 3;
}

// up to 35 of them are in the air at once: by level and way each is drawn before, not each frame
const pictures = drawn: {
    @setEvalBranchQuota(4_000_000);
    var out: [3][4]Turns = undefined;
    for (&out, 1..) |*of_level, level| for (of_level, ways) |*picture, way| {
        var grid: stamp.Grid(gun_reach) = .{ .cells = @splat(@splat(.clear)) };
        firearm.draw(&grid, .{
            .kind = firearm.of_coat(level),
            .hand = .{ 0, 0 },
            .degrees = std.math.radiansToDegrees(trig.atan2(way[1], way[0])),
        });
        picture.* = .of(&grid.cells, @splat(gun_reach));
    };
    break :drawn out;
};
// px from his hand no px of a pistol is
const gun_reach = 30;

test "cloak: coat and thrown pistols keep the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for (0..thrown_life) |n| {
        const t: u32 = @intCast(n);
        for ([_]bool{ false, true }) |behind| draw(pen, .{
            .feet = .{ 60.4, 70.6 },
            .half = 1 + @as(i32, @intCast(n % widest)),
            .level = @intCast(level),
            .behind = behind,
        }, t);
        for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
            const gun: Thrown = .{
                .feet = .{ 60.4, 70.6 },
                .way = way,
                .level = @intCast(level),
                .hand = 1,
                .beat = 2,
            };
            for ([_]crumbs.Which{ .flying, .lying }) |which| thrown(pen, &gun, which, t, 5);
        }
    };
    try std.testing.expectEqual(@as(u64, 17615020907673564841), sum);
}

test "cloak: a thrown pistol goes on where it was as it slows, and is gone at its time" {
    const t = std.testing;
    const Middle = struct {
        sum: *f64,
        count: *f64,
        pub fn put(self: @This(), x: f64, _: f64, _: Color) void {
            self.sum.* += x;
            self.count.* += 1;
        }
    };
    const gun: Thrown = .{ .feet = .{ 0, 70 }, .way = .{ 1, 0 }, .level = 3, .hand = 0, .beat = 1 };
    var last: f64 = 0;
    for (0..thrown_life) |age| {
        var sum: f64 = 0;
        var count: f64 = 0;
        const pen: Middle = .{ .sum = &sum, .count = &count };
        for ([_]crumbs.Which{ .flying, .lying }) |which| thrown(pen, &gun, which, @intCast(age), 9);
        if (age == thrown_life - 1) try t.expect(count > 0);
        if (count == 0) continue;
        if (age > 0) try t.expect(sum / count > last - 10 and sum / count < last + 16);
        last = sum / count;
    }
    var none: f64 = 0;
    thrown(Middle{ .sum = &none, .count = &none }, &gun, .lying, thrown_life, 9);
    try t.expectEqual(0, none);
}
