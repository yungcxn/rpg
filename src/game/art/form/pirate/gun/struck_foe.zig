//! where iron or shot lands: the burst on what it struck, a tuft that burns

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const number = @import("../../../base/number.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const PxSum = @import("piece/PxSum.zig");
const Puff = @import("piece/Puff.zig");
const Ray = @import("piece/Ray.zig");
const tongue = @import("piece/tongue.zig");
const crumbs = @import("piece/crumbs.zig");
const Color = palette.Color;

/// the chain strikes as level 1 whatever the gun's, a shard of grape at `grape_size`
pub const Hit = struct {
    // the struck one's feet, the height of its middle
    at: [2]f64,
    up: f64,
    // the way the blow goes, a unit vector
    look: [2]f64,
    level: u2,
    size: f64 = 1,

    // the burst's own middle, on the side the blow came from
    fn middle(hit: Hit) [2]f64 {
        return .{ hit.at[0] - 4 * hit.look[0], hit.at[1] - 4 * hit.look[1] + 2 };
    }
};

pub const grape_size = 0.55;
pub const rays_life = 5;
pub const sparks_life = 16;

// degrees from the way of the blow, px long
const Spoke = struct { f64, f64 };
const spokes = [3][]const Spoke{
    &.{ .{ -20, 9 }, .{ 70, 7 }, .{ 160, 6 }, .{ 250, 8 } },
    &.{ .{ -70, 10.5 }, .{ -36, 12 }, .{ -14, 13.5 }, .{ 20, 15 }, .{ 42, 13.5 }, .{ 76, 12 } },
    &.{ .{ -38, 17 }, .{ 0, 21 }, .{ 36, 17 } },
};

/// 1 a torn star, 2 a sheaf, 3 three burning rips; over its sparks
pub fn rays(pen: anytype, hit: Hit, age: u32) void {
    if (age >= rays_life) return;
    const level = hit.level - 1;
    const middle = hit.middle();
    const over: f64 = if (hit.look[0] < 0) -1 else 1;
    const way = [2]f64{ @abs(hit.look[0]), hit.look[1] };
    const grown = hit.size * ([rays_life]f64{ 0.7, 1, 1.1, 1.1, 1 })[age];
    const torn_to = ([rays_life]f64{ 0, 0, 0.25, 0.5, 0.75 })[age];
    const now = cyborg_ink.float(age);
    const wide = (1.5 + 0.5 * cyborg_ink.float(hit.level)) * @sqrt(hit.size) * (1.25 - 0.2 * now);
    const winds: f64 = if (hit.level == 3) 2.6 else 0;
    const warm = ([3]Color{ .sky, .sand, .orange })[level];
    const cold = ([3]Color{ .blue, .orange, .red })[level];
    const body = if (age < 3) warm else cold;

    var scratch: Scratch = undefined;
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        number.half_even(middle[0]),
        number.half_even(middle[1]) - number.half_even(hit.up + 1),
    } };
    const apart = spot.apart(&scratch, 30);
    for (spokes[level], 0..) |spoke, i| {
        const degrees, const length = spoke;
        const turn = std.math.degreesToRadians(degrees);
        const long = length * grown;
        const share = 1 / long;
        const side = winds * (cyborg_ink.float(i) - 1);
        const aim = Ray.turned(way, .{ trig.cos(turn), trig.sin(turn) });
        var ray: Ray = .init(aim, torn_to * long, long, wide + winds);
        while (ray.next()) |px| {
            const far = px.along * share;
            const across = px.across + side * trig.sin(far * 3);
            if (@abs(across) > wide * number.power(0.6, 1 - far)) continue;
            apart.put(px.x * over, px.y, if (age < 2 and far < 0.7) .snow else body);
        }
    }
    spot.edged(&scratch, if (age < 4) .ink else .clear);
}

/// 1 splinters of steel, 2 sparks, 3 embers off the struck place
pub fn sparks(pen: anytype, hit: Hit, age: u32, seed: u32) void {
    const level = hit.level - 1;
    crumbs.draw(pen, hit.middle(), .{
        .kind = ([3]crumbs.Kind{ .steel, .spark, .ember })[level],
        .count = @intCast(number.count_of(([3]f64{ 3, 6, 8 })[level] * hit.size)),
        .power = 2.6,
        .lift = 1.5,
        .fan = 100,
        .look = hit.look,
        .up = hit.up + 1,
        .life = 13,
        .long = if (hit.level == 2) 4 else 5,
    }, .flying, age, seed);
}

/// a tuft that burns; a shard of grape at level 3 now and then leaves one 4 high for 16 frames
pub const Fire = struct { high: f64 = 7, life: u32 = 30 };
/// frames its ash still flies after it went out
pub const ash_life = 16;

pub fn burning(pen: anytype, at: [2]f64, how: Fire, age: u32, seed: u32) void {
    if (!cyborg_ink.has_earth(pen, at)) return;
    if (age < how.life) burns(pen, at, how, age, seed);
    ashes(cyborg_ink.in_light(pen, &.{}), at, how, age, seed);
}

fn burns(pen: anytype, at: [2]f64, how: Fire, age: u32, seed: u32) void {
    var rolls: number.Rolls = .init(seed);
    const gone = cyborg_ink.float(age) / cyborg_ink.float(how.life);
    const share = @min(1, cyborg_ink.float(age + 1) * 0.25) * (1 - gone * gone);
    tongue.draw(pen, at, .{
        .high = how.high * share + 1,
        .wide = 2.2 * share + 0.3,
        .seed = rolls.below(99),
        .colors = &.{ .sand, .orange, .orange, .red },
    }, @intCast(age));
}

// a flake every fifth frame while it burns, up and off with the wind
fn ashes(pen: anytype, at: [2]f64, how: Fire, age: u32, seed: u32) void {
    const wind = -0.1;
    const sways = 0.35;
    const beat = 0.35;
    const ramp = [_]Color{ .sky, .sky, .blue, .blue, .navy };
    var from: u32 = 0;
    while (from <= age and from < how.life) : (from += 5) {
        const own = age - from;
        if (own >= ash_life + 1) continue;
        var rolls: number.Rolls = .init(crumbs.part_seed(seed, from));
        const x = at[0] + rolls.between(-2, 2);
        const y = at[1] + rolls.between(-1, 1);
        const up = how.high + rolls.between(-3, 3);
        const drift = rolls.between(-0.2, 0.2) + wind;
        const rise = 0.5 * rolls.between(0.6, 1.3);
        const life: u32 = @intFromFloat(number.half_even(14 * rolls.between(0.6, 1.2)));
        const phase = rolls.unit() * 6;
        if (own >= life) continue;
        const far = Puff.coasted(0.985, own);
        // the sum of the sines of all its frames
        const half = cyborg_ink.float(own) * beat / 2;
        const swayed = trig.sin(half) * (1.0 / @sin(beat / 2.0)) *
            trig.sin(half + beat / 2.0 + phase);
        const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
            number.half_even(x + drift * far + swayed * sways),
            number.half_even(y) - number.half_even(up + rise * far),
        } };
        // as far down the ramp as it is through its life
        var cooled: usize = 0;
        while ((cooled + 1) * life <= own * ramp.len) cooled += 1;
        const color = ramp[cooled];
        const quarter: u2 = @intCast((own / 3 + @as(u32, @intFromFloat(phase * 2))) % 4);
        const side = ([4][2]f64{ .{ 1, 1 }, .{ -1, 1 }, .{ -1, -1 }, .{ 1, -1 } })[quarter];
        spot.put(0, 0, color);
        spot.put(side[0], 0, color);
        spot.put(0, side[1], color);
    }
}

test "strike: burst and tuft keep the px compared with the strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..30 + ash_life) |n| {
        const age: u32 = @intCast(n);
        for (1..4) |l| {
            const level: u2 = @intCast(l);
            const hit: Hit = .{
                .at = .{ 60.4, 70.7 },
                .up = 9.2,
                .look = .{ 1, 0 },
                .level = level,
            };
            sparks(pen, hit, age, 9);
            rays(pen, hit, age);
        }
        burning(pen, .{ 60.4, 70.7 }, .{}, age, 9);
    }
    try std.testing.expectEqual(@as(u64, 14840251810810171526), sum);
}

test "strike: all is over at its time, in all four looks" {
    const t = std.testing;
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| for (0..200) |n| {
        const seed: u32 = @intCast(n);
        var sum: u64 = 0;
        const pen: PxSum = .{ .sum = &sum };
        const hit: Hit = .{ .at = .{ 60, 70 }, .up = 9, .look = look, .level = 3 };
        rays(pen, hit, rays_life);
        sparks(pen, hit, sparks_life, seed);
        burning(pen, hit.at, .{}, 30 + ash_life, seed);
        try t.expectEqual(0, sum);
    };
}
