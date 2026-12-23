//! the hot arm's drawing tools: turned sprites, ramps of heat, dust, scars, the levels' particles

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");

pub const Color = palette.Color;
pub const Cast = cyborg_ideas.Cast;
pub const float = form_fx.float;
pub const noise = form_fx.noise;
pub const ground = form_fx.ground;

/// edge, middle, light of a core: cold, red, orange, white
pub const heats = [4][3]Color{
    .{ .navy, .navy, .purple },
    .{ .wine, .red, .pink },
    .{ .red, .orange, .sand },
    .{ .sand, .snow, .snow },
};

/// the line round a hot shape; white iron keeps an orange rim
pub fn rim(heat: usize) Color {
    return if (heat == 3) .orange else .wine;
}

/// the colour of the first stage `now` has not passed yet, after the last one the last
pub fn stage(now: f64, ends: []const f64, colors: []const Color) Color {
    for (ends, 0..) |end, i| if (now < end) return colors[i];
    return colors[ends.len];
}

/// how many of the stages `now` has passed
pub fn stage_of(now: f64, ends: []const f64) usize {
    for (ends, 0..) |end, i| if (now < end) return i;
    return ends.len;
}

/// its light on the grass
pub fn light(heat: usize) Color {
    return ([4]Color{ .rust, .red, .orange, .sand })[heat];
}

/// the arm's fittings by level: copper, brass, white steel
pub const trims = [3][2]Color{ .{ .orange, .rust }, .{ .sand, .orange }, .{ .snow, .sky } };

pub const Pen = struct {
    c: Canvas,
    layer: Canvas,
    cast: Cast,
    level: usize,
    t: usize,
    lip: [2]f64 = .{ 0, 0 },
};

/// a point of a thing turned by `deg` round `at`: u along it, v below it
pub fn local(at: [2]f64, deg: f64, u: f64, v: f64) [2]f64 {
    const a = std.math.degreesToRadians(deg);
    return .{ at[0] + @cos(a) * u - @sin(a) * v, at[1] + @sin(a) * u + @cos(a) * v };
}

/// a drawing in letters, turned round its pivot; 0 1 2 are the ramp it is given, e its bore
pub const Stamp = struct {
    rows: []const []const u8,
    pivot: [2]f64,

    fn tone(letter: u8, trim: [2]Color, ramp: [3]Color, bore: Color) ?Color {
        return switch (letter) {
            '0' => ramp[0],
            '1' => ramp[1],
            '2' => ramp[2],
            'e' => bore,
            'i' => .ink,
            'n' => .navy,
            'b' => .blue,
            's' => .sky,
            'W' => .snow,
            'p' => .purple,
            'k' => .pink,
            'o' => trim[1],
            'y' => trim[0],
            'r' => .rust,
            'w' => .wine,
            'R' => .red,
            else => null,
        };
    }

    pub fn put(
        stamp: Stamp,
        pen: Pen,
        at: [2]f64,
        deg: f64,
        ramp: [3]Color,
        bore: Color,
    ) void {
        const reach = float(@max(stamp.rows[0].len, stamp.rows.len)) + 1;
        var y = @floor(at[1] - reach);
        while (y <= at[1] + reach) : (y += 1) {
            var x = @floor(at[0] - reach);
            while (x <= at[0] + reach) : (x += 1) {
                const from = local(.{ 0, 0 }, -deg, x - at[0], y - at[1]);
                const i = @round(from[0] + stamp.pivot[0]);
                const j = @round(from[1] + stamp.pivot[1]);
                if (i < 0 or j < 0 or j >= float(stamp.rows.len)) continue;
                const row = stamp.rows[@intFromFloat(j)];
                if (i >= float(row.len)) continue;
                if (tone(row[@intFromFloat(i)], trims[pen.level - 1], ramp, bore)) |color| {
                    pen.layer.put(x, y, color);
                }
            }
        }
    }
};

/// spikes: each {aim, long, wide}; whole for two frames, then torn off its root, thinner
pub fn spikes(
    pen: Pen,
    at: [2]f64,
    age: usize,
    rays: []const [3]f64,
    ramp: [3]Color,
    edge: Color,
) void {
    if (age > 6) return;
    const now = float(age);
    for (rays) |ray| {
        const near = if (age < 2) 0 else ray[1] * (0.12 + 0.14 * now);
        const far = ray[1] * ([_]f64{ 0.8, 1, 1.04, 1.08, 1.1, 1.12, 1.14 })[age];
        const wide = ray[2] * (1 - now / 7.5);
        const a = kit.polar(at, ray[0], near);
        const b = kit.polar(at, ray[0], @max(near + 1, far));
        kit.bar(pen.layer, a, b, wide, 0.8, &.{if (age < 3) ramp[1] else ramp[0]});
        if (age < 4) kit.bar(pen.layer, a, kit.mix(a, b, 0.6), wide * 0.5, 0.6, &.{ramp[2]});
    }
    kit.lay(pen.c, pen.layer, edge, ground + 2);
}

pub const dust = [3]Color{ .peach, .sand, .rust };
pub const steam = [3]Color{ .snow, .snow, .sky };

pub const Roll = struct {
    n: usize = 5,
    aim: f64 = 0,
    fan: f64 = 30,
    far: f64 = 14,
    r: f64 = 4,
    life: f64 = 24,
    rise: f64 = 0.12,
    colors: [3]Color = dust,
};

/// clouds thrown out along `aim`, fast then hanging, grown into one lit from above; each lives
/// whole, then holes open in it
pub fn roll(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Roll) void {
    const now = float(age);
    for (0..3) |step| for (0..how.n) |k| {
        const lit = 2 - step;
        const life = how.life * (0.6 + 0.4 * noise(k + seed, 5));
        if (now >= life) continue;
        const spent = now / life;
        const part = if (how.n > 1) float(k) / float(how.n - 1) * 2 - 1 else 0;
        const far = how.far * (0.1 + 0.8 * noise(k * 3 + seed, 9)) *
            (1 - std.math.pow(f64, 0.82, now + 1));
        const p = kit.polar(at, how.aim + part * how.fan, far);
        const floor = if (at[1] > ground - 3) @min(p[1], ground - 1) else p[1];
        const grown = how.r * (0.5 + 0.55 * noise(k + seed, 17)) * @min(1, 0.55 + now * 0.12);
        const r = grown * (1 - 0.3 * @max(0, spent - 0.6) / 0.4);
        const off = r * ([3]f64{ 0.5, 0.18, 0 })[lit];
        const size = r * ([3]f64{ 0.34, 0.8, 1 })[lit];
        const x = p[0] - off * 0.7;
        const y = floor - now * how.rise - off;
        var dy = -@ceil(size);
        while (dy <= size) : (dy += 1) {
            var dx = -@ceil(size);
            while (dx <= size) : (dx += 1) {
                if (dx * dx + dy * dy > size * size + 0.4 or y + dy > ground + 1) continue;
                const gx: usize = @intFromFloat(@abs(@trunc((x + dx) / 2)));
                const gy: usize = @intFromFloat(@abs(@trunc((y + dy) / 2)));
                if (spent > 0.38 and noise(gx, gy + 31) < (spent - 0.38) * 1.8) continue;
                c.put(x + dx, y + dy, how.colors[lit]);
            }
        }
    };
}

/// the grass burnt along the ground, torn at its rim, closing from both ends; `left` 1 to 0
pub fn scar(c: Canvas, x0: f64, x1: f64, rows: usize, left: f64, colors: [2]Color) void {
    if (left <= 0) return;
    const half = @abs(x1 - x0) / 2;
    const middle = (x0 + x1) / 2;
    for (0..rows) |row| {
        const inset = float(if (row * 2 < rows) rows - row else row) * 1.2 - float(rows) * 0.6;
        var dx = -half + inset;
        while (dx <= half - inset) : (dx += 1) {
            const x = @round(middle + dx);
            const cell: usize = @intFromFloat(@abs(x) / 2);
            if (noise(cell, row + 5) > left * 1.6 * (1.2 - @abs(dx) / half)) continue;
            c.put(x, ground + float(row), colors[if (noise(cell, row) > 0.55) 1 else 0]);
        }
    }
}

pub const Motes = struct { n: usize, aim: f64 = -90, fan: f64 = 60, speed: f64 = 3 };

/// the blast's colours: a cold core only blows powder
pub fn blast(heat: usize) [3]Color {
    return if (heat == 0) .{ .wine, .rust, .orange } else heats[heat];
}

/// what flies off the hot thing. level 1: scale, dark flakes that turn and fall; 2: drops of
/// melt that lie glowing in the grass; 3: tongues of white fire that climb and lick out yellow
pub fn motes(pen: Pen, at: [2]f64, age: usize, seed: usize, how: Motes) void {
    const now = float(age);
    const c = pen.c;
    for (0..how.n) |k| {
        const part = if (how.n > 1) float(k) / float(how.n - 1) * 2 - 1 else 0;
        const aim = std.math.degreesToRadians(how.aim + how.fan * (part * 0.8 +
            0.4 * (noise(k + seed, 3) - 0.5)));
        const speed = how.speed * (0.55 + 0.7 * noise(k * 5 + seed, 9));
        const vx = @cos(aim) * speed;
        const vy = @sin(aim) * speed;
        if (pen.level == 3) {
            const life = 9 + 9 * noise(k + seed, 21);
            if (now >= life) continue;
            const slow = 3.4 * (1 - std.math.pow(f64, 0.74, now + 1));
            const sway = 1.3 * @sin(now * 0.6 + float(k) * 2);
            const x = at[0] + vx * slow + sway;
            const y = @min(ground, at[1] + vy * slow) - now * 0.55;
            const high = @round((1 - now / life) * 5 + 1);
            const lean: f64 = if (k % 2 == 0) 1 else -1;
            for (0..@intFromFloat(high)) |step| {
                const s = float(step);
                const upper: Color = if (s < high * 0.75) .sand else .orange;
                const tone: Color = if (s < high * 0.4) .snow else upper;
                c.put(x + (if (s > high * 0.6) lean else 0), y - s, tone);
                if (s < high * 0.45) c.put(x + lean, y - s, if (now < life * 0.5) .snow else .sand);
            }
            continue;
        }
        const fall: f64 = if (pen.level == 1) 0.3 else 0.36;
        const drop = @max(0, ground + float(k % 3) - at[1]);
        const lands = (-vy + @sqrt(vy * vy + 2 * fall * drop)) / fall;
        const live = @min(now, lands);
        const lain = now - lands;
        const x = at[0] + vx * live;
        const y = at[1] + vy * live + fall * live * live / 2;
        if (pen.level == 1) {
            if (lain > 7) continue;
            const flat = (age / 2 + k) % 2 == 0;
            const tone = stage(now, &.{ 4, 9 }, &.{ .orange, .red, .wine });
            for (0..3) |i| {
                const s = float(i) - 1;
                c.put(x + (if (flat) s else 0), y + (if (flat) 0 else s), tone);
            }
            if (k % 2 == 0) c.put(x + 1, y + 1, .ink);
            continue;
        }
        if (lain > 14 + 8 * noise(k, seed)) continue;
        if (lain > 0) {
            const tone = stage(lain, &.{ 5, 10 }, &.{ .sand, .orange, .red });
            c.put(x - 1, y, if (lain < 9) .orange else .wine);
            c.put(x, y, tone);
            c.put(x + 1, y, if (lain < 9) .orange else .wine);
            if (lain < 6) c.put(x, y - 1, .sand);
            continue;
        }
        const vy_now = vy + fall * live;
        const long = @max(1, std.math.hypot(vx, vy_now));
        for (0..4) |i| {
            const s = float(i);
            const px = x - vx / long * s;
            const py = y - vy_now / long * s;
            c.put(px, py, stage(s, &.{ 1, 3 }, &.{ .snow, .sand, .orange }));
            if (i < 2) c.put(px + 1, py, .orange);
        }
    }
}

/// the air torn behind a fast thing: rows of uneven length, a clean edge ahead
pub fn comb(pen: Pen, at: [2]f64, deg: f64, long: f64, half: f64, ramp: [3]Color) void {
    var v = -half;
    while (v <= half) : (v += 1) {
        const row: usize = @intFromFloat(v + half);
        const slim = 1 - 0.5 * @abs(v) / @max(1, half);
        const reach = long * slim * (0.35 + 0.65 * noise(row, pen.t / 2 + 2));
        const gap = noise(row * 3, pen.t) * 4;
        var d: f64 = 0;
        while (d < reach) : (d += 0.7) {
            if (d > reach * 0.6 and @mod(d + gap, 5) < 2) continue;
            const tone: usize = @intFromFloat(@min(2, d / long * 3));
            const p = local(at, deg, -d, v);
            if (p[1] < ground + 1) pen.c.put(p[0], p[1], ramp[2 - tone]);
        }
    }
}

/// thin smoke out of an open, spent thing
pub fn smoke(c: Canvas, at: [2]f64, t: usize, strong: f64) void {
    for (0..4) |k| {
        const rise = float((t + k * 5) % 20);
        const r = 1.9 * strong * (1 - rise / 22);
        if (r < 0.75) continue;
        const x = at[0] - rise * 0.35 + 1.8 * @sin(float(t) * 0.2 + float(k) * 2 + rise * 0.2);
        c.disc(x, at[1] - 1 - rise, r, if (k % 2 == 0) .peach else .snow, 1);
    }
}

/// a drawing with the life gone out of it: every step of it down to iron, wine and ink
pub fn darkened(c: Canvas, from: Canvas) void {
    for (c.px, from.px) |*to, index| {
        if (index == 0) continue;
        const color: Color = @fromBackingInt(@intCast(index));
        to.* = @backingInt(@as(Color, switch (color) {
            .snow, .pink => .purple,
            .sky, .purple, .blue, .peach => .navy,
            .sand => .rust,
            .orange, .rust, .red => .wine,
            .wine, .navy, .ink, .green, .lime => .ink,
            .clear => .ink,
        }));
    }
    @memset(from.px, 0);
}
