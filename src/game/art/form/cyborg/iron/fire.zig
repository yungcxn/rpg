//! the hot arm's fire: bursts that cool from below, tongues, stars, rings of dust, shards

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const metal = @import("metal.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// the heart of a fire to its smoke, by heat; a cold core only blows powder
const cooling = [4][5]Color{
    .{ .sand, .peach, .rust, .wine, .wine },
    .{ .sand, .orange, .red, .wine, .wine },
    .{ .snow, .sand, .orange, .red, .wine },
    .{ .snow, .sand, .sand, .orange, .red },
};

const Lobe = struct { x: f64, y: f64, r: f64 };

// one body out of round lumps: white where it is deep, cooling from its rim and from below,
// holes open in it, its last color is smoke
fn body(pane: anytype, lobes: []const Lobe, heat: usize, cool: f64, seed: usize) void {
    var low = [2]f64{ std.math.inf(f64), std.math.inf(f64) };
    var high = [2]f64{ -std.math.inf(f64), -std.math.inf(f64) };
    for (lobes) |lobe| {
        low = .{ @min(low[0], @floor(lobe.x - lobe.r)), @min(low[1], @floor(lobe.y - lobe.r)) };
        high = .{ @max(high[0], lobe.x + lobe.r), @max(high[1], lobe.y + lobe.r) };
    }
    const top = pane.ground - metal.strip_ground;
    // one taller than the strips' frame warms as if it ended there
    const tall = @max(1, high[1] - @max(top, low[1]));
    var y = low[1];
    while (y <= @min(high[1], pane.ground + 2)) : (y += 1) {
        var x = low[0];
        while (x <= high[0]) : (x += 1) {
            const deep = depth(lobes, x, y);
            if (deep <= 0) continue;
            const across = x - pane.left;
            const down = y - top;
            const cell = noise(
                @intFromFloat(@max(0, (across + down) / 3 + 40)),
                @as(usize, @intFromFloat(@max(0, (down - across) / 3 + 90))) + seed,
            );
            if (cool > 0.4 and cell < (cool - 0.4) * 1.9 - deep * 0.3) continue;
            const over = (high[1] - y) / tall;
            const warm = deep * 1.15 + 0.2 - cool * 1.15 + over * 0.24 + (cell - 0.5) * 0.12;
            const step: usize = @intFromFloat(@min(4, @max(0, @floor(warm * 5))));
            pane.layer.put(x, y, cooling[heat][4 - step]);
        }
    }
    pane.layer.lay(pane.c, if (cool < 0.75) .wine else .rust, pane.ground + 3);
}

// how deep in the lumps a px is, 0 outside
fn depth(lobes: []const Lobe, x: f64, y: f64) f64 {
    var deep: f64 = 0;
    for (lobes) |lobe| {
        if (lobe.r < 0.8) continue;
        const dx = x - lobe.x;
        const dy = y - lobe.y;
        const reach = lobe.r + 0.4;
        if (dx * dx + dy * dy >= reach * reach) continue;
        deep = @max(deep, @min(1, (lobe.r - trig.hypot(dx, dy) + 0.4) / @max(4, lobe.r)));
    }
    return deep;
}

/// the way a hot thing came: one tail, fat and bright at it, thin and dark at its end
pub fn tail(pen: anytype, way: []const [2]f64, wide: f64, heat: usize) void {
    const last = float(way.len - 1);
    var k = way.len - 1;
    while (k > 0) : (k -= 1) {
        const u = float(k) / last;
        const tone = cooling[heat][@min(4, 1 + @as(usize, @intFromFloat(u * 3.4)))];
        const w = wide * (1 - u);
        cyborg_ink.bar(pen, way[k], way[k - 1], @max(1, w), @max(1, w + wide / last), &.{tone});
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
pub fn boom(pane: anytype, at: [2]f64, age: usize, how: Boom) void {
    const now = float(age);
    if (now >= how.life) return;
    if (age == 0) {
        cyborg_ink.disc(pane.layer, at[0], at[1], how.size * 0.5, .red, 1);
        cyborg_ink.disc(pane.layer, at[0], at[1], how.size * 0.28, cooling[how.heat][1], 1);
        return pane.layer.lay(pane.c, .wine, pane.ground + 2);
    }
    const grown = 1 - metal.power(0.42, age);
    const cool = now / how.life;
    var lobes: [10]Lobe = undefined;
    for (&lobes, 0..) |*lobe, k| {
        const own = noise(k * 7 + how.seed, 3);
        const turn = float(k) * 36 + 24 * own;
        const far = if (k == 0) 0 else how.size * (0.42 + 0.28 * noise(k + how.seed, 11));
        const p = cyborg_ink.polar(.{ 0, 0 }, turn, far * grown + now * 0.25);
        const push = if (how.aim) |aim|
            cyborg_ink.polar(.{ 0, 0 }, aim, how.size * (0.2 + own) * grown)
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
    body(pane, &lobes, how.heat, cool, how.seed);
}

pub const Tongue = struct { long: f64, heat: usize, seed: usize };

/// what a mouth spits: fat at the lips, a point ahead, torn off the lips as it dies
pub fn tongue(pane: anytype, at: [2]f64, aim: f64, age: usize, how: Tongue) void {
    if (age > 7) return;
    const now = float(age);
    const long = how.long;
    const grown = ([8]f64{ 0.7, 1, 1.05, 1.1, 1.14, 1.18, 1.2, 1.22 })[age];
    const from = long * ([8]f64{ 0, 0, 0.1, 0.24, 0.4, 0.55, 0.7, 0.8 })[age];
    var lobes: [9]Lobe = undefined;
    for (&lobes, 0..) |*lobe, k| {
        const u = float(k) / 8;
        const far = from + (long * grown - from) * u;
        const sway = (noise(k + how.seed, age / 2) - 0.5) * long * 0.16 * u;
        const p = metal.local(at, aim, far, sway);
        const fat = 0.1 + 0.26 * trig.sin(@min(1, u * 1.7 + 0.25) * 1.9);
        const slim = (1 - u * 0.75) * (1 - now / 10);
        lobe.* = .{ .x = p[0], .y = p[1], .r = long * fat * slim };
    }
    body(pane, &lobes, how.heat, now / 9, how.seed);
}

/// two frames of light: long thin points, `turn` degrees off the plus
pub fn star(pen: anytype, at: [2]f64, age: usize, size: f64, turn: f64, tone: Color) void {
    if (age > 2) return;
    // never upright: a plus would read as a cross
    const tilt = turn + 27;
    const long = size * ([3]f64{ 1, 1.25, 0.8 })[age];
    for (0..8) |k| {
        const far = if (k % 2 == 0) long else long * 0.5;
        const from: f64 = if (age == 2) far * 0.5 else 0;
        const aim = tilt + float(k) * 45;
        const a = cyborg_ink.polar(at, aim, from);
        const b = cyborg_ink.polar(at, aim, far);
        const wide: f64 = if (age == 2) 1 else 2.6;
        cyborg_ink.bar(pen, a, cyborg_ink.mix(a, b, 0.55), wide, 1, &.{tone});
        cyborg_ink.bar(pen, a, b, 1, 1, &.{.snow});
    }
}

/// dust pressed out along the ground all round: a flat ring of tufts, higher at its front
pub fn ring(on: anytype, at: [2]f64, age: usize, size: f64, seed: usize) void {
    const life = 13;
    if (age >= life) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const now = float(age);
    const r = size * (1 - metal.power(0.66, age + 1));
    const fat = (2.2 + size / 24) * (1 - now / (life + 2));
    const steps: usize = @intFromFloat(@max(24, r * 5));
    for (0..3) |layer| for (0..steps) |k| {
        const u = float(k) / float(steps);
        // it tears into a few long pieces, not into beads
        const piece: usize = @intFromFloat(u * 11);
        const own = noise(piece + seed, 7);
        if (now > 2 and own < (now - 1) / 9) continue;
        const a = u * std.math.tau;
        const sin = trig.sin(a);
        const lumpy = 0.9 + 0.7 * trig.sin(a * 7 + float(seed)) * trig.sin(a * 4 + 1);
        const wide = r * (0.9 + 0.22 * own);
        const px = at[0] + trig.cos(a) * wide;
        const py = at[1] + 1 + sin * wide * 0.3;
        const tuft = fat * lumpy * (1 + 0.25 * sin);
        const off = float(layer);
        const slim = @max(0.5, tuft - off * 1.1);
        const tone = metal.dust[2 - layer];
        cyborg_ink.disc(pen, px - off * 0.4, py - tuft * 0.4 - off * 0.9, slim, tone, 1);
    };
}

/// where something will come down: a dark flat spot that closes in and warms, there from the
/// start; `u` 0 to 1 as it falls
pub fn shadow(pen: anytype, at: [2]f64, u: f64, wide: f64, heat: usize) void {
    const half = wide * (0.45 + 0.55 * u);
    const rows: f64 = if (wide > 6) 2 else 1;
    var dy = -rows;
    while (dy <= rows) : (dy += 1) {
        const reach = half * @sqrt(1 - (dy / (rows + 0.6)) * (dy / (rows + 0.6)));
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const cell: i64 = @intFromFloat(@round(at[0] + dx) + dy);
            if (u < 0.45 and cell & 1 != 0) continue;
            const inner = @abs(dx) < reach * 0.5 and dy == 0;
            const tone = if (u > 0.7 and inner) metal.light(heat) else .navy;
            pen.put(at[0] + dx, at[1] + 1 + dy, tone);
        }
    }
}

/// the spark on the fuse: a small white star that spits back
pub fn spark(pane: anytype, at: [2]f64, heat: usize) void {
    const t = pane.t;
    pane.glow(at[0], 12 + 3 * float(heat), metal.light(heat));
    const over = [2]f64{ at[0], at[1] - 2 };
    boom(pane, over, 2 + t % 2, .{ .size = 5, .heat = heat, .seed = t });
    star(pane.c, over, t % 2, 6, if (t % 4 < 2) 0 else 22, .sand);
    const back: f64 = if (pane.ahead[1] == 0) -130 else -90;
    cyborg_ink.sparks(pane.c, at, t % 5, t / 5, .{
        .ground = pane.ground,
        .n = 4,
        .aim = back,
        .fan = 40,
        .speed = 3.4,
    });
}

const Shards = struct { n: usize, speed: f64, heat: usize, seed: usize };

/// shards of the core: angular pieces, bright, on arcs, dying in the grass
pub fn shards(pane: anytype, at: [2]f64, age: usize, how: Shards) void {
    // they come out of the fire, never seen in it
    if (age < 3) return;
    const heat = how.heat;
    for (0..how.n) |k| {
        const own = noise(k * 5 + how.seed, 13);
        const spread = (float(k) / float(@max(2, how.n) - 1) - 0.5) * 170;
        const aim = std.math.degreesToRadians(-90 + spread);
        const v = how.speed * (0.6 + 0.6 * own);
        const now = float(age);
        const vy = trig.sin(aim) * v;
        const fall = 0.34;
        const drop = @max(1, pane.ground + 1 - at[1]);
        const lands = (-vy + @sqrt(vy * vy + 2 * fall * drop)) / fall;
        const live = @min(now, lands);
        const lain = now - lands;
        if (lain > 10 + 8 * own) continue;
        const x = at[0] + trig.cos(aim) * v * live;
        const y = at[1] + vy * live + fall * live * live / 2;
        const step = @min(4, age / 6 + @as(usize, if (lain > 0) 1 else 0));
        const tone = cooling[heat][step];
        const long: f64 = if (own > 0.5) 3 else 2;
        if (lain > 0) {
            cyborg_ink.line(pane.c, x - long / 2, y, x + long / 2, y, &.{tone});
            pane.c.put(x, y + 1, .ink);
            continue;
        }
        const lean: f64 = if ((age / 2 + k) % 2 == 0) 1 else -1;
        const back = if (age < 8) tone else .ink;
        const up = y - long / 2;
        const low = y + long / 2;
        cyborg_ink.line(pane.c, x - lean, low + 1, x + lean + 1, up + 1, &.{back});
        cyborg_ink.line(pane.c, x - lean, low, x + lean, up, &.{tone});
        pane.c.put(x, y, cooling[heat][step -| 1]);
        pane.c.put(x + 1, y, tone);
    }
}
