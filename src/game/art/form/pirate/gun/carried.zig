//! what the gun gives off while he only carries it, and what hangs on it: rope, chain, breath

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const number = @import("../../../base/number.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const barrel = @import("barrel.zig");
const pirate_pack = @import("../pack.zig");
const Croc = @import("barrel/Croc.zig");
const crumbs = @import("piece/crumbs.zig");
const Puff = @import("piece/Puff.zig");
const BarrelSum = @import("barrel/BarrelSum.zig");
const Color = palette.Color;

/// level 1: the rope's loose end swings under it, drawn before the gun; `sway` px it hangs back
/// of his way, as his plaits
pub fn rope_end(pen: anytype, gun: barrel.Gun, sway: f64) void {
    const long = 7;
    const bent = comptime bent: {
        var out: [long]f64 = undefined;
        for (&out, 0..) |*share, i| share.* = std.math.pow(f64, cyborg_ink.float(i) / 6, 1.5);
        break :bent out;
    };
    // under it, however it is turned: it hangs
    const own = std.math.degreesToRadians(if (gun.left) 180 - gun.degrees else gun.degrees);
    const x = trig.cos(own) * 5 - trig.sin(own) * 4;
    const y = trig.sin(own) * 5 + trig.cos(own) * 4;
    const swings = trig.sin(cyborg_ink.float(gun.t) * 0.12) * 1.5 - sway * 0.5;
    const hand = barrel.point(gun, 0, 0);
    const mirror: f64 = if (gun.left) -1 else 1;
    const floor = gun.floor();
    var weave: Weave = undefined;
    weave.begin(.{ hand[0] - 12, hand[1] - 8 }, .{ hand[0] + 12, hand[1] + 14 });
    for (bent, 0..) |share, i| {
        const down = hand[1] + number.half_even(y + cyborg_ink.float(i));
        if (down > floor) break;
        const across = number.half_even(x + swings * share) * mirror;
        weave.put(hand[0] + across, down, if (i % 2 == 0) .rust else .sand, false);
    }
    weave.lay(cyborg_ink.in_light(pen, &.{}), pen, .ink, floor);
}

// px from his feet as he looks right, a frame of the move's strip each; the strips' own bodies
const shoulders = blk: {
    var out: std.EnumArray(pirate_pack.Move, []const [2]i8) = .initFill(&.{});
    out.set(.idle, &@as([5][2]i8, @splat(.{ -4, -11 })));
    out.set(.walk, &.{
        .{ -3, -11 }, .{ -3, -10 }, .{ -3, -10 }, .{ -3, -11 }, .{ -3, -11 }, .{ -3, -10 },
        .{ -3, -10 }, .{ -3, -11 },
    });
    out.set(.run, &.{
        .{ -1, -10 }, .{ -1, -9 },  .{ -1, -10 }, .{ -1, -12 }, .{ -1, -10 }, .{ -1, -9 },
        .{ -1, -10 }, .{ -1, -12 },
    });
    out.set(.dash, &.{ .{ -3, -9 }, .{ 1, -8 }, .{ 3, -8 }, .{ 3, -8 }, .{ 0, -8 } });
    out.set(.land, &.{
        .{ -5, -8 }, .{ 0, -7 }, .{ 0, -7 }, .{ -1, -8 }, .{ -3, -10 }, .{ -4, -11 },
    });
    out.set(.hurt, &.{ .{ -6, -10 }, .{ -7, -8 }, .{ -1, -8 }, .{ 0, -8 }, .{ -3, -9 } });
    out.set(.tired, &.{ .{ 1, -8 }, .{ 1, -9 }, .{ 1, -8 }, .{ 1, -7 } });
    out.set(.shove, &.{
        .{ -5, -10 }, .{ -6, -9 }, .{ -6, -8 }, .{ -6, -8 }, .{ -6, -8 }, .{ -6, -8 },
        .{ -3, -8 },  .{ 0, -8 },  .{ 0, -8 },  .{ 0, -8 },  .{ 0, -8 },  .{ 0, -8 },
        .{ 0, -8 },
    });
    out.set(.stamp, &.{
        .{ -3, -7 },  .{ -3, -7 },  .{ -3, -7 },  .{ -4, -9 }, .{ -5, -11 }, .{ -5, -12 },
        .{ -5, -12 }, .{ -5, -12 }, .{ -5, -12 },
    });
    out.set(.lay, &.{ .{ -2, -6 }, .{ -3, -7 }, .{ -3, -7 }, .{ -3, -7 } });
    out.set(.aim, &.{ .{ -3, -6 }, .{ -3, -7 } });
    out.set(.fire, &.{
        .{ -4, -7 }, .{ -6, -8 }, .{ -4, -7 }, .{ -4, -7 }, .{ -4, -7 }, .{ -4, -7 },
    });
    out.set(.brace, &.{
        .{ -3, -6 }, .{ -4, -5 }, .{ -4, -5 }, .{ -3, -6 }, .{ -3, -6 }, .{ -3, -6 }, .{ -3, -7 },
        .{ -3, -7 }, .{ -3, -7 }, .{ -3, -7 }, .{ -3, -7 }, .{ -3, -7 }, .{ -3, -7 },
    });
    out.set(.kick, &.{
        .{ -4, -7 },  .{ -5, -7 },  .{ -5, -7 },  .{ -7, -9 },  .{ -8, -10 }, .{ -9, -11 },
        .{ -9, -11 }, .{ -9, -11 }, .{ -9, -11 }, .{ -9, -11 }, .{ -8, -10 }, .{ -6, -9 },
        .{ -5, -8 },  .{ -4, -7 },  .{ -3, -6 },  .{ -2, -6 },  .{ -2, -5 },  .{ -2, -5 },
        .{ -1, -5 },  .{ -1, -5 },  .{ -1, -5 },
    });
    out.set(.settle, &.{ .{ -2, -6 }, .{ -2, -7 }, .{ -3, -9 }, .{ -4, -10 }, .{ -4, -11 } });
    out.set(.ready, &.{ .{ -3, -8 }, .{ -3, -7 }, .{ -3, -6 }, .{ -3, -6 } });
    out.set(.swing, &.{
        .{ -3, -7 }, .{ -4, -9 }, .{ -4, -10 }, .{ -5, -11 }, .{ -2, -9 }, .{ -2, -8 },
        .{ -2, -8 }, .{ 0, -6 },  .{ 0, -6 },
    });
    out.set(.leap, &.{
        .{ 0, -6 },  .{ 1, -9 },  .{ 2, -11 }, .{ 2, -11 }, .{ 2, -11 }, .{ 2, -11 }, .{ 2, -11 },
        .{ 2, -11 }, .{ 2, -11 }, .{ 2, -11 },
    });
    out.set(.skid, &.{ .{ 0, -9 }, .{ -3, -8 }, .{ -5, -6 }, .{ -5, -6 }, .{ -5, -6 } });
    out.set(.bring, &.{
        .{ -5, -6 }, .{ -5, -7 }, .{ -4, -8 }, .{ -3, -7 }, .{ -3, -7 }, .{ -3, -7 },
    });
    out.set(.mount, &.{ .{ -3, -8 }, .{ -4, -10 }, .{ -4, -10 }, .{ -5, -11 }, .{ -5, -11 } });
    out.set(.burst, &.{
        .{ -4, -10 }, .{ -5, -10 }, .{ -6, -11 }, .{ -6, -11 }, .{ -6, -11 }, .{ -6, -11 },
        .{ -6, -11 }, .{ -6, -11 }, .{ -6, -11 }, .{ -5, -11 }, .{ -5, -11 }, .{ -5, -11 },
        .{ -5, -11 }, .{ -4, -11 }, .{ -4, -11 }, .{ -4, -11 }, .{ -3, -11 }, .{ -1, -5 },
        .{ -1, -4 },  .{ -1, -5 },  .{ -2, -5 },  .{ -2, -5 },
    });
    break :blk out;
};

/// where the chain lies over him on frame `at` of a side's strip, px from his feet as he looks
/// right; null: it does not hang by the chain, the gun stands, goes round him, or he rides it
pub fn shoulder(move: pirate_pack.Move, at: usize) ?[2]f64 {
    const places = shoulders.get(move);
    if (at >= places.len) return null;
    return .{ @floatFromInt(places[at][0]), @floatFromInt(places[at][1]) };
}

/// level 3: the chain it hangs by while it is in his hands before him to a side, over all of him;
/// `from` his `shoulder` in world px
pub fn sling(pen: anytype, gun: barrel.Gun, from: [2]f64, sway: f64) void {
    const light = cyborg_ink.in_light(pen, &.{});
    const links = 24;
    const ring = barrel.point(gun, 15, -5);
    const at: [2]f64 = .{ number.half_even(from[0]), number.half_even(from[1]) };
    // its dark side under it, all links over that
    for ([2]Color{ .ink, .snow }) |lane| for (0..links + 1) |i| {
        const share = cyborg_ink.float(i) / links;
        const slack = trig.sin(share * std.math.pi) * (3 + sway * 0.3);
        const x = number.half_even(number.mix(at[0], ring[0], share));
        const y = number.half_even(number.mix(at[1], ring[1], share) + slack);
        const link: Color = if (i / 2 % 2 == 0) .sky else .blue;
        if (lane == .ink) light.put(x, y + 1, .ink) else light.put(x, y, link);
    };
}

/// what comes out of it on its own: 1 a puff, 2 the touch hole spits a sheaf of sparks, 3 breath
/// between the jaws, and what drips from them
pub const Breath = enum {
    puff,
    sparks,
    steam,
    drip,

    /// strip frames till nothing is left of it
    pub fn life(breath: Breath) u32 {
        return switch (breath) {
            .puff => 22,
            .sparks, .drip => 14,
            .steam => 16,
        };
    }

    /// whether one begins on frame `t`
    pub fn begins(breath: Breath, level: u2, t: u32) bool {
        return switch (breath) {
            .puff => level == 1 and t % 11 == 0,
            .sparks => level == 2 and (t % 31 == 0 or t % 31 == 2),
            .steam => level == 3 and t % steam_round < 8 and t % 2 == 0,
            .drip => level == 3 and t % 9 == 0,
        };
    }

    /// where on the gun it begins: u, v for barrel.point
    pub fn from(breath: Breath, seed: u32) [2]f64 {
        return switch (breath) {
            .puff => .{ 4.5, -4 },
            .sparks => .{ -2.5, -6 },
            .steam => .{ Croc.hinge + 12, -7 },
            .drip => drip: {
                var rolls: number.Rolls = .init(seed);
                break :drip .{ Croc.hinge + rolls.between(3, 10), 5 };
            },
        };
    }
};

const steam_round = 34;

/// one of them, where it began: it stays in the world while he goes on
pub const Given = struct {
    breath: Breath,
    /// the ground under its beginning, world px, and its height over that
    at: [2]f64,
    up: f64,
    left: bool,
    /// the frame it began on
    began: u32,
    age: u32,
    seed: u32,
};

pub fn breathe(pen: anytype, given: Given) void {
    if (given.age >= given.breath.life()) return;
    const way: f64 = if (given.left) -1 else 1;
    const at = given.at;
    const light = cyborg_ink.in_light(pen, &.{});
    switch (given.breath) {
        .puff => (Puff{
            .at = at,
            .up = given.up,
            .radius = 1.8,
            .ramp = &.{ .snow, .sky, .blue },
            .life = 22,
            .drift = .{ 0.16 * way, 0 },
            .rise = 0.5,
            .grows = 1.7,
        }).draw(light, given.age, given.seed),
        // each breath of the four thicker than the last
        .steam => (Puff{
            .at = .{ at[0], at[1] + 1 },
            .up = given.up,
            .radius = 2.1 + 0.14 * cyborg_ink.float(given.began % steam_round),
            .ramp = &.{ .snow, .snow, .sky, .blue },
            .life = 16,
            .drift = .{ 0.9 * way, 0 },
            .rise = 0.5,
            .grows = 1.6,
        }).draw(light, given.age, given.seed),
        .sparks => {
            var rolls: number.Rolls = .init(given.seed);
            for (0..3) |i| {
                const k = cyborg_ink.float(i);
                streak(pen, .{
                    .at = .{ at[0] + k * way, at[1] + 1 },
                    .up = given.up + 1,
                    .along = (0.35 + 0.45 * k + rolls.between(-0.1, 0.1)) * way,
                    .rise = 2.3 - 0.35 * k,
                    .falls = 0.19,
                    .long = 5,
                    .tones = &.{ .snow, .snow, .sand, .sand, .orange },
                }, given.age);
            }
        },
        .drip => streak(pen, .{
            .at = .{ at[0], at[1] + 1 },
            .up = @max(1, given.up),
            .along = 0,
            .rise = 0,
            .falls = 0.12,
            .long = 3,
            .tones = &.{ .sand, .sand, .orange, .red },
        }, given.age),
    }
}

const Streak = struct {
    at: [2]f64,
    up: f64,
    // px a frame at first
    along: f64,
    rise: f64,
    // of its rise lost a frame
    falls: f64,
    // px, the most
    long: f64,
    tones: []const Color,
};

// a spark with its own way as its tail; it is gone where it lands
fn streak(pen: anytype, spark: Streak, age: u32) void {
    const life = 15;
    const bounces = 0.35;
    var x = spark.at[0];
    var up = spark.up;
    var along = spark.along;
    var rise = spark.rise;
    for (0..age + 1) |_| {
        x += along;
        up += rise;
        rise -= spark.falls;
        if (up > 0) continue;
        if (rise >= -1.2) return;
        up = 0;
        rise *= -bounces;
        along *= 0.6;
    }
    const count = cyborg_ink.float(spark.tones.len);
    const tone = spark.tones[@intFromFloat(cyborg_ink.float(age + 1) / life * count)];
    const place: [2]f64 = .{ x, number.half_even(spark.at[1]) - number.half_even(up) };
    const last = spark.tones[spark.tones.len - 1];
    crumbs.streak(pen, place, .{ along, -rise }, spark.long, .{ tone, last });
}

test "carried: rope, chain and breath keep the px compared with the strips' own drawing" {
    const t = std.testing;
    var print: BarrelSum = .{};
    const pen = &print;
    for (0..60) |i| {
        const now: u32 = @intCast(i);
        const left = i % 2 == 1;
        var gun: barrel.Gun = .{
            .level = 1,
            .hand = .{ 8, -5 },
            .degrees = if (left) 196 else -16,
            .left = left,
            .t = now,
            .soles = 0,
        };
        rope_end(pen, gun, 2 - cyborg_ink.float(i) * 0.1);
        gun.level = 3;
        sling(pen, gun, shoulder(.walk, i % 8).?, 1);
        for ([_]Breath{ .puff, .sparks, .steam, .drip }) |breath| breathe(pen, .{
            .breath = breath,
            .at = .{ 3.3, 40.4 },
            .up = 7.5,
            .left = left,
            .began = 36,
            .age = now / 2,
            .seed = now % 3 + 5,
        });
    }
    try t.expectEqual(@as(u64, 16934549591751043057), print.sum);
}

test "carried: each breath is over at its life, begins on its level's frames alone" {
    const t = std.testing;
    var print: BarrelSum = .{};
    const pen = &print;
    for ([_]Breath{ .puff, .sparks, .steam, .drip }, [_]usize{ 1, 2, 3, 3 }) |breath, own| {
        var given: Given = .{
            .breath = breath,
            .at = .{ 0, 40 },
            .up = 12,
            .left = false,
            .began = 0,
            .age = 1,
            .seed = 4,
        };
        print.n = 0;
        breathe(pen, given);
        try t.expect(print.n > 0);
        print.n = 0;
        given.age = breath.life();
        breathe(pen, given);
        try t.expectEqual(0, print.n);
        for (1..4) |level| {
            var begun: usize = 0;
            for (0..62) |now| begun += @intFromBool(breath.begins(@intCast(level), @intCast(now)));
            try t.expectEqual(level == own, begun > 0);
        }
    }
    try t.expectEqual(null, shoulder(.ride, 0));
    try t.expectEqual(null, shoulder(.stamp, 9));
}
