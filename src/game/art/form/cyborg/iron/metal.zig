//! hot iron and what comes off it: its ramps by heat, turned drawings, motes, smoke, torn grass

// a pane: c (the pen), layer (a Scratch), t (frames), level from 1, ground (the world's line),
// left (the strips' frame on the world: its rolled px count from there), ahead (the way he faces,
// left drawn as right), glow(x, reach, color) the light on the grass

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// the ground line in the strips' frame
pub const strip_ground = 56;

/// edge, middle, light of a core: cold, red, orange, white
pub const heats = [4][3]Color{
    .{ .navy, .navy, .purple },
    .{ .wine, .red, .pink },
    .{ .red, .orange, .sand },
    .{ .sand, .snow, .snow },
};

/// its light on the grass
pub fn light(heat: usize) Color {
    return ([4]Color{ .rust, .red, .orange, .sand })[heat];
}

/// the line round a core
pub fn edge(heat: usize) Color {
    return if (heat == 3) .red else .ink;
}

/// what of a core burns whatever the hour: a cold one is iron
pub fn burning(heat: usize) []const Color {
    return if (heat == 0) &.{} else std.enums.values(Color);
}

/// the arm's fittings by level: copper, brass, white steel
pub const trims = [3][2]Color{ .{ .orange, .rust }, .{ .sand, .orange }, .{ .snow, .sky } };

pub const dust = [3]Color{ .peach, .sand, .rust };

/// a thing that went off: where, how hot, how many frames ago
pub const Fx = struct {
    at: [2]f64,
    age: usize,
    heat: usize = 0,
    seed: usize = 0,
    // degrees on the screen
    aim: f64 = 0,
    size: f64 = 10,
};

/// an arm's color with the life gone out of it: iron, wine and ink
pub const spent: [16]Color = blk: {
    var out: [16]Color = @splat(.ink);
    for ([_]Color{ .snow, .pink }) |c| out[@backingInt(c)] = .purple;
    for ([_]Color{ .sky, .purple, .blue, .peach }) |c| out[@backingInt(c)] = .navy;
    for ([_]Color{ .orange, .rust, .red }) |c| out[@backingInt(c)] = .wine;
    out[@backingInt(Color.sand)] = .rust;
    break :blk out;
};

/// a point of a thing turned by `deg` round `at`: u along it, v below it
pub fn local(at: [2]f64, deg: f64, u: f64, v: f64) [2]f64 {
    return Turn.of(deg).at(at, u, v);
}

const Turn = struct {
    cos: f64,
    sin: f64,

    fn of(deg: f64) Turn {
        const a = std.math.degreesToRadians(deg);
        return .{ .cos = trig.cos(a), .sin = trig.sin(a) };
    }

    fn at(turn: Turn, from: [2]f64, u: f64, v: f64) [2]f64 {
        return .{
            from[0] + turn.cos * u - turn.sin * v,
            from[1] + turn.sin * u + turn.cos * v,
        };
    }
};

/// `v` to the `n`th: std's pow is too slow for a frame
pub fn power(v: f64, n: usize) f64 {
    var out: f64 = 1;
    for (0..n) |_| out *= v;
    return out;
}

/// so far ahead of `p` on the ground
pub fn along(pane: anytype, p: [2]f64, far: f64) [2]f64 {
    return .{ p[0] + pane.ahead[0] * far, p[1] + pane.ahead[1] * far };
}

/// what lies along his way on the ground is drawn as if it ran to the right of `from`: this turns
/// it down or up the screen with him
fn Lying(comptime Pen: type) type {
    return struct {
        pen: Pen,
        from: [2]f64,
        ahead: [2]f64,

        pub fn put(line: @This(), x: f64, y: f64, color: Color) void {
            if (line.ahead[1] == 0) return line.pen.put(x, y, color);
            const far = (x - line.from[0]) * line.ahead[1];
            const aside = y - line.from[1];
            line.pen.put(line.from[0] + aside, line.from[1] + far, color);
        }
    };
}

pub fn lying(pane: anytype, pen: anytype, from: [2]f64) Lying(@TypeOf(pen)) {
    return .{ .pen = pen, .from = from, .ahead = pane.ahead };
}

/// a drawing in letters, turned round its pivot; 0 1 2 are the ramp it is given, e its bore
pub const Stamp = struct {
    rows: []const []const u8,
    pivot: [2]f64,

    pub const Paint = struct { ramp: [3]Color, bore: Color = .ink, level: usize };

    fn tone(letter: u8, paint: Paint) ?Color {
        const trim = trims[paint.level - 1];
        return switch (letter) {
            '0' => paint.ramp[0],
            '1' => paint.ramp[1],
            '2' => paint.ramp[2],
            'e' => paint.bore,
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

    pub fn put(stamp: Stamp, pen: anytype, at: [2]f64, deg: f64, paint: Paint) void {
        const reach = float(@max(stamp.rows[0].len, stamp.rows.len)) + 1;
        const back = Turn.of(-deg);
        var y = @floor(at[1] - reach);
        while (y <= at[1] + reach) : (y += 1) {
            var x = @floor(at[0] - reach);
            while (x <= at[0] + reach) : (x += 1) {
                const from = back.at(.{ 0, 0 }, x - at[0], y - at[1]);
                const i = @round(from[0] + stamp.pivot[0]);
                const j = @round(from[1] + stamp.pivot[1]);
                if (i < 0 or j < 0 or j >= float(stamp.rows.len)) continue;
                const row = stamp.rows[@intFromFloat(j)];
                if (i >= float(row.len)) continue;
                if (tone(row[@intFromFloat(i)], paint)) |color| pen.put(x, y, color);
            }
        }
    }
};

/// the grass burnt along his way, torn at its rim, closing from both ends; `left` 1 to 0
pub fn scar(pen: anytype, x0: f64, x1: f64, ground: f64, how: Scar) void {
    if (how.left <= 0) return;
    const half = @abs(x1 - x0) / 2;
    const middle = (x0 + x1) / 2;
    for (0..how.rows) |row| {
        const lane = if (row * 2 < how.rows) how.rows - row else row;
        const inset = float(lane) * 1.2 - float(how.rows) * 0.6;
        var dx = -half + inset;
        while (dx <= half - inset) : (dx += 1) {
            const x = @round(middle + dx);
            const cell: usize = @intFromFloat(@abs(x) / 2);
            if (noise(cell, row + 5) > how.left * 1.6 * (1.2 - @abs(dx) / half)) continue;
            const tone = how.colors[if (noise(cell, row) > 0.55) 1 else 0];
            pen.put(x, ground + float(row), tone);
        }
    }
}
pub const Scar = struct { rows: usize, left: f64, colors: [2]Color };

pub const Motes = struct { n: usize, aim: f64 = -90, fan: f64 = 60, speed: f64 = 3 };

/// what flies off the hot thing. level 1: scale, dark flakes that turn and fall; 2: drops of
/// melt that lie glowing in the grass; 3: tongues of white fire that climb and lick out yellow
pub fn motes(pane: anytype, at: [2]f64, age: usize, seed: usize, how: Motes) void {
    const now = float(age);
    for (0..how.n) |k| {
        const part = if (how.n > 1) float(k) / float(how.n - 1) * 2 - 1 else 0;
        const aim = std.math.degreesToRadians(how.aim + how.fan * (part * 0.8 +
            0.4 * (noise(k + seed, 3) - 0.5)));
        const speed = how.speed * (0.55 + 0.7 * noise(k * 5 + seed, 9));
        const vel = [2]f64{ trig.cos(aim) * speed, trig.sin(aim) * speed };
        if (pane.level == 3) {
            tongue(pane, at, vel, now, .{ .k = k, .seed = seed });
            continue;
        }
        const fall: f64 = if (pane.level == 1) 0.3 else 0.36;
        const drop = @max(0, pane.ground + float(k % 3) - at[1]);
        const lands = (-vel[1] + @sqrt(vel[1] * vel[1] + 2 * fall * drop)) / fall;
        const live = @min(now, lands);
        const lain = now - lands;
        const p = [2]f64{
            at[0] + vel[0] * live,
            at[1] + vel[1] * live + fall * live * live / 2,
        };
        if (pane.level == 1) {
            if (lain <= 7) flake(pane, p, now, (age / 2 + k) % 2 == 0, k % 2 == 0);
            continue;
        }
        if (lain > 14 + 8 * noise(k, seed)) continue;
        if (lain > 0) puddle(pane, p, lain) else drip(pane, p, .{ vel[0], vel[1] + fall * live });
    }
}

const Mote = struct { k: usize, seed: usize };

fn tongue(pane: anytype, at: [2]f64, vel: [2]f64, now: f64, mote: Mote) void {
    const life = 9 + 9 * noise(mote.k + mote.seed, 21);
    if (now >= life) return;
    const slow = 3.4 * (1 - power(0.74, @as(usize, @intFromFloat(now)) + 1));
    const sway = 1.3 * trig.sin(now * 0.6 + float(mote.k) * 2);
    const x = at[0] + vel[0] * slow + sway;
    const y = @min(pane.ground, at[1] + vel[1] * slow) - now * 0.55;
    const high = @round((1 - now / life) * 5 + 1);
    const lean: f64 = if (mote.k % 2 == 0) 1 else -1;
    for (0..@intFromFloat(high)) |step| {
        const s = float(step);
        const upper: Color = if (s < high * 0.75) .sand else .orange;
        pane.c.put(x + (if (s > high * 0.6) lean else 0), y - s, if (s < high * 0.4)
            .snow
        else
            upper);
        if (s < high * 0.45) pane.c.put(x + lean, y - s, if (now < life * 0.5) .snow else .sand);
    }
}

// the tone at `now`: the next one from each of `ends` on
fn cooled(now: f64, ends: [2]f64, tones: [3]Color) Color {
    if (now < ends[0]) return tones[0];
    return if (now < ends[1]) tones[1] else tones[2];
}

fn flake(pane: anytype, p: [2]f64, now: f64, flat: bool, thick: bool) void {
    const tone = cooled(now, .{ 4, 9 }, .{ .orange, .red, .wine });
    for (0..3) |i| {
        const s = float(i) - 1;
        pane.c.put(p[0] + (if (flat) s else 0), p[1] + (if (flat) 0 else s), tone);
    }
    if (thick) pane.c.put(p[0] + 1, p[1] + 1, .ink);
}

fn puddle(pane: anytype, p: [2]f64, lain: f64) void {
    const rim: Color = if (lain < 9) .orange else .wine;
    pane.c.put(p[0] - 1, p[1], rim);
    pane.c.put(p[0], p[1], cooled(lain, .{ 5, 10 }, .{ .sand, .orange, .red }));
    pane.c.put(p[0] + 1, p[1], rim);
    if (lain < 6) pane.c.put(p[0], p[1] - 1, .sand);
}

fn drip(pane: anytype, p: [2]f64, vel: [2]f64) void {
    const long = @max(1, trig.hypot(vel[0], vel[1]));
    for (0..4) |i| {
        const s = float(i);
        const x = p[0] - vel[0] / long * s;
        const y = p[1] - vel[1] / long * s;
        pane.c.put(x, y, cooled(s, .{ 1, 3 }, .{ .snow, .sand, .orange }));
        if (i < 2) pane.c.put(x + 1, y, .orange);
    }
}

/// the air torn behind a fast thing: rows of uneven length, a clean edge ahead
pub fn comb(pane: anytype, at: [2]f64, deg: f64, long: f64, half: f64, ramp: [3]Color) void {
    const turn = Turn.of(deg);
    var v = -half;
    while (v <= half) : (v += 1) {
        const row: usize = @intFromFloat(v + half);
        const slim = 1 - 0.5 * @abs(v) / @max(1, half);
        const reach = long * slim * (0.35 + 0.65 * noise(row, pane.t / 2 + 2));
        const gap = noise(row * 3, pane.t) * 4;
        var d: f64 = 0;
        while (d < reach) : (d += 0.7) {
            const beat = d + gap;
            if (d > reach * 0.6 and beat - 5 * @floor(beat / 5) < 2) continue;
            const tone: usize = @intFromFloat(@min(2, d / long * 3));
            const p = turn.at(at, -d, v);
            if (p[1] < pane.ground + 1) pane.c.put(p[0], p[1], ramp[2 - tone]);
        }
    }
}

/// thin smoke out of an open, spent thing
pub fn smoke(pen: anytype, at: [2]f64, t: usize, strong: f64) void {
    for (0..4) |k| {
        const rise = float((t + k * 5) % 20);
        const r = 1.9 * strong * (1 - rise / 22);
        if (r < 0.75) continue;
        const x = at[0] - rise * 0.35 +
            1.8 * trig.sin(float(t) * 0.2 + float(k) * 2 + rise * 0.2);
        const tone: Color = if (k % 2 == 0) .peach else .snow;
        cyborg_ink.disc(pen, x, at[1] - 1 - rise, r, tone, 1);
    }
}
