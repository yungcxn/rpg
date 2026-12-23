//! the wind the umbrella catches: the air under him, the shove, the gust

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cane = @import("cane.zig");

const Color = kit.Color;
const float = kit.float;
const since = kit.since;
const ground = kit.ground;

/// hooked lines that rise under the cloth, bent grass
pub fn updraft(c: Canvas, x: f64, lift: f64, t: usize, level: usize) void {
    const lit = cane.accents[level];
    for (0..5) |k| {
        const now = float((t + k * 5) % 13);
        const way: f64 = if (k % 2 == 0) 1 else -1;
        const base = [2]f64{ x + way * (5 + float(k) * 2), ground - now * lift / 9 };
        const long = 11 * (1 - now / 14);
        var d: f64 = 0;
        while (d < long) : (d += 0.5) {
            const curl = @max(0, long * 0.5 - d) / 3;
            const px = base[0] + way * (@sin(d * 0.3 + now * 0.2) * 1.4 + curl * curl * 0.5);
            const low: Color = if (k % 2 == 0) lit[1] else .sky;
            if (base[1] + d <= ground) c.put(px, base[1] + d, if (d < long * 0.45) .snow else low);
        }
    }
    lean(c, x, 18, t);
}

pub fn lean(c: Canvas, x: f64, far: f64, t: usize) void {
    var off = -far;
    while (off <= far) : (off += 4) {
        const k: usize = @intFromFloat(off + far);
        const way = std.math.sign(off) * (2 + float((t / 2 + k) % 3));
        c.line(x + off, ground + 2, x + off + way, ground + 1, &.{.lime});
    }
}

/// a leaf of grass in the wind
pub fn leaf(c: Canvas, x: f64, y: f64, turned: bool) void {
    c.put(x, y + 1, .ink);
    c.put(x + 1, y, .lime);
    c.put(x, y, .lime);
    c.put(if (turned) x - 1 else x + 1, if (turned) y else y - 1, .lime);
}

/// the cloth thrown open: a thin tall front of air that bends, opens, breaks
pub fn shove(c: Canvas, layer: Canvas, at: [2]f64, age: usize, size: f64) void {
    if (age > 6) return;
    const now = float(age);
    const u = ease.out(.cubic, (now + 1) / 6);
    const high = (9 + 11 * u) * size;
    var y = -high;
    while (y <= high) : (y += 0.5) {
        const part = y / high;
        const bow = (1 - part * part) * (5 + 6 * u) * size;
        const wide = (1 - part * part) * (6 - now) * size;
        const x = at[0] - 6 + 15 * u * size + bow;
        var e: f64 = 0;
        while (e < wide) : (e += 0.5) {
            const lane = e / wide;
            const tone = cane.step(lane, .{ 0.4, 0.75 }, .{ .snow, .peach, .pink });
            layer.put(x - e, at[1] + y, tone);
        }
    }
    if (age > 2) kit.tear(layer, 0.17 * (now - 2), age);
    kit.lay(c, layer, if (age < 4) .purple else .wine, ground + 2);
}

pub const Gust = struct {
    far: f64 = 90,
    bands: usize = 3,
    life: f64 = 20,
    high: f64 = 16,
    way: f64 = 1,
    level: usize = 1,
};

/// the caught wind let go: thick bands with a rolled head, a comb behind, grass laid flat
pub fn gust(c: Canvas, layer: Canvas, at: [2]f64, age: usize, how: Gust) void {
    const u = float(age) / how.life;
    if (u >= 1) return;
    const front = at[0] + how.far * ease.out(.cubic, @min(1, u * 1.3));
    var x = at[0];
    while (x < front) : (x += 3) {
        const bent = 3 + 3 * (1 - u) * kit.noise(@intFromFloat(x), 3);
        const from = at[0] + (x - at[0]) * how.way;
        c.line(from, ground + 2, from + bent * how.way, ground + 1, &.{.lime});
        const near = from + bent * how.way;
        if (@mod(x, 6) < 3) c.line(from, ground + 5, near, ground + 4, &.{.lime});
    }
    for (0..how.bands) |k| {
        const row = float(k) - float(how.bands - 1) / 2;
        const lag = float((k * 2) % 3) * 7;
        const head = [2]f64{ front - lag, at[1] + row * how.high * 2 / float(how.bands) };
        const long = @min(head[0] - at[0], 46 * (1 - u * 0.7));
        if (long < 4) continue;
        const fat: f64 = if (k % 2 == 0) 3.4 else 2.4;
        var d: f64 = 0;
        while (d < long) : (d += 0.5) {
            const part = d / long;
            const y = head[1] + @sin((head[0] - d) * 0.09 + float(k) * 2) * 2.4;
            const tone = cane.step(part, .{ 0.35, 0.7 }, .{ .snow, .sky, .blue });
            const w = fat * (1 - part) * (1 - u * 0.5);
            layer.line(head[0] - d, y - w / 2, head[0] - d, y + w / 2, &.{tone});
        }
        var turn: f64 = 0;
        const r = 4.6 - u * 1.5;
        const way: f64 = if (row > 0) 1 else -1;
        const y0 = head[1] + @sin(head[0] * 0.09 + float(k) * 2) * 2.4;
        while (turn < 4.9) : (turn += 0.1) {
            const rr = r * (1 - turn / 8);
            const px = head[0] + @sin(turn) * rr;
            const py = y0 + way * (r - @cos(turn) * rr);
            layer.disc(px, py, if (turn < 2.6) 1 else 0.6, if (turn < 3.4) .snow else .sky, 1);
        }
    }
    if (how.way < 0) mirror(layer, at[0]);
    if (u > 0.55) kit.tear(layer, (u - 0.55) * 2, age / 2);
    kit.lay(c, layer, .navy, 63);
    for (0..6) |k| {
        const x0 = at[0] + kit.noise(k, 5) * how.far * 0.5;
        const go = (front - x0) * (0.55 + 0.4 * kit.noise(k, 8));
        const y = at[1] + (kit.noise(k, 2) - 0.6) * 26 + @sin(float(age + k * 3) * 0.6) * 2;
        if (go > 6) leaf(c, at[0] + (x0 + go - at[0]) * how.way, y, (age / 2 + k) % 2 == 0);
    }
    const nose = at[0] + (front - at[0]) * how.way;
    if (how.level > 1) for (0..2) |k| {
        const born = 3 + 6 * k;
        if (age < born) continue;
        const from = nose - how.way * 16 * float(k);
        cane.motes(c, .{ from, at[1] }, age - born, k + 5, how.level, 5);
    };
}

/// a foe stabbed from above throws him up: flat rounds of air that climb after him, one a jump
pub fn kick(
    c: Canvas,
    layer: Canvas,
    at: [2]f64,
    age: usize,
    count: usize,
    level: usize,
) void {
    if (age > 11) return;
    const now = float(age);
    const u = ease.out(.cubic, now / 10);
    for (0..count + 1) |k| {
        const part = float(k) / float(count + 1);
        const rx = (7 + 9 * u) * (1 - 0.3 * part);
        const y = at[1] - part * 22 * u;
        var a: f64 = 0;
        while (a < 5) : (a += 0.06) {
            const turn = a + now * 0.55 + float(k) * 2;
            const thin = (a / 5) * (2.8 - now * 0.2);
            if (thin < 0.5) continue;
            const p = [2]f64{ at[0] + @cos(turn) * rx, y + @sin(turn) * rx * 0.34 };
            const lit = if (k % 2 == 1) cane.accents[level] else cane.accents[1];
            const near: Color = if (@sin(turn) > 0) lit[1] else lit[2];
            const tone: Color = if (a > 3.6) lit[0] else near;
            layer.disc(p[0], p[1], thin / 2, tone, 1);
        }
    }
    if (age > 7) kit.tear(layer, 0.2 * (now - 7), age);
    kit.lay(c, layer, .navy, ground + 2);
}

fn mirror(layer: Canvas, middle: f64) void {
    const axis: usize = @intFromFloat(@round(middle));
    for (0..layer.h) |y| for (0..axis + 1) |back| {
        const right = axis + back;
        const from = if (right < layer.w) layer.px[y * layer.w + right] else 0;
        layer.px[y * layer.w + axis - back] = from;
        if (back > 0 and right < layer.w) layer.px[y * layer.w + right] = 0;
    };
}
