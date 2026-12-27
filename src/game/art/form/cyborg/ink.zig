//! the cyborg's drawn fx, one source for the mockups (px page) and the game's view

// every fn draws through `pen`: put(x, y, palette.Color) at a point rounded half even, and
// kept(x, y, share): the 4x4 dither keeping that share there; a strip's frame is two ticks;
// what one arm alone draws stays in its own file, a shape with an outline: Scratch.zig

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const Color = palette.Color;

/// the strips' ground line, 8 px over their lower edge
const strip_ground = 56;

pub const hot = [_]Color{ .snow, .sand, .orange, .rust, .wine };
pub const soil = [_]Color{ .orange, .rust, .wine };
pub const dust = [_]Color{ .peach, .sand, .rust };

/// `pen` for steel, earth, a body: dark as the hour is, but for the colors `burning`; a pen that
/// knows no hour (the mockups', a scratch) stays as it is
pub fn in_light(pen: anytype, burning: []const Color) @TypeOf(pen) {
    if (comptime !std.meta.hasMethod(@TypeOf(pen), "in_light")) return pen;
    return pen.in_light(burning);
}

/// `pen` for what a thing shades, green as grass in shade: a pen that knows the ground shades what
/// is there
pub fn in_shade(pen: anytype) @TypeOf(pen) {
    const lit = in_light(pen, &.{});
    if (comptime !std.meta.hasMethod(@TypeOf(pen), "shades")) return lit;
    return lit.shades();
}

/// a pen that knows the ground says where nothing of it is thrown up: water
pub fn has_earth(pen: anytype, at: [2]f64) bool {
    if (comptime !std.meta.hasMethod(@TypeOf(pen), "has_earth")) return true;
    return pen.has_earth(at);
}

/// a line as wide as `colors`, one color per lane across it
pub fn line(
    pen: anytype,
    x0: f64,
    y0: f64,
    x1: f64,
    y1: f64,
    colors: []const Color,
) void {
    const longest = @max(@abs(x1 - x0), @abs(y1 - y0));
    const steps: usize = @max(1, @as(usize, @intFromFloat(@trunc(longest * 2))));
    const long = trig.hypot(x1 - x0, y1 - y0);
    const normal_x = if (long == 0) 0 else -(y1 - y0) / long;
    const normal_y = if (long == 0) 1 else (x1 - x0) / long;
    const count: f64 = @floatFromInt(colors.len);
    for (0..steps + 1) |step| {
        const t = @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps));
        const x = x0 + (x1 - x0) * t;
        const y = y0 + (y1 - y0) * t;
        for (colors, 0..) |color, j| {
            const offset = @as(f64, @floatFromInt(j)) - (count - 1) / 2;
            pen.put(x + normal_x * offset, y + normal_y * offset, color);
        }
    }
}

pub fn disc(pen: anytype, cx: f64, cy: f64, radius: f64, color: Color, keep: f64) void {
    const y0: i64 = @intFromFloat(@trunc(cy - radius - 1));
    const y1: i64 = @intFromFloat(@trunc(cy + radius + 2));
    const x0: i64 = @intFromFloat(@trunc(cx - radius - 1));
    const x1: i64 = @intFromFloat(@trunc(cx + radius + 2));
    var y = y0;
    while (y < y1) : (y += 1) {
        var x = x0;
        while (x < x1) : (x += 1) {
            const xf: f64 = @floatFromInt(x);
            const yf: f64 = @floatFromInt(y);
            const inside = (xf - cx) * (xf - cx) + (yf - cy) * (yf - cy) <= radius * radius;
            if (inside and (keep >= 1.0 or pen.kept(xf, yf, keep))) pen.put(xf, yf, color);
        }
    }
}

pub fn ring(pen: anytype, cx: f64, cy: f64, radius: f64, color: Color, keep: f64) void {
    var degrees: usize = 0;
    while (degrees < 360) : (degrees += 4) {
        const angle = std.math.degreesToRadians(@as(f64, @floatFromInt(degrees)));
        const x = cx + trig.cos(angle) * radius;
        const y = cy + trig.sin(angle) * radius * 0.62;
        if (keep >= 1.0 or pen.kept(@trunc(x), @trunc(y), keep)) pen.put(x, y, color);
    }
}

pub fn float(v: anytype) f64 {
    return @floatFromInt(v);
}

// not art.hash: another hash would move every rolled px of the strips the user judged (page
// outputs stay byte equal)
pub fn noise(a: usize, b: usize) f64 {
    var h: u32 = @truncate(a *% 2654435761 +% b *% 40503 +% 12345);
    h ^= h >> 13;
    h *%= 0x5bd1e995;
    h ^= h >> 15;
    return float(h & 0xffff) / 65536.0;
}

pub fn oval(pen: anytype, cx: f64, cy: f64, rx: f64, ry: f64, color: Color, keep: f64) void {
    if (rx <= 0 or ry <= 0) return;
    var y = @floor(cy - ry - 1);
    while (y <= cy + ry + 1) : (y += 1) {
        var x = @floor(cx - rx - 1);
        while (x <= cx + rx + 1) : (x += 1) {
            const dx = (x - cx) / rx;
            const dy = (y - cy) / ry;
            if (dx * dx + dy * dy <= 1 and (keep >= 1 or pen.kept(
                x,
                y,
                keep,
            ))) pen.put(x, y, color);
        }
    }
}

pub fn loop(
    pen: anytype,
    cx: f64,
    cy: f64,
    rx: f64,
    ry: f64,
    color: Color,
    gaps: usize,
    turn: f64,
) void {
    const steps: usize = @max(16, @as(usize, @intFromFloat(@trunc((rx + ry) * 4))));
    // where it is torn: every second of twice as many parts as gaps
    var part: usize = 0;
    var torn = false;
    for (0..steps) |s| {
        defer {
            part += gaps * 2;
            while (part >= steps) : (part -= steps) torn = !torn;
        }
        if (torn) continue;
        const a = float(s) / float(steps) * std.math.tau + turn;
        pen.put(cx + trig.cos(a) * rx, cy + trig.sin(a) * ry, color);
    }
}

pub fn orb(pen: anytype, x: f64, y: f64, r: f64, ramp: []const Color, lead: f64) void {
    const n = float(ramp.len);
    for (ramp, 0..) |color, i| {
        const t = float(i) / n;
        disc(pen, x + lead * t, y, r * (1 - t), color, 1.0);
    }
}

pub fn ragged(
    pen: anytype,
    cx: f64,
    cy: f64,
    r: f64,
    amp: f64,
    color: Color,
    seed: usize,
    keep: f64,
) void {
    var y = @floor(cy - r - amp - 1);
    while (y <= cy + r + amp + 1) : (y += 1) {
        var x = @floor(cx - r - amp - 1);
        while (x <= cx + r + amp + 1) : (x += 1) {
            const a = trig.atan2(y - cy, x - cx);
            const bucket: usize = @intFromFloat(@trunc((a + std.math.pi) / std.math.tau * 12));
            const wob = (noise(bucket, seed) - 0.5) * 2 * amp;
            if (trig.hypot(x - cx, y - cy) <= r + wob and
                (keep >= 1 or pen.kept(x, y, keep))) pen.put(x, y, color);
        }
    }
}

pub fn ray(pen: anytype, x: f64, y: f64, a: f64, len: f64, colors: []const Color) void {
    const along: [2]f64 = .{ trig.cos(a), trig.sin(a) };
    var d: f64 = 0;
    while (d <= len) : (d += 0.5) {
        const i: usize = @min(
            colors.len - 1,
            @as(usize, @intFromFloat(@trunc(d / (len + 0.01) * float(colors.len)))),
        );
        pen.put(x + along[0] * d, y + along[1] * d, colors[i]);
    }
}

pub fn star(pen: anytype, x: f64, y: f64, w: f64, h: f64, colors: []const Color) void {
    ray(pen, x, y, 0, w, colors);
    ray(pen, x, y, std.math.pi, w, colors);
    ray(pen, x, y, std.math.pi / 2.0, h, colors);
    ray(pen, x, y, -std.math.pi / 2.0, h, colors);
}

pub fn hoop(pen: anytype, x: f64, y: f64, color: Color) void {
    pen.put(x - 1, y, color);
    pen.put(x + 1, y, color);
    pen.put(x, y - 1, color);
    pen.put(x, y + 1, color);
}

pub fn twinkle(pen: anytype, x: f64, y: f64, color: Color) void {
    hoop(pen, x, y, color);
    pen.put(x, y, .snow);
}

pub fn converge(
    pen: anytype,
    t: usize,
    comptime n: usize,
    comptime life: usize,
    r0: f64,
    x: f64,
    y: f64,
    shape: u8,
    comptime colors: []const Color,
    seed: usize,
) void {
    for (0..n) |p| {
        const shifted = t + p * life / n;
        const age = shifted % life;
        const round = shifted / life;
        const a = noise(p + seed * 31, round) * std.math.tau;
        const r = r0 * (1 - float(age) / float(life)) + 1;
        const cos = trig.cos(a);
        const sin = trig.sin(a);
        const px = x + cos * r;
        const py = y + sin * r * 0.8;
        const color = colors[(p + round) % colors.len];
        switch (shape) {
            0 => pen.put(px, py, color),
            1 => if (age + 2 >= life) pen.put(px, py, color) else hoop(pen, px, py, color),
            3 => {
                pen.put(px, py, color);
                pen.put(px + cos * 1.3, py + sin * 1.0, .blue);
                if (age < life / 2) pen.put(px + cos * 2.6, py + sin * 2.0, .blue);
            },
            else => twinkle(pen, px, py, color),
        }
    }
}

pub fn stamp_solid(pen: anytype, rows: []const []const u8, x: f64, y: f64, color: Color) void {
    const h = float(rows.len);
    const w = float(rows[0].len);
    for (rows, 0..) |row, j| for (row, 0..) |src, i| {
        if (src == @backingInt(Color.clear)) continue;
        pen.put(
            @round(x - w / 2) + float(i),
            @round(y - h / 2) + float(j),
            if (src == @backingInt(Color.ink)) .ink else color,
        );
    };
}

/// earth, chips: shapes of 2 to 4 px that fly, turn, lie a while and shrink
pub const Clods = struct {
    // the world's line they lie down on
    ground: f64 = strip_ground,
    n: usize,
    up: f64 = 3,
    out: f64 = 1.6,
    lean: f64 = 0,
    colors: []const Color = &soil,
    grass: bool = false,
    rest: f64 = 12,
};

pub const Sparks = struct {
    // the world's line they lie down on
    ground: f64 = strip_ground,
    n: usize,
    aim: f64,
    fan: f64 = 40,
    speed: f64 = 5,
    life: f64 = 9,
    colors: []const Color = hot[0..4],
};

/// thrown up: the height after `age` frames
pub fn toss(age: f64, up: f64, fall: f64) f64 {
    return @max(0, up * age - fall * age * age / 2);
}

pub fn mix(a: [2]f64, b: [2]f64, u: f64) [2]f64 {
    return .{ a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u };
}

pub fn bend(a: [2]f64, b: [2]f64, d: [2]f64, u: f64) [2]f64 {
    return mix(mix(a, b, u), mix(b, d, u), u);
}

pub fn polar(at: [2]f64, degrees: f64, far: f64) [2]f64 {
    const a = std.math.degreesToRadians(degrees);
    return .{ at[0] + trig.cos(a) * far, at[1] + trig.sin(a) * far };
}

/// a bar from a to b, `w0` wide at a and `w1` at b, light on its upper side
pub fn bar(pen: anytype, a: [2]f64, b: [2]f64, w0: f64, w1: f64, colors: []const Color) void {
    const long = @max(1, trig.hypot(b[0] - a[0], b[1] - a[1]));
    const nx = -(b[1] - a[1]) / long;
    const ny = (b[0] - a[0]) / long;
    const side: f64 = if (ny < 0 or (ny == 0 and nx < 0)) -1 else 1;
    var d: f64 = 0;
    while (d <= long) : (d += 0.5) {
        const p = mix(a, b, d / long);
        const w = w0 + (w1 - w0) * d / long;
        var e: f64 = 0;
        while (e < @max(1, w)) : (e += 0.5) {
            const lane: usize = @intFromFloat(e / @max(1, w) * float(colors.len));
            const off = (e - (w - 1) / 2) * side;
            pen.put(p[0] + nx * off, p[1] + ny * off, colors[@min(lane, colors.len - 1)]);
        }
    }
}

/// a rope bent over `via`, light running along it
pub fn rope(
    pen: anytype,
    a: [2]f64,
    via: [2]f64,
    b: [2]f64,
    t: usize,
    dark: Color,
    light: Color,
) void {
    const long = trig.hypot(b[0] - a[0], b[1] - a[1]) +
        trig.hypot(via[0] - (a[0] + b[0]) / 2, via[1] - (a[1] + b[1]) / 2);
    var d: f64 = 0;
    while (d <= long * 1.4) : (d += 0.5) {
        const p = bend(a, via, b, d / (long * 1.4));
        const link = @mod(@as(i64, @intFromFloat(d)) - @as(i64, @intCast(t * 2)), 7);
        pen.put(p[0], p[1], if (link < 2) light else dark);
    }
}

pub fn clods(on: anytype, at: [2]f64, age: usize, seed: usize, how: Clods) void {
    const pen = in_light(on, &.{});
    // k round the colors
    var turn: usize = 0;
    for (0..how.n) |k| {
        defer turn = if (turn + 1 == how.colors.len) 0 else turn + 1;
        const r = noise(k * 3 + seed, 5);
        const up = how.up * (0.45 + 0.75 * noise(k * 5 + seed, 9));
        const out = how.lean + how.out * (float(k) / float(@max(1, how.n - 1)) * 2 - 1) +
            (r - 0.5) * how.out * 0.6;
        const fall = 0.32;
        const land = (up + @sqrt(up * up + 2 * fall * @max(0, how.ground - at[1]))) / fall;
        const live = @min(float(age), land);
        const lain = float(age) - land;
        if (lain > how.rest) continue;
        const x = at[0] + out * live;
        const y = @min(how.ground, at[1] - up * live + fall * live * live / 2);
        const big = r > 0.45 and lain < how.rest * 0.5;
        const turned = (age / 3 + k) % 2 == 0;
        const later = turn + @intFromBool(lain > 0);
        const tone = how.colors[if (later == how.colors.len) 0 else later];
        if (big) {
            pen.put(x + 1, y + 1, .ink);
            pen.put(if (turned) x else x - 1, y + 1, .ink);
            pen.put(x + 1, y, if (turned) .ink else tone);
            pen.put(x, y - 1, tone);
        }
        pen.put(x, y, tone);
        pen.put(x - 1, y, tone);
        if (how.grass and k % 3 == 0) {
            pen.put(x - 1, y - 1, .lime);
            pen.put(x, y - @as(f64, if (big) 2 else 1), .lime);
        }
    }
}

/// streaks that slow down, sink and cool
pub fn sparks(pen: anytype, at: [2]f64, age: usize, seed: usize, how: Sparks) void {
    for (0..how.n) |k| {
        const life = how.life * (0.5 + 0.6 * noise(k + seed, 3));
        const now = float(age);
        if (now >= life) continue;
        const aim = how.aim + (noise(k + seed * 3, 7) - 0.5) * 2 * how.fan;
        const speed = how.speed * (0.4 + 0.8 * noise(k * 7 + seed, 11));
        const head = spark_at(at, aim, speed, now + 1, slowed(age + 1));
        const tail = if (age == 0) at else spark_at(at, aim, speed, now - 0.2, slowed(age) * back);
        const step: usize = @intFromFloat(now / life * float(how.colors.len));
        line(pen, tail[0], @min(tail[1], how.ground), head[0], @min(head[1], how.ground), &.{
            how.colors[@min(step, how.colors.len - 1)],
        });
        if (now < life * 0.4) pen.put(head[0], @min(head[1], how.ground), how.colors[0]);
    }
}

const slowing = 0.8;
// a tail trails its head by this much of a frame more
const back = std.math.pow(f64, slowing, -0.2);

fn slowed(age: usize) f64 {
    var left: f64 = 1;
    for (0..age) |_| left *= slowing;
    return left;
}

// `left` of its speed after `age` frames
fn spark_at(from: [2]f64, aim: f64, speed: f64, age: f64, left: f64) [2]f64 {
    const p = polar(from, aim, speed * 5 * (1 - left));
    return .{ p[0], p[1] + 0.14 * age * age };
}

/// a ball of dust that holds, gets a hole, falls apart: light above, dark below, nothing under
/// the world's line `floor`
pub fn puff(
    on: anytype,
    x: f64,
    y: f64,
    r0: f64,
    age: usize,
    life: f64,
    seed: usize,
    floor: f64,
) void {
    const pen = in_light(on, &.{});
    const u = float(age) / life;
    if (u >= 1) return;
    const r = r0 * (0.6 + 0.6 * ease.out(.cubic, @min(1, u * 2)));
    const cy = y - u * 4;
    var dy = -r;
    while (dy <= r) : (dy += 1) {
        var dx = -r;
        while (dx <= r) : (dx += 1) {
            const a = trig.atan2(dy, dx);
            const bump = noise(@intFromFloat((a + 4) * 1.6), seed) * 0.8;
            const d = trig.hypot(dx, dy);
            if (d > r - bump + 0.4 or cy + dy > floor) continue;
            const cell_x: usize = @intFromFloat((dx + 40) / 2);
            const cell_y: usize = @intFromFloat((dy + 40) / 2);
            if (noise(cell_x * 5 + seed, cell_y * 3 + seed) < (u - 0.4) * 1.7) continue;
            const shade = (dx + dy * 1.6) / r;
            const low: Color = if (shade < 0.7) dust[1] else dust[2];
            pen.put(x + dx, cy + dy, if (shade < -0.5) dust[0] else low);
        }
    }
}

/// x past the last whole `round` under it: no call, as @mod of a float is
pub fn wrap(x: f64, round: f64) f64 {
    return x - round * @floor(x / round);
}

/// a blow: a few spikes of unequal length, solid, then leaves that drift off
pub fn burst(
    pen: anytype,
    at: [2]f64,
    age: usize,
    seed: usize,
    size: f64,
    colors: []const Color,
) void {
    if (age > 7) return;
    const now = float(age);
    const rays = 7;
    for (0..rays) |k| {
        const long = size * (if (k % 3 == 0) @as(f64, 1) else 0.42 + 0.3 * noise(k + seed, 2));
        const aim = float(k) * 360 / rays + 40 * noise(k * 3 + seed, 4);
        const from = if (age < 2) 0 else long * (0.35 + 0.1 * now);
        const to = long * (0.8 + 0.1 * now);
        const wide = size * 0.34 * (1 - now / 6.5);
        const first = polar(at, aim, from);
        const last = polar(at, aim, @max(from, to));
        const tone = colors[@min(colors.len - 1, age / 2 + 1)];
        bar(pen, first, last, @max(0.8, wide + 1.4), 0.6, &.{tone});
        if (age < 4) bar(pen, first, mix(first, last, 0.75), wide, 0.5, &.{colors[0]});
    }
}

/// short lines out of a joint that clicks home
pub fn click(pen: anytype, at: [2]f64, age: usize, color: Color) void {
    if (age > 2) return;
    for (0..4) |k| {
        const aim = 45 + 90 * float(k);
        const a = polar(at, aim, 2 + float(age) * 1.6);
        const b = polar(at, aim, 3.4 + float(age) * 1.6);
        line(pen, a[0], a[1], b[0], b[1], &.{color});
    }
}

/// frames since `at`, null before it
pub fn since(t: usize, at: usize) ?usize {
    return if (t >= at) t - at else null;
}

const Dots = struct {
    n: *usize,

    pub fn put(dots: Dots, _: f64, _: f64, _: Color) void {
        dots.n.* += 1;
    }

    pub fn kept(_: Dots, _: f64, _: f64, share: f64) bool {
        return share >= 0.5;
    }
};

test "ink: every shape draws through any pen, the late ages none" {
    const t = std.testing;
    const at: [2]f64 = .{ 50, 40 };
    var n: usize = 0;
    const pen: Dots = .{ .n = &n };
    line(pen, 0, 0, 9, 0, &.{.snow});
    try t.expectEqual(@as(usize, 19), n);
    ring(pen, 50, 40, 6, .snow, 1);
    orb(pen, 50, 40, 4, &.{ .navy, .snow }, 1);
    ragged(pen, 50, 40, 5, 1, .sand, 3, 1);
    star(pen, 50, 40, 5, 3, &.{.snow});
    loop(pen, 50, 40, 9, 4, .sky, 3, 0);
    stamp_solid(pen, &.{&.{ 1, 0, 1 }}, 50, 40, .ink);
    for (0..4) |shape| converge(pen, 5, 3, 9, 12, 50, 40, @intCast(shape), &.{.sky}, 1);
    bar(pen, at, polar(at, 30, 12), 3, 1, &hot);
    rope(pen, at, .{ 60, 20 }, .{ 70, 40 }, 1, .navy, .sky);
    clods(pen, at, 3, 1, .{ .n = 5 });
    sparks(pen, at, 2, 1, .{ .n = 5, .aim = 0 });
    puff(pen, 50, 40, 5, 3, 14, 2, 57);
    click(pen, at, 1, .snow);
    try t.expect(toss(3, 2, 0.1) > 0 and n > 200);
    const drawn = n;
    clods(pen, at, 900, 1, .{ .n = 5 });
    sparks(pen, at, 900, 1, .{ .n = 5, .aim = 0 });
    puff(pen, 50, 40, 5, 900, 14, 2, 57);
    try t.expectEqual(drawn, n);
    try t.expectEqual(null, since(2, 3));
}
