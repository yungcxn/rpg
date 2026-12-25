//! what flies off the loose wheel, another thing a level: sparks, drops of slag, arcs

const std = @import("std");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const wheel_rim = @import("rim.zig");

const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

pub const Throw = struct {
    level: usize,
    n: usize,
    aim: f64,
    fan: f64,
    speed: f64,
    // the grass it falls on
    floor: f64,
};

pub fn throw(pen: anytype, at: [2]f64, age: usize, seed: usize, how: Throw) void {
    switch (how.level) {
        0 => cyborg_ink.sparks(pen, at, age, seed, .{
            .n = how.n,
            .aim = how.aim,
            .fan = how.fan,
            .speed = how.speed,
            .ground = how.floor,
        }),
        1 => slag(pen, at, age, seed, how),
        else => arcs(pen, at, age, seed, how),
    }
}

pub const Dust = struct { n: usize, lean: f64, floor: f64 };

/// balls of it in a row on the grass at `at`
pub fn dust(pen: anytype, at: [2]f64, age: usize, seed: usize, how: Dust) void {
    for (0..how.n) |k| {
        const row = (float(k) - float(how.n - 1) / 2) * 5;
        const x = at[0] + row + how.lean * @sqrt(float(age));
        const y = at[1] - 1 - float(k % 2) * 2;
        cyborg_ink.puff(pen, x, y, 2.6 + float(k % 2), age + k, 17, seed + k, how.floor + 1);
    }
}

/// drops of molten shell: fat, heavy, they splash flat and glow on in the grass
fn slag(pen: anytype, at: [2]f64, age: usize, seed: usize, how: Throw) void {
    const accent = wheel_rim.accents[1];
    const fall = 0.42;
    for (0..how.n) |k| {
        const aim = how.aim + (noise(k + seed * 3, 7) - 0.5) * 2 * how.fan;
        const speed = how.speed * (0.4 + 0.5 * noise(k * 7 + seed, 11));
        const push = cyborg_ink.polar(.{ 0, 0 }, aim, speed);
        const up = 1.3 - push[1];
        const land = (up + @sqrt(@max(0, up * up + 2 * fall * (how.floor - at[1])))) / fall;
        const now = float(age);
        const lain = now - land;
        const rest = 7 + 9 * noise(k + seed, 4);
        if (lain > rest) continue;
        const live = @min(now, land);
        const x = @round(at[0] + push[0] * live * 0.8);
        const y = @round(@min(how.floor, at[1] - up * live + fall * live * live / 2));
        if (lain > 0) {
            const tone = accent[if (lain < rest * 0.4) 1 else 2];
            const half: f64 = if (lain < 2 or lain > rest * 0.6) 1 else 2;
            var i = -half;
            while (i <= half) : (i += 1) {
                pen.put(x + i, y + 1, accent[3]);
                if (@abs(i) < half) pen.put(x + i, y, tone);
            }
            continue;
        }
        // a drop hangs long as it climbs and sits round as it falls
        const climbs = up - fall * now;
        const way: f64 = if (climbs > 0) 1 else -1;
        const long: f64 = if (@abs(climbs) > 1) 3 else 2;
        const big = k % 2 == 0;
        var i: f64 = 0;
        while (i < long) : (i += 1) {
            const tone = accent[if (i == 0) 1 else 2];
            pen.put(x, y + i * way, tone);
            if (big or i == 0) pen.put(x + 1, y + i * way, if (i == 0) accent[2] else accent[3]);
        }
        pen.put(x, y + long * way, accent[3]);
        if (now < 6) pen.put(x, y, if (now < 3) .snow else .sand);
    }
}

/// a jagged bolt that jumps off the blades and is another one the next frame
fn arcs(pen: anytype, at: [2]f64, age: usize, seed: usize, how: Throw) void {
    const life = 5;
    if (age >= life) return;
    // few and long: many short ones are a tangle
    if (how.n < 3 and seed % 3 != 0) return;
    for (0..(how.n + 3) / 4) |k| {
        const aim = how.aim + (noise(k + seed * 3, 7) - 0.5) * 2.2 * how.fan;
        const reach = (6 + how.speed) * (0.9 + 1.1 * noise(k + seed, 5));
        const from = reach * 0.16 * float(age);
        const near = cyborg_ink.polar(at, aim, from);
        const far = cyborg_ink.polar(at, aim, from + reach);
        bolt(pen, near, far, seed + k + age, age, how.floor);
    }
}

pub fn bolt(pen: anytype, a: [2]f64, b: [2]f64, seed: usize, age: usize, floor: f64) void {
    const accent = wheel_rim.accents[2];
    const joints = 4;
    var from = a;
    const across = std.math.radiansToDegrees(trig.atan2(b[1] - a[1], b[0] - a[0])) + 90;
    for (1..joints + 1) |i| {
        const side: f64 = if ((i + seed) % 2 == 0) 1 else -1;
        const off = if (i == joints) 0 else side * (1 + 2 * noise(i + seed, 13));
        var to = cyborg_ink.polar(cyborg_ink.mix(a, b, float(i) / joints), across, off);
        to[1] = @min(to[1], floor);
        cyborg_ink.line(pen, from[0], from[1] + 1, to[0], to[1] + 1, &.{accent[3]});
        cyborg_ink.line(pen, from[0], from[1], to[0], to[1], &.{accent[if (age < 3) 0 else 1]});
        from = to;
    }
}
