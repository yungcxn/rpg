//! blades of light, sweeps on an ellipse and what flies off them, drawn through a pen

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const rad = std.math.pi / 180.0;
/// the strips' ground line
const strip_ground = 56;
pub const Blade = struct {
    len: f64,
    // half its width from hilt to tip
    half: []const f64,
    // from the rim in, a px each
    ramp: []const Color,
    // bends the middle off the line
    bow: f64 = 0,
    flat_end: bool = false,
};

pub fn blade(pen: anytype, from: [2]f64, deg: f64, b: Blade) void {
    if (b.len < 1) return;
    const cos = trig.cos(deg * rad);
    const sin = trig.sin(deg * rad);
    const reach = b.len + 9;
    var y = @floor(from[1] - reach);
    while (y <= from[1] + reach) : (y += 1) {
        var x = @floor(from[0] - reach);
        while (x <= from[0] + reach) : (x += 1) {
            const u = (x - from[0]) * cos + (y - from[1]) * sin;
            if (u < -0.4 or u > b.len) continue;
            const part = std.math.clamp(u / b.len, 0, 1);
            const v = (y - from[1]) * cos - (x - from[0]) * sin - 4 * b.bow * part * (1 - part);
            const half = @max(0.5, profile(b.half, part));
            if (@abs(v) > half) continue;
            const side = half - @abs(v);
            const depth = if (b.flat_end) @min(side, @min(u + 0.4, b.len - u)) else side;
            const index: usize = @intFromFloat(@max(0, @trunc(depth)));
            pen.put(x, y, b.ramp[@min(index, b.ramp.len - 1)]);
        }
    }
}

fn profile(points: []const f64, part: f64) f64 {
    const at = part * cyborg_ink.float(points.len - 1);
    const low: usize = @intFromFloat(@min(@trunc(at), cyborg_ink.float(points.len - 1)));
    const high = @min(low + 1, points.len - 1);
    return points[low] + (points[high] - points[low]) * (at - cyborg_ink.float(low));
}

pub fn tip(from: [2]f64, deg: f64, len: f64) [2]f64 {
    return .{ from[0] + trig.cos(deg * rad) * len, from[1] + trig.sin(deg * rad) * len };
}

fn wrapped(degrees: f64) f64 {
    return degrees - 360 * @floor(degrees / 360);
}

// powers of 0 to 1 worked out by the compiler: none on the frame path
const steps = 512;
const swelling = powers(0.8);
const slowing = powers(2.6);

pub fn powers(comptime exponent: f64) [steps + 2]f64 {
    @setEvalBranchQuota(1_000_000);
    var out: [steps + 2]f64 = undefined;
    for (&out, 0..) |*power, k| {
        power.* = std.math.pow(f64, cyborg_ink.float(k) / steps, exponent);
    }
    return out;
}

/// `part` to that power, 0 to 1
pub fn powered(table: *const [steps + 2]f64, part: f64) f64 {
    const at = std.math.clamp(part, 0, 1) * steps;
    const low: usize = @intFromFloat(at);
    return table[low] + (table[low + 1] - table[low]) * (at - cyborg_ink.float(low));
}

pub const Side = enum { all, front, back };

pub const Sweep = struct {
    at: [2]f64,
    rx: f64,
    ry: f64,
    tilt: f64 = 0,
    a0: f64,
    a1: f64,
    thick: f64,
    bands: []const Color,
    eat: f64 = 0,
    comb: f64 = 0.12,
    blunt: bool = false,
    // a dark line along the middle: two blades in one light
    split: bool = false,
    strands: bool = false,
    side: Side = .all,
    seed: usize = 0,
    floor: f64 = strip_ground + 1,
};

/// a cut's light on an ellipse: whole and white at its head, combed and dark at its tail
pub fn sweep(pen: anytype, s: Sweep) void {
    const cos = trig.cos(s.tilt * rad);
    const sin = trig.sin(s.tilt * rad);
    const reach = @max(s.rx, s.ry) + 1;
    const span = @abs(s.a1 - s.a0);
    const way: f64 = if (s.a1 > s.a0) 1 else -1;
    var y = @floor(s.at[1] - reach);
    while (y <= @min(s.floor, s.at[1] + reach)) : (y += 1) {
        var x = @floor(s.at[0] - reach);
        while (x <= s.at[0] + reach) : (x += 1) {
            const dx = x - s.at[0];
            const dy = y - s.at[1];
            const nx = (dx * cos + dy * sin) / s.rx;
            const ny = (dy * cos - dx * sin) / s.ry;
            if (s.side == .front and ny < 0 or s.side == .back and ny >= 0) continue;
            const rho = trig.hypot(nx, ny);
            if (rho > 1 or rho < 0.05) continue;
            const t = wrapped((trig.atan2(ny, nx) / rad - s.a0) * way) / span;
            if (t > 1) continue;
            const local = trig.hypot(dx, dy) / rho;
            const depth = (1 - rho) * local;
            const lane: usize = @intFromFloat(@trunc(depth));
            const cut = s.eat + s.comb * cyborg_ink.noise(lane, s.seed + 7);
            if (t < cut) continue;
            const part = (t - s.eat) / (1 - s.eat);
            const point = (part - 0.9) / 0.1 * 0.5;
            const head: f64 = if (!s.blunt and part > 0.9) 1 - point else 1;
            const flat = 0.6 + 0.4 * local / @max(s.rx, s.ry);
            const grow = if (s.blunt) part * @sqrt(part) else powered(&swelling, part);
            const w = @max(1, s.thick * flat * head * grow);
            if (depth > w) continue;
            if (s.split and w > 4 and @abs(depth - w * 0.5) < 0.5) {
                pen.put(x, y, s.bands[s.bands.len - 1]);
                continue;
            }
            var shade = depth / w * 0.72 + (1 - part) * 0.5;
            if (s.strands and lane % 3 == 2 and part < 0.85) shade += 0.22;
            if (depth > w - 1) shade = 1;
            const count = cyborg_ink.float(s.bands.len);
            pen.put(x, y, s.bands[@intFromFloat(@trunc(@min(count - 1, shade * count)))]);
        }
    }
}

pub const Shape = enum { sliver, chip, blade, clod, sickle, tooth };

pub const Bits = struct {
    at: [2]f64,
    n: usize,
    seed: usize = 0,
    life: f64 = 14,
    dir: f64 = -90,
    spread: f64 = 60,
    far: f64 = 18,
    fall: f64 = 0.12,
    ramp: []const Color,
    shape: Shape = .sliver,
    floor: f64 = strip_ground,
};

/// drawn pieces on arcs: most of their way in the first third, then they drop and die by steps
pub fn bits(pen: anytype, age: usize, b: Bits) void {
    for (0..b.n) |k| {
        const life = b.life * (0.55 + 0.45 * cyborg_ink.noise(k + 3, b.seed));
        const part = cyborg_ink.float(age) / life;
        if (part >= 1) continue;
        const a = (b.dir + (cyborg_ink.noise(k, b.seed + 1) - 0.5) * 2 * b.spread) * rad;
        const far = b.far * (0.35 + 0.65 * cyborg_ink.noise(b.seed + 2, k));
        const go = far * (1 - powered(&slowing, 1 - part));
        const drop = b.fall * cyborg_ink.float(age * age) * 0.5;
        const x = b.at[0] + trig.cos(a) * go;
        const y = @min(b.floor, b.at[1] + trig.sin(a) * go + drop);
        const color = b.ramp[@intFromFloat(@trunc(part * cyborg_ink.float(b.ramp.len)))];
        const lies = y >= b.floor;
        switch (b.shape) {
            .sliver => {
                const len = 3.6 * (1 - part);
                const down = if (lies) 0 else trig.sin(a) * far / life + drop * 0.16;
                const over = trig.cos(a) * far / life;
                const size = @max(0.1, trig.hypot(over, down));
                cyborg_ink.line(pen, x, y, x - over / size * len, y - down / size * len, &.{color});
            },
            .chip => {
                const turn = (age / 2 + k) % 4;
                pen.put(x, y, color);
                pen.put(x + 1, y, color);
                if (part < 0.7) pen.put(
                    x + cyborg_ink.float(turn % 2),
                    y + 1,
                    b.ramp[b.ramp.len - 1],
                );
                if (part < 0.4) pen.put(x + cyborg_ink.float(turn / 2), y - 1, color);
            },
            .blade => {
                const turn = if (lies) 0 else (age / 2 + k) % 3;
                const lean = ([3][2]f64{ .{ 1, 0 }, .{ 1, -1 }, .{ 0, -1 } })[turn];
                pen.put(x, y, color);
                pen.put(x + lean[0], y + lean[1], color);
                if (k % 2 == 0) pen.put(x - lean[0], y - lean[1], .navy);
            },
            // a small hooked blade that turns as it flies
            .sickle => {
                const turn = if (lies) 1.0 else cyborg_ink.float(age) * 0.7 + cyborg_ink.float(k);
                const size: f64 = if (part < 0.5) 2.6 else 1.6;
                for (0..5) |n| {
                    const at = turn + cyborg_ink.float(n) * 0.55;
                    pen.put(x + trig.cos(at) * size, y + trig.sin(at) * size, color);
                }
                const back = turn + 1.1;
                if (part < 0.4) pen.put(x + trig.cos(back) * 3.6, y + trig.sin(back) * 3.6, .blue);
            },
            // a broken tooth: a wedge that tumbles, lies and goes out
            .tooth => {
                const spin = if (lies) 0 else cyborg_ink.float(age) * 24 + cyborg_ink.float(k) * 70;
                const long = 5.5 * (1 - 0.6 * part);
                blade(pen, .{ x, y }, spin, .{
                    .len = long,
                    .half = &.{ 1.5, 0.9, 0.5 },
                    .ramp = &.{ color, if (part < 0.3) b.ramp[0] else color },
                });
            },
            .clod => {
                if (part > 0.85) continue;
                cyborg_ink.oval(pen, x, y, 1.6, 1.2, .wine, 1);
                pen.put(x, y - 1, color);
                pen.put(x + 1, y, .rust);
            },
        }
    }
}

/// earth kicked up: low banks that slide out flat, a step lighter along the top, then come apart
pub fn dust(on: anytype, x: f64, y: f64, age: usize, size: f64, go: f64, seed: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    for (0..3) |k| {
        const life = 8 + cyborg_ink.float(k) * 3 + cyborg_ink.noise(seed, k) * 3;
        const part = cyborg_ink.float(age) / life;
        if (part >= 1) continue;
        const wide = @round(size * (1.7 - cyborg_ink.float(k) * 0.35) * (0.6 + 0.7 * part));
        const high = wide * 0.95 * (1 - 0.6 * part);
        const mid = x + go * (1 - (1 - part) * (1 - part)) * (1 + cyborg_ink.float(k) * 0.6);
        var dx = -wide;
        while (dx <= wide) : (dx += 1) {
            const cell: usize = @intFromFloat((dx + 40) / 2);
            if (cyborg_ink.noise(cell * 3 + k, seed) < (part - 0.35) * 1.5) continue;
            const arc = @sqrt(@max(0, 1 - dx * dx / (wide * wide + 1)));
            const top = @round(high * arc * (0.55 + 0.6 * cyborg_ink.noise(cell, seed + k)));
            var up: f64 = 0;
            while (up <= top) : (up += 1) {
                const crest = up == top;
                pen.put(
                    mid + dx,
                    y + 1 - up,
                    if (up == 0 or !crest and part > 0.3) .wine else .rust,
                );
            }
        }
    }
}

/// rays round an empty middle, unequal, another set each frame
pub fn rays(pen: anytype, at: [2]f64, age: usize, n: usize, r: f64, ramp: []const Color) void {
    if (age > 4) return;
    for (0..n) |k| {
        const part = cyborg_ink.float(k) + cyborg_ink.noise(k, age + 5) * 0.8;
        const a = part / cyborg_ink.float(n) * std.math.tau;
        const long: f64 = if (k % 3 == age % 3) 1.9 else 1;
        const from = 2.5 + cyborg_ink.float(age) * r * 0.22;
        const len = r * long * (1 - cyborg_ink.float(age) * 0.2) *
            (0.6 + 0.4 * cyborg_ink.noise(age, k));
        const deg = a / rad;
        blade(pen, .{ at[0] + trig.cos(a) * from, at[1] + trig.sin(a) * from }, deg, .{
            .len = len,
            .half = if (age < 2) &.{ 1.2, 0.8, 0.5 } else &.{0.5},
            .ramp = &.{ramp[@min(ramp.len - 1, age * ramp.len / 4)]},
        });
    }
}

/// a heel's or a blade's line in the ground, older toward `from`; it closes again
pub fn furrow(pen: anytype, from: f64, to: f64, y: f64, age: usize, life: f64) void {
    const step: f64 = if (to > from) 1 else -1;
    var x = from;
    while ((to - x) * step > 0) : (x += step) {
        const along = 1 - @abs(x - from) / @max(1, @abs(to - from));
        const part = cyborg_ink.float(age) / life + 0.25 * along;
        if (part >= 1 or cyborg_ink.noise(@intFromFloat(@abs(x)), 3) < part * part) continue;
        pen.put(x, y, if (part < 0.5) .wine else .rust);
        if (part < 0.35 and x - 3 * @floor(x / 3) < 2) pen.put(x, y + 1, .navy);
    }
}
