//! what flies off the wheel, another thing a level: sparks, drops of slag, arcs

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const wheel_parts = @import("wheel_parts.zig");

const float = kit.float;
const noise = kit.noise;

pub const Throw = struct {
    level: usize,
    n: usize,
    aim: f64,
    fan: f64,
    speed: f64,
    // the grass it falls on
    floor: f64 = kit.ground,
};

pub fn throw(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Throw) void {
    switch (how.level) {
        0 => kit.sparks(c, at, age, seed, .{
            .n = how.n,
            .aim = how.aim,
            .fan = how.fan,
            .speed = how.speed,
        }),
        1 => slag(c, at, age, seed, how),
        else => arcs(c, at, age, seed, how),
    }
}

/// drops of molten shell: fat, heavy, they splash flat and glow on in the grass
fn slag(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Throw) void {
    const accent = wheel_parts.accents[1];
    const fall = 0.42;
    for (0..how.n) |k| {
        const aim = how.aim + (noise(k + seed * 3, 7) - 0.5) * 2 * how.fan;
        const push = kit.polar(.{ 0, 0 }, aim, how.speed * (0.4 + 0.5 * noise(k * 7 + seed, 11)));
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
                c.put(x + i, y + 1, accent[3]);
                if (@abs(i) < half) c.put(x + i, y, tone);
            }
            continue;
        }
        // a drop hangs long as it climbs and sits round as it falls
        const speed = up - fall * now;
        const way: f64 = if (speed > 0) 1 else -1;
        const long: f64 = if (@abs(speed) > 1) 3 else 2;
        const big = k % 2 == 0;
        var i: f64 = 0;
        while (i < long) : (i += 1) {
            const tone = accent[if (i == 0) 1 else 2];
            c.put(x, y + i * way, tone);
            if (big or i == 0) c.put(x + 1, y + i * way, if (i == 0) accent[2] else accent[3]);
        }
        c.put(x, y + long * way, accent[3]);
        if (now < 6) c.put(x, y, if (now < 3) .snow else .sand);
    }
}

/// a jagged bolt that jumps off the blades and is another one the next frame
fn arcs(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Throw) void {
    const life = 5;
    if (age >= life) return;
    // few and long: many short ones are a tangle
    if (how.n < 3 and seed % 3 != 0) return;
    for (0..(how.n + 3) / 4) |k| {
        const aim = how.aim + (noise(k + seed * 3, 7) - 0.5) * 2.2 * how.fan;
        const reach = (6 + how.speed) * (0.9 + 1.1 * noise(k + seed, 5));
        const from = reach * 0.16 * float(age);
        bolt(c, kit.polar(at, aim, from), kit.polar(at, aim, from + reach), seed + k + age, age);
    }
}

pub fn bolt(c: Canvas, a: [2]f64, b: [2]f64, seed: usize, age: usize) void {
    const accent = wheel_parts.accents[2];
    const joints = 4;
    var from = a;
    const across = std.math.radiansToDegrees(std.math.atan2(b[1] - a[1], b[0] - a[0])) + 90;
    for (1..joints + 1) |i| {
        const side: f64 = if ((i + seed) % 2 == 0) 1 else -1;
        const off = if (i == joints) 0 else side * (1 + 2 * noise(i + seed, 13));
        var to = kit.polar(kit.mix(a, b, float(i) / joints), across, off);
        to[1] = @min(to[1], kit.ground);
        c.line(from[0], from[1] + 1, to[0], to[1] + 1, &.{accent[3]});
        c.line(from[0], from[1], to[0], to[1], &.{accent[if (age < 3) 0 else 1]});
        from = to;
    }
}
