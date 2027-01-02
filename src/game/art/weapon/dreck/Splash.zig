//! filth off its knife in the air and on the ground: drops, gushes out of a wound, stains, blisters

// ported from agent/workfiles/art/weapons/dreck.py Clot, gush, mark, band, fling: how it flies and
// where it lies; a step is a film frame, places are world px, `up` its height over them
const std = @import("std");
const trig = @import("engine:trig.zig");
const quick = @import("engine:quick.zig");
const Rng = @import("engine:Rng.zig");
const Pool = @import("engine:data/pool.zig").Of;

const Splash = @This();

fn cos(angle: f32) f32 {
    return @floatCast(trig.cos(angle));
}

fn sin(angle: f32) f32 {
    return @floatCast(trig.sin(angle));
}

clots: Pool(Clot, clots_most) = .{},
gushes: Pool(Gush, 4) = .{},
stains: Pool(Stain, 28) = .{},
blisters: Pool(Blister, 8) = .{},
rng: Rng = .init(4),

pub const clots_most = 40;

/// one thrown drop with a tail; it lands as a flat blot
pub const Clot = struct {
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    going: [2]f32 = .{ 0, 0 },
    rising: f32 = 0,
    falls: f32 = clot_falls,
    radius: f32 = 0,
    level: u2 = 0,
    seed: u8 = 0,
    // film frames its blot stays
    rests: u8 = 0,

    pub fn live(clot: Clot) bool {
        return clot.radius > 0;
    }
};
const clot_falls = 0.24;

/// a whip of heavy lobes on one thread, it bends down and tears; every lobe falls for itself
pub const Gush = struct {
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    age: u8 = 0,
    level: u2 = 0,
    seed: u8 = 0,
    size: f32 = 0,
    chains: [2]Chain = @splat(.{}),

    pub const lasts = 26;
    const lobes_most = 6;
    pub const pulls = 0.32;
    pub const Lobe = struct {
        going: f32 = 0,
        rising: f32 = 0,
        radius: f32 = 0,
        down: bool = false,

        /// px from the wound along the ground, and over the ground
        pub fn place(lobe: Lobe, gush: *const Gush) [2]f32 {
            const age: f32 = @floatFromInt(gush.age);
            return .{
                lobe.going * age,
                gush.up + lobe.rising * age - 0.5 * pulls * age * age,
            };
        }
    };
    pub const Chain = struct { lobes: [lobes_most]Lobe = @splat(.{}), n: u8 = 0 };

    pub fn live(gush: Gush) bool {
        return gush.size > 0 and gush.age < lasts;
    }
};

/// filth flat on the ground: lobes melt into one wet skin that dries from its rim in
pub const Stain = struct {
    /// the ground's middle its lobes are counted from
    at: [2]f32 = .{ 0, 0 },
    lobes: [lobes_most]Lobe = @splat(.{}),
    n: u8 = 0,
    level: u2 = 0,
    seed: u8 = 0,
    age: u8 = 0,
    life: u8 = 0,
    // film frames until all its lobes have come
    comes: u8 = 1,

    pub const lobes_most = 16;
    const dries_for = 18;
    /// `comes`: 0 to 1, when it is there
    pub const Lobe = struct { at: [2]f32 = .{ 0, 0 }, radius: f32 = 0, comes: f32 = 0 };

    pub fn live(stain: Stain) bool {
        return stain.age < stain.life;
    }

    /// 0 to 1: how much of it lies there
    pub fn come(stain: *const Stain) f32 {
        const age: f32 = @floatFromInt(@as(u16, stain.age) + 1);
        return @min(1, age / @as(f32, @floatFromInt(stain.comes)));
    }

    /// 0 fresh to 6 dry
    pub fn dry(stain: *const Stain) f32 {
        const past: f32 = @floatFromInt((@as(u16, stain.age) + dries_for) -| stain.life);
        return @round(past / dries_for * 6);
    }

    fn add(stain: *Stain, at: [2]f32, radius: f32, comes: f32) void {
        if (stain.n == lobes_most) return;
        const off = [2]f32{ at[0] - stain.at[0], at[1] - stain.at[1] };
        stain.lobes[stain.n] = .{ .at = off, .radius = radius, .comes = comes };
        stain.n += 1;
    }
};

/// a bubble in the filth: it swells, bursts and leaves its rim
pub const Blister = struct {
    at: [2]f32 = .{ 0, 0 },
    radius: f32 = 0,
    level: u2 = 0,
    waits: u8 = 0,
    age: u8 = 0,
    life: u8 = 0,

    pub const rim_frames = 5;

    pub fn live(blister: Blister) bool {
        return blister.radius > 0 and blister.age <= blister.life + rim_frames;
    }
};

pub const Way = enum { right, left };

/// a drop
pub fn throw(self: *Splash, clot: Clot) void {
    var thrown = clot;
    thrown.seed = @intCast(self.rng.next() % 99);
    self.clots.take().* = thrown;
}

/// drops in a fan of `wide` degrees round `way` (0 right, 90 to the eye), the first the biggest
pub fn fling(self: *Splash, at: [2]f32, up: f32, level: u2, n: usize, fan: Fan) void {
    for (0..n) |i| {
        const share = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(@max(1, n - 1)));
        const degrees = fan.way + (share - 0.5) * fan.wide + self.between(-8, 8);
        const angle = std.math.degreesToRadians(degrees);
        const power = fan.power * self.between(0.45, 1.1);
        const less = 1.15 - 0.6 * @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(n));
        self.throw(.{
            .at = .{ at[0], at[1] + self.between(-1, 2) },
            .up = @max(1, up),
            .going = .{ cos(angle) * power, sin(angle) * power * 0.4 },
            .rising = fan.lift * self.between(0.55, 1.2),
            .radius = @max(0.9, fan.radius * less * self.between(0.85, 1.1)),
            .level = level,
            .rests = fan.rests,
        });
    }
}
pub const Fan = struct {
    way: f32 = 0,
    wide: f32 = 60,
    power: f32 = 2.4,
    lift: f32 = 2.2,
    radius: f32 = 2,
    rests: u8 = 38,
};

/// out of a wound `up` px over the ground at `at`, thrown `way` degrees on the screen
pub fn pour(self: *Splash, at: [2]f32, up: f32, level: u2, way: f32, size: f32) void {
    const side: f32 = if (cos(std.math.degreesToRadians(way)) >= 0) 1 else -1;
    const big = size > 1.1;
    const out = self.gushes.take();
    out.* = .{
        .at = at,
        .up = up,
        .level = level,
        .size = size,
        .seed = @intCast(self.rng.next() % 99),
    };
    const lobes = @as(usize, 3) + level + @intFromBool(size > 1.2);
    const strong = (2.85 + 0.35 * @as(f32, @floatFromInt(level))) * @sqrt(size);
    const radius = ([3]f32{ 1.3, 1.7, 2.1 })[level] * quick.pow(size, 0.4);
    for (out.chains[0..if (big) 2 else 1], 0..) |*chain, q| {
        const first: f32 = if (big) -14 else 0;
        const lean = if (q == 1) 32 else first;
        const middle: f32 = @floatFromInt(lobes / 2);
        chain.n = @intCast(lobes);
        for (chain.lobes[0..lobes], 0..) |*lobe, i| {
            const at_i: f32 = @floatFromInt(i);
            const degrees = way + side * (lean + (at_i - middle) * 15) + self.between(-7, 7);
            const angle = std.math.degreesToRadians(degrees);
            const power = strong * (1 - at_i * 0.15) * @as(f32, if (q == 1) 0.8 else 1);
            const lump = ([4]f32{ 0.55, 0.8, 1.1, 1.35 })[self.rng.next() % 4];
            lobe.* = .{
                .going = cos(angle) * power,
                .rising = -sin(angle) * power,
                .radius = radius * lump * (1.15 - 0.1 * at_i),
            };
        }
    }
}

/// one blot: two or three lobes, a drop beside a big one
pub fn blot(self: *Splash, at: [2]f32, radius: f32, level: u2, way: Way, life: u8) void {
    const on = self.lies(at, level, life, 3);
    const ahead: f32 = if (way == .right) 1 else -1;
    on.add(at, radius, 0);
    if (radius > 1.8) {
        for ([2]f32{ ahead, -ahead }, [2][4]f32{
            .{ 0.7, 1.2, 0.5, 0.7 }, .{ 0.5, 0.9, 0.35, 0.6 },
        }) |to, spread| on.add(.{
            at[0] + to * radius * self.between(spread[0], spread[1]),
            at[1] + self.between(-0.3, 0.3) * radius,
        }, radius * self.between(spread[2], spread[3]), 0);
    }
    if (radius > 4) on.add(.{
        at[0] + ahead * radius * self.between(1.9, 2.5),
        at[1] + self.between(-0.5, 0.5) * radius,
    }, radius * 0.3, 0);
}

/// a long flat smear from `from` to `to`: broad and wet, its end breaks into drops
pub fn smear(self: *Splash, from: [2]f32, to: [2]f32, level: u2, wide: f32, life: u8) void {
    const on = self.lies(.{ (from[0] + to[0]) / 2, (from[1] + to[1]) / 2 }, level, life, 6);
    const long: f32 = @floatCast(trig.hypot(to[0] - from[0], to[1] - from[1]));
    const drops = 3;
    const parts = std.math.clamp(@round(long / (wide * 0.8)), 4, Stain.lobes_most - drops - 1);
    for (0..@as(usize, @intFromFloat(parts)) + 1) |i| {
        const share = @as(f32, @floatFromInt(i)) / parts;
        const at = between_points(from, to, share * 0.82);
        const radius = wide * self.between(0.62, 1) * (1 - 0.45 * share);
        on.add(.{ at[0], at[1] + self.between(-0.28, 0.28) * wide }, radius, share);
    }
    for ([drops]f32{ 0.9, 0.96, 1.03 }, [drops]f32{ 0.5, 0.36, 0.3 }) |share, part| {
        const at = between_points(from, to, share);
        on.add(.{ at[0], at[1] + self.between(-0.4, 0.4) * wide }, wide * part, 0.9);
    }
}

/// blisters of these radii rise in a smear, one after the other
pub fn swell(self: *Splash, from: [2]f32, to: [2]f32, level: u2, radii: []const f32) void {
    const last: f32 = @floatFromInt(@max(1, radii.len - 1));
    for (radii, 0..) |radius, i| {
        const at = between_points(from, to, 0.1 + 0.7 * @as(f32, @floatFromInt(i)) / last);
        const aside = (@as(f32, @floatFromInt(i % 3)) - 1) * 1.8;
        self.blisters.take().* = .{
            .at = .{ at[0], at[1] + aside },
            .radius = radius,
            .level = level,
            .waits = @intCast(8 + (i * 5) % 12),
            .life = @intCast(13 + @as(usize, @intFromFloat(radius))),
        };
    }
}

fn between_points(from: [2]f32, to: [2]f32, share: f32) [2]f32 {
    return .{ std.math.lerp(from[0], to[0], share), std.math.lerp(from[1], to[1], share) };
}

fn lies(self: *Splash, at: [2]f32, level: u2, life: u8, comes: u8) *Stain {
    const on = self.stains.take();
    on.* = .{
        .at = at,
        .level = level,
        .life = life,
        .comes = comes,
        .seed = @intCast(self.rng.next() % 99),
    };
    return on;
}

fn between(self: *Splash, low: f32, high: f32) f32 {
    const share = @as(f32, @floatFromInt(self.rng.next() % 4096)) / 4096;
    return low + (high - low) * share;
}

/// a film frame on
pub fn step(self: *Splash) void {
    for (&self.stains.items) |*stain| if (stain.live()) {
        stain.age += 1;
    };
    for (&self.clots.items) |*clot| if (clot.live()) self.flies(clot);
    for (&self.gushes.items) |*gush| if (gush.live()) self.falls(gush);
    for (&self.blisters.items) |*blister| {
        if (!blister.live()) continue;
        if (blister.waits > 0) {
            blister.waits -= 1;
            continue;
        }
        blister.age += 1;
        if (blister.age != blister.life + 1) continue;
        self.fling(blister.at, blister.radius, blister.level, 2, bursts);
    }
}

const bursts: Fan = .{ .way = -90, .wide = 200, .power = 1.1, .radius = 1.5, .rests = 24 };

fn flies(self: *Splash, clot: *Clot) void {
    clot.at[0] += clot.going[0];
    clot.at[1] += clot.going[1];
    clot.up += clot.rising;
    clot.rising -= clot.falls;
    if (clot.up > 0) return;
    const way: Way = if (clot.going[0] >= 0) .right else .left;
    if (clot.rests > 0) self.blot(clot.at, clot.radius * 1.6, clot.level, way, clot.rests);
    clot.radius = 0;
}

fn falls(self: *Splash, gush: *Gush) void {
    gush.age += 1;
    for (&gush.chains) |*chain| for (chain.lobes[0..chain.n], 0..) |*lobe, i| {
        if (lobe.down) continue;
        const place = lobe.place(gush);
        if (place[1] > 0) continue;
        lobe.down = true;
        if (i % 2 != 0 and gush.size <= 1.2) continue;
        const way: Way = if (lobe.going >= 0) .right else .left;
        const at = [2]f32{ gush.at[0] + place[0], gush.at[1] + 1 };
        self.blot(at, lobe.radius * 1.7, gush.level, way, 38);
    };
}

/// nothing flies or lies there
pub fn clean(self: *const Splash) bool {
    for (&self.clots.items) |*clot| if (clot.live()) return false;
    for (&self.gushes.items) |*gush| if (gush.live()) return false;
    for (&self.stains.items) |*stain| if (stain.live()) return false;
    for (&self.blisters.items) |*blister| if (blister.live()) return false;
    return true;
}

test "splash: what is thrown lands as blots near where it was, and all of it dries" {
    const t = std.testing;
    for (0..3) |level| {
        var splash: Splash = .{};
        splash.pour(.{ 100, 50 }, 14, @intCast(level), -60, 1.35);
        splash.fling(.{ 100, 50 }, 12, @intCast(level), 5, .{});
        splash.smear(.{ 100, 50 }, .{ 195, 50 }, @intCast(level), 7.5, 66);
        splash.swell(.{ 100, 50 }, .{ 195, 50 }, @intCast(level), &.{ 3, 5, 4 });
        try t.expect(!splash.clean());
        var most: usize = 0;
        for (0..160) |_| {
            splash.step();
            var lying: usize = 0;
            for (&splash.stains.items) |*stain| if (stain.live()) {
                lying += 1;
                // the first whip leans back as far as this
                try t.expect(stain.n > 0 and stain.at[0] > 35 and stain.at[0] < 230);
                try t.expect(@abs(stain.at[1] - 50) < 20);
            };
            most = @max(most, lying);
        }
        try t.expect(most > 8);
        try t.expect(splash.clean());
    }
}
