//! earth a weight throws up: torn jets, lumps, dust, its crater; what a load does sliding home

// pure drawings of a place, an age in strip frames and a seed. round: they never turn with the look

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const billow = @import("crown/billow.zig");
const crumbs = @import("piece/crumbs.zig");
const Mark = @import("piece/Mark.zig");
const PxSum = @import("piece/PxSum.zig");
const soft = @import("piece/soft.zig");
const Color = palette.Color;

/// `size` 1: a crater 16 px wide; hot: fire comes up with the earth
pub const Blow = struct { size: f64, hot: bool = false };

/// the blow of his gun's breech or mouth on the turf, by level
pub const stamp = [3]Blow{ .{ .size = 0.67 }, .{ .size = 0.89 }, .{ .size = 1.11, .hot = true } };
pub const mount = [3]Blow{ .{ .size = 0.48 }, .{ .size = 0.56 }, .{ .size = 0.64, .hot = true } };

pub const jets_life = 13;
pub const flies_life = 40;
pub const lies_life = 75;
pub const sparks_life = 16;
pub const seat_life = billow.life;

/// a tuft that burns: where, how high, how long, how many frames from now
pub const Fire = struct { at: [2]f64, high: f64, life: u32, wait: u32 };

fn dirt(blow: Blow) crumbs.Throw {
    return .{
        .kind = if (blow.hot) .ember else .dirt,
        .count = @intCast(number.count_of(6 * blow.size)),
        .power = 1.7,
        .up = 8,
        .lift = 4.2 * @sqrt(blow.size),
        .life = 30,
        .rest = 40,
    };
}

fn turf(blow: Blow) crumbs.Throw {
    return .{
        .kind = .turf,
        .count = @intCast(number.count_of(4 * blow.size)),
        .power = 2.1,
        .up = 6,
        .lift = 3.4,
        .life = 34,
        .rest = 34,
    };
}

/// flat on the ground: the crater, the lumps that fell
pub fn lies(pen: anytype, at: [2]f64, blow: Blow, age: u32, seed: u32) void {
    if (age >= lies_life) return;
    crater(pen, at, blow.size, age, seed);
    lumps(pen, at, blow, .lying, age, seed);
}

/// earth, turf and embers of it, those on the ground or those in the air
pub fn lumps(
    pen: anytype,
    at: [2]f64,
    blow: Blow,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    crumbs.draw(pen, at, dirt(blow), which, age + 1, crumbs.part_seed(seed, 2));
    crumbs.draw(pen, at, turf(blow), which, age + 1, crumbs.part_seed(seed, 3));
}

fn crater(on: anytype, at: [2]f64, size: f64, age: u32, seed: u32) void {
    if (age >= Mark.life) return;
    const mark: Mark = .init(crumbs.part_seed(seed, 1), age);
    const grain = grain_of(seed);
    const pen = scraps_shape.spot(on, at).in_light(&.{});
    const wide = number.half_even(8 * size);
    const per_px = 1 / wide;
    const high = @ceil(wide * 0.5) + 1;
    var y = -high;
    while (y <= high) : (y += 1) {
        const down = y * 2.3 * per_px;
        var noise: soft.Row = .init(y, grain);
        var row = mark.row(y);
        var x = -wide - 3;
        while (x <= wide + 3) : (x += 1) {
            const across = x * per_px;
            const far = @sqrt(across * across + down * down) + (noise.at(x) - 0.5) * 0.5;
            if (far >= 1.05 or !row.keeps(x)) continue;
            const rim: Color = if (y < 0 or far < 0.85) .rust else .green;
            const deep: Color = if (far < 0.5) .ink else .wine;
            pen.put(x, y, if (far < 0.75) deep else rim);
        }
    }
}

const jet_count = 7;

// the noise of its jets and its crater
fn grain_of(seed: u32) u32 {
    var rolls: number.Rolls = .init(crumbs.part_seed(seed, 0));
    for (0..jet_count * 3) |_| _ = rolls.unit();
    return rolls.below(99);
}

/// a crown of torn jets, each on its own arc, turf on their tips; it stands on the ground a px
/// nearer to us than `at`
pub fn jets(on: anytype, at: [2]f64, blow: Blow, age: u32, seed: u32) void {
    if (age >= jets_life or !cyborg_ink.has_earth(on, at)) return;
    const grain = grain_of(seed);
    const root = @sqrt(blow.size);
    const time = cyborg_ink.float(age + 1);
    // the tail of a jet leaves the ground, then the jet runs out into its tip
    const tail = @max(0, (time - 5) * 0.115);
    const thinned = root * (1 - @max(0, time - 9) * 0.09);
    const pen = if (blow.hot) on else cyborg_ink.in_light(on, &.{});
    const own = scraps_shape.spot(pen, .{ at[0], at[1] + 1 });
    var scratch: Scratch = undefined;
    const apart = own.apart(&scratch, 84);
    var rolls: number.Rolls = .init(crumbs.part_seed(seed, 0));
    for (0..jet_count) |j| {
        const side = cyborg_ink.float(j) - jet_count / 2;
        const degrees = -90 + side * 15 + rolls.between(-6, 6);
        const speed = (6.7 - @abs(side) * 0.75) * rolls.between(0.78, 1.1) * root;
        const thick = rolls.between(1, 1.5) * thinned;
        const aim = std.math.degreesToRadians(degrees);
        const across = trig.cos(aim) * speed * time * 1.05;
        const up = trig.sin(aim) * speed * time + 0.31 * time * time;
        const samples = 26;
        for (0..samples + 1) |i| {
            const far = tail + (1 - tail) * cyborg_ink.float(i) * (1.0 / @as(f64, samples));
            const x = across * far;
            const y = up * far;
            if (y > 1 or (y > -2 and @abs(x) > 9 * blow.size)) continue;
            const ragged = soft.at(cyborg_ink.float(i) * 1.7, aim * 9 + time * 0.6, grain) - 0.4;
            const half = (3.1 * number.power(0.8, 1 - far) + 1 + 1.3 * ragged) * thick;
            var e: f64 = -3;
            while (e <= 3) : (e += 1) {
                if (@abs(e) > half) continue;
                const color = if (blow.hot or age < 1)
                    hot_tone(e, half, age)
                else
                    earth_tone(e, half, far, i, grain);
                apart.put(number.half_even(x + e), y, color);
            }
        }
    }
    own.edged(&scratch, .ink);
}

fn hot_tone(e: f64, half: f64, age: u32) Color {
    if (age < 2 and @abs(e) < half * 0.5) return .snow;
    if (e < 0 or age < 3) return .sand;
    return if (e < half * 0.5) .orange else .red;
}

fn earth_tone(e: f64, half: f64, far: f64, sample: usize, grain: u32) Color {
    if (far > 0.86 and e < 1) return .green;
    if (e < -half * 0.15) return .rust;
    return if (soft.at(e, cyborg_ink.float(sample), grain) > 0.72) .rust else .wine;
}

/// what flies before it all: dust to both sides, lumps of earth and turf
pub fn flies(pen: anytype, at: [2]f64, blow: Blow, age: u32, seed: u32) void {
    if (age >= flies_life) return;
    dust(pen, at, blow, age);
    lumps(pen, at, blow, .flying, age, seed);
}

pub fn dust(pen: anytype, at: [2]f64, blow: Blow, age: u32) void {
    for ([2]f64{ -1, 1 }) |side| {
        billow.draw(pen, .{ at[0] + 7 * blow.size * side, at[1] }, 6, side, age);
    }
}

/// level 2: iron on stone, sparks out of the stamp
pub fn stamp_sparks(pen: anytype, at: [2]f64, age: u32, seed: u32) void {
    if (age >= sparks_life) return;
    crumbs.draw(pen, at, .{
        .kind = .spark,
        .count = 10,
        .power = 3.2,
        .up = 2,
        .lift = 2,
        .life = 14,
    }, .flying, age + 1, crumbs.part_seed(seed, 4));
}

/// level 3: the four fires round the stamp
pub fn stamp_fires(at: [2]f64, blow: Blow) [4]Fire {
    var fires: [4]Fire = undefined;
    for (&fires, [4]f64{ -14, 13, -7, 8 }, 0..) |*fire, off, i| {
        const odd = cyborg_ink.float(i % 2);
        fire.* = .{
            .at = .{ at[0] + off * blow.size, at[1] + 1 + odd * 2 },
            .high = 5 + 2 * odd,
            .life = @intCast(22 + i * 3),
            .wait = @intCast(3 + i),
        };
    }
    return fires;
}

/// a load slides home
pub const Seat = struct {
    // the band it lights: its place on the field, its height
    band: [2]f64,
    up: f64,
    // where the breech stands
    foot: [2]f64,
    look: [2]f64,
    level: u2,
};

/// sparks off the band, dust off the breech, away from him; both before him
pub fn seat(pen: anytype, how: Seat, age: u32, seed: u32) void {
    if (age >= seat_life) return;
    const level = cyborg_ink.float(how.level);
    const way: f64 = if (how.look[0] < 0) -1 else 1;
    billow.draw(pen, how.foot, 4 + level, way, age);
    crumbs.draw(pen, .{ how.band[0], how.band[1] + 1 }, .{
        .kind = .spark,
        .count = 4 + 2 * @as(u32, how.level),
        .power = 1.7,
        .up = how.up,
        .lift = 0.9,
        .life = 9,
    }, .flying, age + 1, seed);
}

const here: [2]f64 = .{ 150.3, 120.4 };
const all_blows = stamp ++ mount ++ [_]Blow{ .{ .size = 0.5 }, .{ .size = 0.8, .hot = true } };

test "crown: earth, crater and seat keep the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..lies_life) |n| {
        const age: u32 = @intCast(n);
        for (all_blows) |blow| {
            lies(pen, here, blow, age, 3);
            jets(pen, here, blow, age, 3);
            flies(pen, here, blow, age, 3);
        }
        stamp_sparks(pen, here, age, 3);
        for ([3]u2{ 1, 2, 3 }) |level| for ([2]f64{ -1, 1 }) |way| seat(pen, .{
            .band = .{ 164.2, 120.4 },
            .up = 9,
            .foot = .{ here[0] + 14 * way, here[1] + 1 },
            .look = .{ way, 0 },
            .level = level,
        }, age, 3);
    }
    try t.expectEqual(@as(u64, 9267493332984383914), sum);
}

test "crown: each part is over at its time and not a frame sooner" {
    const t = std.testing;
    const parts = .{
        .{ lies, lies_life },
        .{ jets, jets_life },
        .{ flies, flies_life },
    };
    inline for (parts) |part| {
        var last: usize = 0;
        for (0..300) |seed| for (all_blows) |blow| for (part[1] - 1..part[1] + 9) |age| {
            var sum: u64 = 0;
            part[0](PxSum{ .sum = &sum }, here, blow, @intCast(age), @intCast(seed));
            if (sum != 0) last = @max(last, age);
        };
        try t.expectEqual(part[1] - 1, last);
    }
}

test {
    _ = billow;
    _ = crumbs;
    _ = Mark;
    _ = soft;
}
