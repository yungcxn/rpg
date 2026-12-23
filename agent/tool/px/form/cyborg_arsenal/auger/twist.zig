//! the light of the drill: threads round an axis, the turning blow, what flies off by level

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");

const float = kit.float;
const ground = kit.ground;
pub const Color = kit.Color;

/// how many of the rising `steps` v has passed: the place in a ramp
pub fn tier(v: f64, steps: []const f64) usize {
    var n: usize = 0;
    for (steps) |step| n += @intFromBool(v >= step);
    return n;
}

/// threads of light, the lit side first
pub const amber: [4]Color = .{ .snow, .sand, .orange, .rust };
pub const rose: [4]Color = .{ .snow, .peach, .pink, .purple };
pub const frost: [4]Color = .{ .snow, .sky, .blue, .navy };
/// thread, coil and stack k have the same colour everywhere; a level opens the next
pub const threads = [3][4]Color{ amber, rose, frost };

pub const Side = enum { behind, front };

pub const Helix = struct {
    a: [2]f64,
    b: [2]f64,
    r0: f64,
    r1: f64,
    turns: f64,
    phase: f64,
    from: f64 = 0,
    to: f64 = 1,
    thick: f64 = 2.4,
    ramp: [4]Color = amber,
    floor: f64 = ground + 1,
    // how round the coils are seen: 0 from the side
    open: f64 = 0.28,
};

/// a thread wound round the way from a to b, thick where it passes in front
pub fn helix(layer: Canvas, how: Helix, side: Side) void {
    const dx = how.b[0] - how.a[0];
    const dy = how.b[1] - how.a[1];
    const long = @max(1, std.math.hypot(dx, dy));
    const along = [2]f64{ dx / long, dy / long };
    const steps: usize = @intFromFloat(long + how.turns * (how.r0 + how.r1) * 3 + 8);
    for (0..steps + 1) |k| {
        const u = float(k) / float(steps);
        if (u < how.from or u > how.to) continue;
        const angle = how.phase + how.turns * kit.tau * u;
        const near = @cos(angle);
        if ((near < 0) != (side == .behind)) continue;
        const r = how.r0 + (how.r1 - how.r0) * u;
        const off = @sin(angle) * r;
        const lead = near * r * how.open;
        const x = how.a[0] + dx * u + along[0] * lead - along[1] * off;
        const y = how.a[1] + dy * u + along[1] * lead + along[0] * off;
        // it thins out toward its tail
        const live = @min(1, (u - how.from) / @max(0.01, how.to - how.from) * 2.2 + 0.15);
        const thick = how.thick * live * (if (near < 0) @as(f64, 0.55) else 0.6 + 0.4 * near);
        const tone = tier(-near, &.{ -0.55, 0, 0.6 });
        blot(layer, x, y, thick, how.ramp[tone], how.floor);
    }
}

pub fn blot(layer: Canvas, x: f64, y: f64, thick: f64, tone: Color, floor: f64) void {
    const n: usize = @intFromFloat(@max(1, @round(thick)));
    for (0..n) |i| for (0..n) |j| {
        const py = y + float(j) - float(n / 2);
        if (py <= floor) layer.put(x + float(i) - float(n / 2), py, tone);
    };
}

pub const Wheel = struct {
    size: f64,
    ramp: [4]Color = amber,
    blades: usize = 6,
    seed: usize = 0,
    way: f64 = 1,
    squash: f64 = 0.86,
};

/// a drill's blow: bent blades of unequal length that turn with the bit and tear off outwards
pub fn pinwheel(c: Canvas, layer: Canvas, at: [2]f64, age: usize, how: Wheel) void {
    if (age > 6) return;
    const now = float(age);
    const grown = ([7]f64{ 0.72, 1, 1.06, 1.12, 1.18, 1.22, 1.25 })[age];
    const hollow = ([7]f64{ 0, 0, 0.26, 0.45, 0.62, 0.76, 0.88 })[age];
    for (0..how.blades) |k| {
        const own = kit.noise(k * 3 + how.seed, 4);
        const long = how.size * grown * (if (k % 2 == 0) 0.9 + 0.2 * own else 0.5 + 0.2 * own);
        const root = float(k) * 360 / float(how.blades) + 24 * own + how.way * now * 9;
        var s: f64 = hollow;
        while (s <= 1) : (s += 0.5 / long) {
            const p = kit.polar(.{ 0, 0 }, root + how.way * 62 * s * s, long * s);
            const wide = how.size * 0.36 * (1 - s) * (1 - now / 9) + 0.8;
            const tone = tier(s, &.{ 0.62 - now * 0.12, 0.85 });
            blot(layer, at[0] + p[0], at[1] + p[1] * how.squash, wide, how.ramp[
                @min(3, tone + age / 3)
            ], 63);
        }
    }
    kit.lay(c, layer, if (age < 2) how.ramp[3] else .ink, 63);
}

/// a coil that is lost: it flies open flat over the grass, in four arcs that shorten
pub fn broken(c: Canvas, layer: Canvas, at: [2]f64, age: usize, ramp: [4]Color, seed: usize) void {
    if (age > 8) return;
    const now = float(age);
    const r = 9 + 15 * (1 - std.math.pow(f64, 0.72, now + 1));
    const long = 62 * (1 - now / 9);
    for (0..4) |k| {
        const from = float(k) * 90 + 30 * kit.noise(k + seed, 6) + now * 11;
        var a: f64 = 0;
        while (a < long) : (a += 2) {
            const p = kit.polar(.{ 0, 0 }, from + a, r + 2 * float(k % 2));
            const tone: usize = if (a > long * 0.6) 0 else 1;
            const thick: f64 = if (age < 5) 2 else 1;
            const cooled = ramp[@min(3, tone + age / 4)];
            blot(layer, at[0] + p[0], at[1] + p[1] * 0.42, thick, cooled, 63);
        }
    }
    kit.lay(c, layer, .ink, 63);
}

/// what a bite throws off: 1 chips that burn out, 2 and curled shavings, 3 and forks of light
pub fn chips(c: Canvas, at: [2]f64, age: usize, level: usize, aim: f64, seed: usize) void {
    kit.sparks(c, at, age, seed, .{
        .n = if (level == 0) 5 else 3,
        .aim = aim,
        .fan = 34,
        .speed = 6,
        .life = 10,
        .colors = &amber,
    });
    if (level >= 1) shavings(c, at, age, 2 + level, aim, seed);
    if (level >= 2) forks(c, at, age, 2, aim, seed);
}

/// curls cut off by the thread: small hooks that turn as they fall and lie a while
pub fn shavings(c: Canvas, at: [2]f64, age: usize, n: usize, aim: f64, seed: usize) void {
    for (0..n) |k| {
        const own = kit.noise(k * 5 + seed, 8);
        const go = kit.polar(.{ 0, 0 }, aim + (own - 0.5) * 90, 1.4 + 1.2 * own);
        const now = float(age);
        if (now > 11 + 5 * own) continue;
        const y = @min(ground, at[1] + (go[1] - 0.8) * now + 0.21 * now * now);
        const x = at[0] + go[0] * @min(now, 14);
        const turn = @floor(now / 2 + float(k)) * 90;
        const tone = tier(now, &.{ 3, 6, 11 });
        for (0..5) |s| {
            const p = kit.polar(.{ x, y - 1 }, turn + float(s) * 48, 1.9);
            c.put(p[0], @min(ground + 1, p[1]), rose[@min(3, tone + s / 3)]);
        }
    }
}

/// light that jumps: a broken line of three strokes, another way each second frame
pub fn forks(c: Canvas, at: [2]f64, age: usize, n: usize, aim: f64, seed: usize) void {
    if (age > 7) return;
    for (0..n) |k| {
        const own = seed * 11 + k * 7 + age / 2;
        var p = kit.polar(at, aim + float(k) * 40 - 20, 3 + float(age));
        var way = aim + float(k) * 50 - 25;
        for (0..3) |s| {
            const turned: f64 = if (s % 2 == 0) 38 else -46;
            way += turned * (0.6 + 0.6 * kit.noise(own, s));
            const q = kit.polar(p, way, 3 + 4 * kit.noise(own + s, 3));
            c.line(p[0], p[1] + 1, q[0], q[1] + 1, &.{.navy});
            c.line(p[0], p[1], q[0], q[1], &.{if (age < 3 or s == 0) .snow else .sky});
            p = q;
        }
    }
}

/// the thread as a cord from a to b, slack or drawn tight, light running along it
pub fn cord(layer: Canvas, a: [2]f64, b: [2]f64, sag: f64, t: usize, ramp: [4]Color) void {
    const via = [2]f64{ (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + sag };
    const long = std.math.hypot(b[0] - a[0], b[1] - a[1]) + @abs(sag);
    var d: f64 = 0;
    while (d <= long) : (d += 0.5) {
        const p = kit.bend(a, via, b, d / long);
        const wave = 1.3 * @sin(d * 0.35 - float(t) * 1.1);
        const lit = @mod(d - float(t) * 4, 14) < 6;
        blot(layer, p[0], @min(ground, p[1] + wave), 2, if (lit) ramp[0] else ramp[1], 63);
    }
}
