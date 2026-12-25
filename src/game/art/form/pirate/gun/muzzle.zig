//! what leaves the swivel gun's mouth: each level's fire, its smoke, embers, light on the grass

// one shot is four drawings, from the back to the front: glow (flat on the grass), smoke, embers,
// fire. facing left is facing right turned over

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const number = @import("../../../base/number.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const soft = @import("piece/soft.zig");
const PxSum = @import("piece/PxSum.zig");
const Puff = @import("piece/Puff.zig");
const Ray = @import("piece/Ray.zig");
const crumbs = @import("piece/crumbs.zig");
const fire_glow = @import("piece/fire_glow.zig");
const Color = palette.Color;

pub const Shot = struct {
    // the mouth: the place on the field under it, its height over that. the fire hangs on it for
    // `hangs` frames, then it stays; the other three keep the place of the first frame
    at: [2]f64,
    up: f64,
    // the way the gun points in the picture, a unit vector, slant or not
    look: [2]f64,
    level: u2,
    size: f64 = 1,
};

/// how big a shot is by what it throws
pub const size = struct {
    pub const grape = 0.6;
    pub const chain = 0.62;
    pub const ball = [3]f64{ 0.9, 0.95, 1.05 };
    /// times this when he has dug in
    pub const braced = 1.1;
    pub const leap = 0.7;
};

pub const hangs = 3;
// strip frames by level
pub const fire_life = [3]u32{ 4, 6, 7 };
pub const smoke_life = [3]u32{ 22, 25, 28 };
pub const embers_life = [3]u32{ 12, 16, 25 };
pub const glow_life = [3]u32{ 4, 5, 6 };

const coldest_first = [_]Color{ .red, .orange, .sand, .snow };

pub fn fire(pen: anytype, shot: Shot, age: u32, seed: u32) void {
    if (age >= fire_life[shot.level - 1]) return;
    var rolls: number.Rolls = .init(seed);
    var scratch: Scratch = undefined;
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        number.half_even(shot.at[0]),
        number.half_even(shot.at[1] + 1) - number.half_even(shot.up),
    } };
    const flame: Flame = .{
        .scratch = &scratch,
        .apart = spot.apart(&scratch, Flame.reach),
        .over = if (shot.look[0] < 0) -1 else 1,
        .way = .{ @abs(shot.look[0]), shot.look[1] },
        .size = shot.size,
        .age = age,
        .roll = rolls.below(99),
    };
    switch (shot.level) {
        0 => unreachable,
        1 => flame.fan(),
        2 => flame.lance(),
        3 => flame.tongues(),
    }
    spot.edged(&scratch, .ink);
}

const Flame = struct {
    const reach = 58;

    scratch: *Scratch,
    apart: scraps_shape.Spot(*Scratch),
    // -1: turned over, he faces left
    over: f64,
    way: [2]f64,
    size: f64,
    age: u32,
    roll: u8,

    fn put(flame: Flame, px: Ray.Px, color: Color) void {
        flame.apart.put(px.x * flame.over, px.y, color);
    }

    fn held(flame: Flame, px: Ray.Px) ?Color {
        const row: usize = @intFromFloat(px.y + reach);
        const column: usize = @intFromFloat(px.x * flame.over + reach);
        if (!flame.scratch.drawn(row)) return null;
        const own = flame.scratch.px[row][column];
        return if (own == 0) null else @fromBackingInt(@intCast(own));
    }

    fn aimed(flame: Flame, degrees: f64) [2]f64 {
        const turn = std.math.degreesToRadians(degrees);
        return Ray.turned(flame.way, .{ trig.cos(turn), trig.sin(turn) });
    }

    /// level 1: seven ragged flames in a fan
    fn fan(flame: Flame) void {
        const grown = ([4]f64{ 9, 15, 12, 7 })[flame.age] * flame.size;
        const torn_to = cyborg_ink.float(flame.age) * 3 - 3;
        for (0..7) |i| {
            const place = cyborg_ink.float(i);
            const bent = cyborg_ink.float((i * 37 + flame.roll) % 13);
            const long = grown * (1 - @abs(place - 3) * 0.13);
            const share = 1 / long;
            const way = flame.aimed(place * 25 - 75 + bent);
            var ray: Ray = .init(way, torn_to, long, 2.6 * 1.5 * flame.size);
            while (ray.next()) |px| {
                const far = px.along * share;
                if (@abs(px.across) > 2.6 * flame.size * @sqrt(@max(0, 1 - far))) continue;
                const warm: Color = if (far < 0.75 and flame.age < 3) .sand else .orange;
                flame.put(px, if (far < 0.55 and flame.age < 2) .snow else warm);
            }
        }
    }

    /// level 2: one lance, four short jets to its sides as it starts
    fn lance(flame: Flame) void {
        const age = flame.age;
        const now = cyborg_ink.float(age);
        if (age < 3) {
            const share = 1 / (11 * flame.size);
            // the first of them lies over the later ones, the lance over them all
            for ([_]f64{ 118, -118, 64, -64 }) |degrees| {
                var ray: Ray = .init(flame.aimed(degrees), 0, 11 * flame.size, 2.1);
                while (ray.next()) |px| {
                    const thin = 2.1 * number.power(0.7, 1 - px.along * share);
                    if (@abs(px.across) > thin) continue;
                    flame.put(px, if (px.along < 5) .snow else .sand);
                }
            }
        }
        const long = ([6]f64{ 22, 38, 34, 24, 14, 8 })[age] * flame.size;
        const from = ([6]f64{ 0, 0, 6, 16, 25, 32 })[age] * flame.size;
        const wide = ([6]f64{ 4, 5.6, 4.6, 3.4, 2.2, 1.2 })[age] * flame.size;
        const share = 1 / long;
        const roll = cyborg_ink.float(flame.roll);
        var ray: Ray = .init(flame.way, from, from + long, wide * 1.45);
        while (ray.next()) |px| {
            const far = (px.along - from) * share;
            if (far > 1) continue;
            const body = wide * @min(1, far * 4 + 0.35) * number.power(0.6, 1 - far);
            const torn = soft.at(px.along * 0.7 + roll, px.across + now * 9, flame.roll);
            const out = @abs(px.across) / @max(0.1, body) + (torn - 0.45) * 0.9 * far;
            if (out > 1) continue;
            const warm: Color = if (out < 0.85) .sand else .orange;
            flame.put(px, if (out < 0.5 and age < 4) .snow else warm);
        }
    }

    /// level 3: five tongues that wind round each other and curl at their ends
    fn tongues(flame: Flame) void {
        const age = flame.age;
        const now = cyborg_ink.float(age);
        const grown = ([7]f64{ 20, 34, 42, 44, 42, 38, 32 })[age] * flame.size;
        const from = ([7]f64{ 0, 0, 0, 5, 13, 21, 28 })[age] * flame.size * 0.8;
        const wide = 4.2 * flame.size * (1.1 - now * 0.08);
        const roll = cyborg_ink.float(flame.roll);
        const gaps = (now - 3) * 0.13;
        for (0..5) |i| {
            const place = cyborg_ink.float(i);
            const aside = place - 2;
            const long = grown * (1 - @abs(aside) * 0.14);
            const share = 1 / long;
            var ray: Ray = .init(flame.aimed(aside * 11), from, long, 9.4 + wide);
            while (ray.next()) |px| {
                const far = px.along * share;
                const curl = aside * 3 * far * far;
                // it winds no farther than this: the sine is for the few px that may be in it
                if (@abs(px.across - curl) > 3.4 * far + wide) continue;
                const winds = trig.sin(far * 5 - now * 0.8 + place * 1.7) * 3.4 * far;
                const body = wide * number.power(0.55, 1 - far) * (0.5 + 0.7 * far);
                const off = @abs(px.across - (winds + curl));
                if (off > body) continue;
                if (age > 3) {
                    const torn = soft.at(
                        px.along * 0.6 + roll,
                        px.across * 0.8 + place * 7 - now,
                        @intCast(i),
                    );
                    if (torn < gaps) continue;
                }
                const cold: Color = if (off < body * 0.85 or age < 2) .orange else .red;
                const warm = off < body * 0.6 and far < 0.75 and age < 6;
                const outer: Color = if (warm) .sand else cold;
                const hot = off < body * 0.5 and far < 0.5 and age < 4;
                const color: Color = if (hot) .snow else outer;
                // the hotter px stays, whichever tongue it is of
                if (flame.held(px)) |under| if (heat(under) >= heat(color)) continue;
                flame.put(px, color);
            }
        }
    }
};

fn heat(color: Color) usize {
    return std.mem.indexOfScalar(Color, &coldest_first, color).?;
}

/// the smoke that rolls on ahead; only the ball's shot has it, and the first level's leap
pub fn smoke(on: anytype, shot: Shot, age: u32, seed: u32) void {
    const level = shot.level - 1;
    const pen = cyborg_ink.in_light(on, &.{});
    const count = ([3]usize{ 3, 5, 4 })[level];
    for (0..count) |i| {
        const place = cyborg_ink.float(i);
        const odd = cyborg_ink.float(i % 2);
        const Roll = struct { out: f64, sunk: f64, up: f64, radius: f64, drift: f64, rise: f64 };
        const roll: Roll = switch (shot.level) {
            0 => unreachable,
            1 => .{
                .out = 5 + 5 * place,
                .sunk = 6,
                .up = ([3]f64{ 0, 4, -2 })[i],
                .radius = 3.6 - place * 0.5,
                .drift = 0.9,
                .rise = ([3]f64{ 0.3, 0.7, 0.1 })[i],
            },
            2 => .{
                .out = 9 + 8 * place,
                .sunk = 8 + 7 * place,
                .up = ([5]f64{ 0, 3, -1, 2, 0 })[i],
                .radius = ([5]f64{ 4.4, 5, 4, 3, 2.2 })[i] * shot.size,
                .drift = 0.9 + 0.35 * place,
                .rise = 0.25 + 0.12 * odd,
            },
            3 => .{
                .out = 12 + 7 * place,
                .sunk = 9 + 6 * place,
                .up = ([4]f64{ 2, 7, 3, 9 })[i],
                .radius = 3.6 + odd,
                .drift = 1.3 - 0.2 * place,
                .rise = 0.9 + 0.2 * odd,
            },
        };
        const puff: Puff = .{
            .at = .{ shot.at[0] + shot.look[0] * roll.out, shot.at[1] },
            .up = shot.up - shot.look[1] * roll.sunk + roll.up,
            .radius = roll.radius,
            .ramp = ramps[level],
            .life = ([3]u8{ 17, 19, 20 })[level],
            .drift = .{ shot.look[0] * roll.drift, shot.look[1] * roll.drift },
            .rise = roll.rise,
            .grows = ([3]f64{ 1.3, 1.25, 1.2 })[level],
            .waits = @intCast(switch (shot.level) {
                0 => unreachable,
                1 => 3 + i,
                2 => 4 + i / 2,
                3 => 5 + i,
            }),
        };
        puff.draw(pen, age, crumbs.part_seed(seed, @intCast(i)));
    }
}

const ramps = [3][]const Color{
    &.{ .sky, .sky, .blue, .navy },
    &.{ .snow, .snow, .snow, .sky, .blue },
    &.{ .rust, .wine, .navy, .ink },
};

pub fn embers(pen: anytype, shot: Shot, age: u32, seed: u32) void {
    const level = shot.level - 1;
    crumbs.draw(pen, shot.at, .{
        .kind = .ember,
        .count = @intCast(number.count_of(([3]f64{ 4, 9, 15 })[level] * shot.size)),
        .power = ([3]f64{ 2.6, 4, 3.6 })[level],
        .lift = ([3]f64{ 0.9, 0.8, 1.6 })[level],
        .fan = ([3]f64{ 90, 30, 70 })[level],
        .look = shot.look,
        .up = shot.up,
        .life = ([3]f64{ 11, 14, 22 })[level],
    }, .flying, age + 1, seed);
}

/// the grass answers the light: flat on the ground, under everything
pub fn glow(pen: anytype, shot: Shot, age: u32) void {
    const level = shot.level - 1;
    fire_glow.draw(pen, .{
        .at = .{ shot.at[0] + 14 * shot.look[0], shot.at[1] },
        .radius = ([3]f64{ 18, 26, 34 })[level] * shot.size,
        .color = ([3]Color{ .sand, .sand, .orange })[level],
        .life = glow_life[level],
    }, age);
}

const ahead: [2]f64 = .{ 1, 0 };
const four_looks = [_][2]f64{ ahead, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };

test "blast: a shot keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..28) |n| for (1..4) |l| {
        const age: u32 = @intCast(n);
        const shot: Shot = .{
            .at = .{ 60.4, 70.7 },
            .up = 11.3,
            .look = ahead,
            .level = @intCast(l),
            .size = size.ball[l - 1],
        };
        glow(pen, shot, age);
        smoke(pen, shot, age, 9);
        embers(pen, shot, age, 9);
        fire(pen, shot, age, 9);
    };
    try std.testing.expectEqual(@as(u64, 10675150311940877826), sum);
}

test "blast: every part shows to its last frame and not after, in all four looks" {
    const t = std.testing;
    for (four_looks) |look| for (1..4) |l| {
        const shot: Shot = .{ .at = .{ 60, 70 }, .up = 11, .look = look, .level = @intCast(l) };
        var last: [4]u64 = @splat(0);
        var over: [4]u64 = @splat(0);
        for (0..200) |n| {
            const seed: u32 = @intCast(n);
            for ([_]*[4]u64{ &last, &over }, 0..) |sums, k| {
                const late: u32 = @intCast(k);
                const i = l - 1;
                fire(PxSum{ .sum = &sums[0] }, shot, fire_life[i] - 1 + late, seed);
                smoke(PxSum{ .sum = &sums[1] }, shot, smoke_life[i] - 1 + late, seed);
                embers(PxSum{ .sum = &sums[2] }, shot, embers_life[i] - 1 + late, seed);
                glow(PxSum{ .sum = &sums[3] }, shot, glow_life[i] - 1 + late);
            }
        }
        // the last px of smoke and embers only now and then live that long
        for ([_]u64{ last[0], last[3] }) |sum| try t.expect(sum != 0);
        try t.expectEqual([4]u64{ 0, 0, 0, 0 }, over);
    };
}
