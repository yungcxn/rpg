//! the hot arm's fire: bursts that cool from below, tongues, stars, rings of dust, the fuse's spark

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const hot_iron = @import("hot_iron.zig");
const kit = @import("../kit.zig");

const Pen = hot_iron.Pen;
const Color = hot_iron.Color;
const float = hot_iron.float;
const noise = hot_iron.noise;
const ground = hot_iron.ground;

/// the heart of a fire to its smoke, by heat; a cold core only blows powder
pub const cooling = [4][5]Color{
    .{ .sand, .peach, .rust, .wine, .wine },
    .{ .sand, .orange, .red, .wine, .wine },
    .{ .snow, .sand, .orange, .red, .wine },
    .{ .snow, .sand, .sand, .orange, .red },
};

const Lobe = struct { x: f64, y: f64, r: f64 };

/// one body out of round lumps: white where it is deep, cooling from its rim and from below,
/// holes open in it, its last colour is smoke
fn body(pen: Pen, lobes: []const Lobe, heat: usize, cool: f64, seed: usize) void {
    var x0: f64 = 999;
    var x1: f64 = 0;
    var y0: f64 = 999;
    var y1: f64 = 0;
    for (lobes) |lobe| {
        x0 = @min(x0, @floor(lobe.x - lobe.r));
        x1 = @max(x1, lobe.x + lobe.r);
        y0 = @min(y0, @floor(lobe.y - lobe.r));
        y1 = @max(y1, lobe.y + lobe.r);
    }
    y0 = @max(0, y0);
    const tall = @max(1, y1 - y0);
    var y = y0;
    while (y <= @min(y1, ground + 2)) : (y += 1) {
        var x = @max(0, x0);
        while (x <= x1) : (x += 1) {
            var deep: f64 = 0;
            for (lobes) |lobe| {
                if (lobe.r < 0.8) continue;
                const d = std.math.hypot(x - lobe.x, y - lobe.y);
                deep = @max(deep, @min(1, (lobe.r - d + 0.4) / @max(4, lobe.r)));
            }
            if (deep <= 0) continue;
            const cell = noise(@intFromFloat((x + y) / 3 + 40), @as(usize, @intFromFloat(
                (y - x) / 3 + 90,
            )) + seed);
            if (cool > 0.4 and cell < (cool - 0.4) * 1.9 - deep * 0.3) continue;
            const high = (y1 - y) / tall;
            const warm = deep * 1.15 + 0.2 - cool * 1.15 + high * 0.24 + (cell - 0.5) * 0.12;
            const step: usize = @intFromFloat(@min(4, @max(0, @floor(warm * 5))));
            pen.layer.put(x, y, cooling[heat][4 - step]);
        }
    }
    kit.lay(pen.c, pen.layer, if (cool < 0.75) .wine else .rust, ground + 3);
}

/// the way a hot thing came: one tail, fat and bright at it, thin and dark at its end
pub fn tail(c: Canvas, way: []const [2]f64, wide: f64, heat: usize) void {
    const last = float(way.len - 1);
    var k = way.len - 1;
    while (k > 0) : (k -= 1) {
        const u = float(k) / last;
        const tone = cooling[heat][@min(4, 1 + @as(usize, @intFromFloat(u * 3.4)))];
        const w = wide * (1 - u);
        kit.bar(c, way[k], way[k - 1], @max(1, w), @max(1, w + wide / last), &.{tone});
    }
}

pub const Boom = struct {
    size: f64,
    heat: usize,
    life: f64 = 15,
    seed: usize = 0,
    // px it climbs in its life
    rise: f64 = 7,
    // thrown this way, else round
    aim: ?f64 = null,
    flat: f64 = 0.8,
};

/// a dark small ball for one frame, then all of it at once, then it cools, climbs and tears
pub fn boom(pen: Pen, at: [2]f64, age: usize, how: Boom) void {
    const now = float(age);
    if (now >= how.life) return;
    if (age == 0) {
        pen.layer.disc(at[0], at[1], how.size * 0.5, .red, 1);
        pen.layer.disc(at[0], at[1], how.size * 0.28, cooling[how.heat][1], 1);
        return kit.lay(pen.c, pen.layer, .wine, ground + 2);
    }
    const grown = 1 - std.math.pow(f64, 0.42, now);
    const cool = now / how.life;
    var lobes: [10]Lobe = undefined;
    for (&lobes, 0..) |*lobe, k| {
        const own = noise(k * 7 + how.seed, 3);
        const turn = float(k) * 36 + 24 * own;
        const far = if (k == 0) 0 else how.size * (0.42 + 0.28 * noise(k + how.seed, 11));
        const p = kit.polar(.{ 0, 0 }, turn, far * grown + now * 0.25);
        const push = if (how.aim) |aim|
            kit.polar(.{ 0, 0 }, aim, how.size * (0.2 + own) * grown)
        else
            [2]f64{ 0, 0 };
        const dies = 1 - @max(0, cool - 0.35 - 0.3 * own) * 1.7;
        const r: f64 = if (k == 0) 0.62 else 0.28 + 0.2 * own;
        lobe.* = .{
            .x = at[0] + p[0] + push[0],
            .y = at[1] + (p[1] + push[1]) * how.flat - how.rise * cool * (0.6 + own),
            .r = how.size * r * grown * dies,
        };
    }
    body(pen, &lobes, how.heat, cool, how.seed);
}

/// what a mouth spits: fat at the lips, a point ahead, torn off the lips as it dies
pub fn tongue(
    pen: Pen,
    at: [2]f64,
    aim: f64,
    age: usize,
    long: f64,
    heat: usize,
    seed: usize,
) void {
    if (age > 7) return;
    const now = float(age);
    const grown = ([8]f64{ 0.7, 1, 1.05, 1.1, 1.14, 1.18, 1.2, 1.22 })[age];
    const from = long * ([8]f64{ 0, 0, 0.1, 0.24, 0.4, 0.55, 0.7, 0.8 })[age];
    var lobes: [9]Lobe = undefined;
    for (&lobes, 0..) |*lobe, k| {
        const u = float(k) / 8;
        const far = from + (long * grown - from) * u;
        const sway = (noise(k + seed, age / 2) - 0.5) * long * 0.16 * u;
        const p = hot_iron.local(at, aim, far, sway);
        const fat = 0.1 + 0.26 * @sin(@min(1, u * 1.7 + 0.25) * 1.9);
        const slim = (1 - u * 0.75) * (1 - now / 10);
        lobe.* = .{ .x = p[0], .y = p[1], .r = long * fat * slim };
    }
    body(pen, &lobes, heat, now / 9, seed);
}

/// two frames of light: long thin points, `turn` degrees off the plus
pub fn star(c: Canvas, at: [2]f64, age: usize, size: f64, turn: f64, tone: Color) void {
    if (age > 2) return;
    // never upright: a plus would read as a cross
    const tilt = turn + 27;
    const long = size * ([3]f64{ 1, 1.25, 0.8 })[age];
    for (0..8) |k| {
        const far = if (k % 2 == 0) long else long * 0.5;
        const from: f64 = if (age == 2) far * 0.5 else 0;
        const aim = tilt + float(k) * 45;
        const a = kit.polar(at, aim, from);
        const b = kit.polar(at, aim, far);
        kit.bar(c, a, kit.mix(a, b, 0.55), if (age == 2) 1 else 2.6, 1, &.{tone});
        kit.bar(c, a, b, 1, 1, &.{.snow});
    }
}

/// dust pressed out along the ground all round: a flat ring of tufts, higher at its front
pub fn ring(c: Canvas, x: f64, age: usize, size: f64, colors: [3]Color, seed: usize) void {
    const life = 13;
    if (age >= life) return;
    const now = float(age);
    const r = size * (1 - std.math.pow(f64, 0.66, now + 1));
    const fat = (2.2 + size / 24) * (1 - now / (life + 2));
    const steps: usize = @intFromFloat(@max(24, r * 5));
    for (0..3) |layer| for (0..steps) |k| {
        const u = float(k) / float(steps);
        // it tears into a few long pieces, not into beads
        const piece: usize = @intFromFloat(u * 11);
        const own = noise(piece + seed, 7);
        if (now > 2 and own < (now - 1) / 9) continue;
        const a = u * kit.tau;
        const lumpy = 0.9 + 0.7 * @sin(a * 7 + float(seed)) * @sin(a * 4 + 1);
        const wide = r * (0.9 + 0.22 * own);
        const px = x + @cos(a) * wide;
        const py = ground + 1 + @sin(a) * wide * 0.3;
        const tuft = fat * lumpy * (1 + 0.25 * @sin(a));
        const off = float(layer);
        const slim = @max(0.5, tuft - off * 1.1);
        c.disc(px - off * 0.4, py - tuft * 0.4 - off * 0.9, slim, colors[2 - layer], 1);
    };
}

/// where something will come down: a dark flat spot that closes in and warms, there from the start
pub fn shadow(c: Canvas, x: f64, u: f64, wide: f64, heat: usize) void {
    const half = wide * (0.45 + 0.55 * u);
    const rows: f64 = if (wide > 6) 2 else 1;
    var dy = -rows;
    while (dy <= rows) : (dy += 1) {
        const reach = half * @sqrt(1 - (dy / (rows + 0.6)) * (dy / (rows + 0.6)));
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const even = @mod(@round(x + dx) + dy, 2) == 0;
            if (u < 0.45 and !even) continue;
            const inner = @abs(dx) < reach * 0.5 and dy == 0;
            c.put(x + dx, ground + 1 + dy, if (u > 0.7 and inner)
                hot_iron.light(heat)
            else
                .navy);
        }
    }
}

/// the spark on the fuse: a small white star that spits back
pub fn spark(pen: Pen, x: f64, heat: usize) void {
    const at = [2]f64{ x, ground };
    kit.glow(pen.c, x, 12 + 3 * float(heat), hot_iron.light(heat));
    boom(pen, .{ x, ground - 2 }, 2 + pen.t % 2, .{ .size = 5, .heat = heat, .seed = pen.t });
    star(pen.c, .{ x, ground - 2 }, pen.t % 2, 6, if (pen.t % 4 < 2) 0 else 22, .sand);
    kit.sparks(pen.c, at, pen.t % 5, pen.t / 5, .{ .n = 4, .aim = -130, .fan = 40, .speed = 3.4 });
}

/// shards of the core: angular pieces, bright, on arcs, dying in the grass
pub fn shards(
    pen: Pen,
    at: [2]f64,
    age: usize,
    n: usize,
    speed: f64,
    heat: usize,
    seed: usize,
) void {
    // they come out of the fire, never seen in it
    if (age < 3) return;
    for (0..n) |k| {
        const own = noise(k * 5 + seed, 13);
        const aim = std.math.degreesToRadians(-90 + (float(k) / float(@max(2, n) - 1) - 0.5) * 170);
        const v = speed * (0.6 + 0.6 * own);
        const now = float(age);
        const vy = @sin(aim) * v;
        const fall = 0.34;
        const drop = @max(1, ground + 1 - at[1]);
        const lands = (-vy + @sqrt(vy * vy + 2 * fall * drop)) / fall;
        const live = @min(now, lands);
        const lain = now - lands;
        if (lain > 10 + 8 * own) continue;
        const x = at[0] + @cos(aim) * v * live;
        const y = at[1] + vy * live + fall * live * live / 2;
        const step = @min(4, age / 6 + @as(usize, if (lain > 0) 1 else 0));
        const tone = cooling[heat][step];
        const long: f64 = if (own > 0.5) 3 else 2;
        if (lain > 0) {
            pen.c.line(x - long / 2, y, x + long / 2, y, &.{tone});
            pen.c.put(x, y + 1, .ink);
            continue;
        }
        const lean: f64 = if ((age / 2 + k) % 2 == 0) 1 else -1;
        const back = if (age < 8) tone else .ink;
        pen.c.line(x - lean, y + long / 2 + 1, x + lean + 1, y - long / 2 + 1, &.{back});
        pen.c.line(x - lean, y + long / 2, x + lean, y - long / 2, &.{tone});
        pen.c.put(x, y, cooling[heat][step -| 1]);
        pen.c.put(x + 1, y, tone);
    }
}
