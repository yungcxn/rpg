//! fire out of his pistol, its smoke, its light on the turf, and the bolt that runs to the foe

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Apart = @import("Apart.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const fire_glow = @import("../gun/piece/fire_glow.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Puff = @import("../gun/piece/Puff.zig");
const Slanted = @import("Slanted.zig");
const sliver = @import("sliver.zig");
const Color = palette.Color;

/// `at` the ground under the mouth, `up` the mouth over it; `size`: a light 1, the third 1.15,
/// under the skull up to 1.35
pub const Bark = struct {
    level: u2,
    at: [2]f64,
    up: f64,
    /// the barrel's angle on the screen, 0 right, 90 down
    degrees: f64,
    left: bool = false,
    size: f64 = 1,

    fn grown(bark: Bark) f64 {
        return bark.size * ([3]f64{ 1, 1.05, 1.3 })[bark.level - 1];
    }

    fn way(bark: Bark, turned: f64) [2]f64 {
        const aim = std.math.degreesToRadians(bark.degrees + turned);
        return .{ trig.cos(aim), trig.sin(aim) };
    }
};

pub const flame_life = 3;
pub const smoke_life = 14;
pub const embers_life = 15;

// degrees from the barrel, its share of the length, degrees to each side
const Tongue = struct { f64, f64, f64 };
const tongues = [3][]const Tongue{
    &.{ .{ -26, 0.5, 15 }, .{ 0, 1, 13 }, .{ 22, 0.45, 14 } },
    &.{ .{ -34, 0.5, 13 }, .{ -9, 1.1, 11 }, .{ 10, 1, 11 }, .{ 33, 0.55, 13 } },
    &.{
        .{ -58, 0.55, 13 }, .{ -31, 0.85, 13 },
        .{ -4, 1.35, 13 },  .{ 24, 0.95, 12 },
        .{ 52, 0.6, 13 },
    },
};
// px aside a px ahead: past it no tongue reaches
const slopes = [3]f64{ 0.87, 1.05, 2.91 };
// shares of its length no tongue goes past, ahead and aside
const farthest = measured: {
    var out: [3][2]f64 = @splat(@splat(0));
    for (&out, tongues) |*far, of_level| for (of_level) |tongue| {
        const middle, const share, const wide = tongue;
        const leans = std.math.degreesToRadians(@abs(middle) + wide);
        far.* = .{ @max(far[0], share), @max(far[1], share * @sin(leans)) };
    };
    break :measured out;
};
const lengths = [flame_life]f64{ 13, 19, 17 };
const hearts = [flame_life]f64{ 4, 5.5, 4 };

/// 1 three tongues, 2 four, 3 a torn head of five; it stays on the mouth, over all
pub fn flame(pen: anytype, bark: Bark, age: u32, seed: u32) void {
    if (age >= flame_life) return;
    var rolls: number.Rolls = .init(seed);
    const grain: i32 = rolls.below(90);
    const shift: i32 = @intCast(age * 3);
    const size = bark.grown();
    const heart = hearts[age] * size;
    const reach = lengths[age] * size;
    const box = number.half_even(reach * 1.4);
    const behind = @floor(-box * 0.5);
    const hollow = if (age > 1) 4.5 * size else 0;
    const own = if (bark.left) 180 - bark.degrees else bark.degrees;
    const aim = std.math.degreesToRadians(own);
    const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
    const mirror: f64 = if (bark.left) -1 else 1;
    const colors: [3]Color = if (age < 2) .{ .snow, .sand, .orange } else .{ .sand, .orange, .red };

    var apart: Apart = undefined;
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        number.half_even(bark.at[0]),
        number.half_even(bark.at[1] + 2) - number.half_even(bark.up),
    } };
    const shape = apart.begin(spot.at, @intFromFloat(box + 1));
    // the noise adds this share of its length at most
    const most = 1.15;
    const near = @max(1, heart) * most;
    const ahead, const aside = farthest[bark.level - 1];
    // a px more to all sides: its px are looked up by whole ones
    const sides = @max(near, aside * reach * most) + 1;
    const lies: Slanted = .{
        .along = along,
        .ends = .{ -near - 1, @max(near, ahead * reach * most) + 1 },
        .sides = .{ -sides, sides },
    };
    var y = -box;
    while (y <= box) : (y += 1) {
        const span = lies.row(y, .{ .from = -box, .to = box });
        var x = span.from;
        while (x <= span.to) : (x += 1) {
            const a = number.half_even(x * along[0] + y * along[1]);
            const b = number.half_even(y * along[0] - x * along[1]);
            if (a < behind or a > box or @abs(b) > box) continue;
            const long = @max(1, heart, share_at(bark.level, a, b) * reach);
            if (a * a + b * b > (long * most) * (long * most)) continue;
            const far = @sqrt(a * a + b * b);
            const column: i32 = @intFromFloat(a);
            const row: i32 = @intFromFloat(b);
            const inner: f64, const outer: f64 = if (age < 2) .{ 0.5, 0.8 } else .{ 0.4, 0.75 };
            // the noise moves its rim, never its heart
            const plain = far / long;
            const out = if (plain + 0.15 < inner) plain else torn: {
                const lump = number.soft_noise(column + grain, row + shift, @intCast(grain));
                break :torn plain + (lump - 0.5) * 0.3;
            };
            if (out > 1) continue;
            if (far < hollow and number.soft_noise(column, row, @intCast(grain)) < 0.75) continue;
            const shade = @as(usize, @intFromBool(out >= inner)) + @intFromBool(out >= outer);
            shape.put(x * mirror, y, colors[shade]);
        }
    }
    apart.lay(spot.pen);
}

// whole px ahead and aside of the mouth, the biggest fire of all in it
const table_reach = 48;
// several fires are in the air at once in the volley: each px's angle is worked out before, for a
// level, then a px ahead, then a px aside
const shares = measured: {
    @setEvalBranchQuota(100_000_000);
    var out: [3][table_reach + 1][2 * table_reach + 1]f32 = undefined;
    for (&out, 1..) |*of_level, level| for (of_level, 0..) |*row, a| for (row, 0..) |*share, i| {
        const b = cyborg_ink.float(i) - table_reach;
        share.* = @floatCast(longest(level, cyborg_ink.float(a), b));
    };
    break :measured out;
};

fn share_at(level: u2, a: f64, b: f64) f64 {
    // behind the mouth no tongue goes
    if (a < 0) return 0;
    return shares[level - 1][@intFromFloat(a)][@intFromFloat(b + table_reach)];
}

// how far the fire goes this way, in shares of its length
fn longest(level: u2, a: f64, b: f64) f64 {
    if (@abs(b) > a * slopes[level - 1]) return 0;
    const degrees = std.math.radiansToDegrees(trig.atan2(b, a));
    var most: f64 = 0;
    for (tongues[level - 1]) |tongue| {
        const middle, const share, const wide = tongue;
        const off = @abs(degrees - middle) / wide;
        if (off < 1) most = @max(most, share * (1 - bent(off)));
    }
    return most;
}

// `number.power` of 1.4 by a table of its own: that one is worked out anew at each comptime call
fn bent(share: f64) f64 {
    const at = share * bends;
    const step: usize = @intFromFloat(at);
    return number.mix(bend[step], bend[step + 1], at - @floor(at));
}

const bends = 512;
const bend = powers: {
    @setEvalBranchQuota(100_000);
    var out: [bends + 2]f64 = undefined;
    for (&out, 0..) |*value, i| value.* = std.math.pow(f64, @as(f64, i) / bends, 1.4);
    break :powers out;
};

/// three to five small puffs, thrown up off the barrel
pub fn smoke(on: anytype, bark: Bark, age: u32, seed: u32) void {
    if (age >= smoke_life) return;
    const pen = cyborg_ink.in_light(on, &.{});
    // a barrel up or down the field: it goes on that way, along the ground
    const ahead = bark.way(0);
    const along = @abs(ahead[0]) < 0.5;
    const mirror: f64 = if (bark.left) -1 else 1;
    const lead: [2]f64 = if (along) .{ ahead[0] * 7, ahead[1] * 7 } else .{ 7 * mirror, 0 };
    const leans: f64 = if (along) 0 else 25 * mirror;
    const wide = ([3]f64{ 2.6, 3, 3.6 })[bark.level - 1] * @sqrt(bark.size);
    var rolls: number.Rolls = .init(crumbs.part_seed(seed, 1));
    for (0..@as(usize, 2) + bark.level) |i| {
        const way = bark.way(rolls.between(-40, 40) - leans);
        const power = 2.6 * rolls.between(0.3, 1.2);
        const puff: Puff = .{
            .at = .{
                bark.at[0] + lead[0] + way[0] * 2,
                bark.at[1] + rolls.between(-1, 1) + lead[1],
            },
            .up = bark.up + 1 - if (along) 0 else way[1] * 2,
            .radius = wide * rolls.between(0.55, 1.1),
            .ramp = &.{ .snow, .snow, .sky, .blue },
            .life = @intCast(number.count_of(11 * rolls.between(0.7, 1.2))),
            .drift = .{ way[0] * power, if (along) way[1] * power else 0 },
            .rise = 0.12 - if (along) 0 else way[1] * power,
            .grows = 1.3,
            .waits = @intCast(i / 3),
        };
        puff.draw(pen, age, crumbs.part_seed(seed, @intCast(i + 2)));
    }
}

pub fn embers(pen: anytype, bark: Bark, age: u32, seed: u32) void {
    if (age >= embers_life) return;
    crumbs.draw(pen, bark.at, .{
        .kind = .ember,
        .count = 5 + 3 * @as(u32, bark.level),
        .power = 3,
        .look = bark.way(0),
        .fan = 60,
        .up = bark.up,
        .lift = 0.9,
        .life = 13,
    }, .flying, age + 1, crumbs.part_seed(seed, 0));
}

/// the turf answers the shot: flat on the ground, under all
pub fn glow(pen: anytype, bark: Bark, age: u32) void {
    fire_glow.draw(pen, .{
        .at = bark.at,
        .radius = 20 * bark.grown(),
        .color = .sand,
        .life = flame_life,
    }, age);
}

/// both ends as they are seen, world px: the mouth, what is hit; the foe is hit on its frame
/// `takes` - 1
pub const Bolt = struct {
    level: u2,
    from: [2]f64,
    to: [2]f64,
    /// strip frames to the foe, any distance: a light 3, a heavy 2
    takes: u32 = 3,
    /// a heavy under the skull 1.2; out of the coat: `half`
    size: f64 = 1,
    /// px to each side, the whirl's: 2, under the skull 2.4; null: his own pistol's
    half: ?f64 = null,

    pub fn life(bolt: Bolt) u32 {
        return bolt.takes + 3;
    }
};

const bolt_long = 22;

/// a short bright flash runs to the foe, thins and tears there
pub fn ball(pen: anytype, bolt: Bolt, age: u32) void {
    if (age >= bolt.life()) return;
    const across = bolt.to[0] - bolt.from[0];
    const down = bolt.to[1] - bolt.from[1];
    const far = @max(1e-6, trig.hypot(across, down));
    const per_px = 1 / far;
    const way: [2]f64 = .{ across * per_px, down * per_px };
    const run = far * @min(1, cyborg_ink.float(age + 1) / cyborg_ink.float(bolt.takes));
    const past = cyborg_ink.float(age -| bolt.takes);
    const fades: f64 = if (age < bolt.takes) 1 else 0.8 - 0.22 * past;
    const long = @min(bolt_long, run + 3) * fades;
    const back = run - long;
    var apart: Apart = undefined;
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        number.half_even(bolt.from[0] + way[0] * back),
        number.half_even(bolt.from[1] + way[1] * back + 1),
    } };
    const own_half = ([3]f64{ 1.6, 2, 2.6 })[bolt.level - 1] * bolt.size;
    const gold = bolt.level == 3 or bolt.half != null;
    sliver.draw(apart.begin(spot.at, bolt_long + 3), .{
        .way = way,
        .long = @max(3, long),
        .half = bolt.half orelse own_half,
        .tones = .{ .snow, .sand, if (gold) .sand else .orange },
        .torn = cyborg_ink.float((age + 1) -| bolt.takes) * 0.25,
    }, 1);
    apart.lay(spot.pen);
}

test "shot: fire, smoke and bolt keep the px compared with the strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..embers_life) |n| {
        const age: u32 = @intCast(n);
        for (1..4) |level| for ([_]f64{ -40, 0, 90, 183 }) |degrees| {
            const bark: Bark = .{
                .level = @intCast(level),
                .at = .{ 60.4, 70.7 },
                .up = 9.2,
                .degrees = degrees,
                .left = degrees > 90,
                .size = if (level == 2) 1.35 else 1,
            };
            flame(pen, bark, age, 9);
            smoke(pen, bark, age, 9);
            embers(pen, bark, age, 9);
            glow(pen, bark, age);
            ball(pen, .{
                .level = @intCast(level),
                .from = .{ 60.4, 61.5 },
                .to = .{ 120, 61.5 + degrees * 0.1 },
            }, age);
        };
    }
    try std.testing.expectEqual(@as(u64, 16385655515328404162), sum);
}

test "shot: each part is over at its time and not a frame sooner" {
    const t = std.testing;
    const bark: Bark = .{ .level = 3, .at = .{ 60, 70 }, .up = 9, .degrees = 0 };
    const parts = .{
        .{ flame, flame_life }, .{ smoke, smoke_life }, .{ embers, embers_life },
    };
    inline for (parts) |part| {
        var last: usize = 0;
        for (0..300) |seed| for (part[1] - 1..part[1] + 6) |age| {
            var sum: u64 = 0;
            part[0](PxSum{ .sum = &sum }, bark, @intCast(age), @intCast(seed));
            if (sum != 0) last = @max(last, age);
        };
        try t.expectEqual(part[1] - 1, last);
    }
}

test "shot: no fire he has is broader than the table of its tongues" {
    const biggest: Bark = .{ .level = 3, .at = .{ 0, 0 }, .up = 0, .degrees = 0, .size = 1.35 };
    const widest = std.mem.max(f64, &lengths) * biggest.grown() * 1.4;
    try std.testing.expect(widest <= table_reach);
    try std.testing.expectEqual(0, longest(3, 0, 1));
}
