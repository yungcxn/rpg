//! what flies off the umbrella: the needle of a stab, the star of a hit, a drop, dew to petals

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const Scratch = @import("../Scratch.zig");
const pipe_glass = @import("../pipe/glass.zig");
const cloth = @import("cloth.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const bar = cyborg_ink.bar;
const noise = cyborg_ink.noise;
const polar = cyborg_ink.polar;
const accents = cloth.accents;
const spans = cloth.spans;

const no_floor = std.math.inf(f64);

pub const pop_frames = 7;

pub const Pop = struct {
    // the world's line under it
    ground: f64,
    seed: usize,
    size: f64,
    colors: []const Color,
    level: usize,
};

/// a hit: a white star for two frames, then its rays fly out and leave the middle empty
pub fn pop(pen: anytype, scratch: *Scratch, at: [2]f64, age: usize, how: Pop) void {
    const size = how.size;
    if (size >= 7) motes(pen, at, age, .{
        .ground = how.ground,
        .seed = how.seed,
        .level = how.level,
        .n = 4 + 3 * how.level,
    });
    if (age >= pop_frames or (size < 6 and age > 3)) return;
    const now = float(age);
    const u = ease.out(.cubic, (now + 1) / 6);
    const last = how.colors.len - 1;
    const rays = 7;
    for (0..rays) |k| {
        const short = 0.6 + 0.35 * noise(k + how.seed, 2);
        const far = size * if (k % 3 == 1) 1.35 else short;
        const aim = float(k) * 360 / rays + 34 * noise(k * 3 + how.seed, 4);
        const from = polar(at, aim, if (age < 2) 0 else far * u * 0.72);
        const to = polar(at, aim, far * (0.55 + 0.55 * u));
        const wide = size * 0.36 * (1 - now / 7);
        const cooled: usize = (age + 1) / 2;
        const extra = how.level > 1 and k % 2 == 1 and age > 1;
        const tone = if (extra)
            accents[how.level][@min(2, cooled - 1)]
        else
            how.colors[@min(last, cooled)];
        const waist = cyborg_ink.mix(from, to, 0.4);
        bar(scratch, from, waist, @max(0.8, wide * 0.7), @max(0.8, wide), &.{tone});
        bar(scratch, waist, to, @max(0.8, wide), 0.6, &.{tone});
    }
    if (age < 2) cyborg_ink.disc(scratch, at[0], at[1], size * 0.42, .snow, 1);
    const edge: Color = if (how.colors[2] == .blue) .navy else .purple;
    scratch.lay(pen, if (age < 5) edge else how.colors[last], how.ground + 2);
}

/// `along`: the way it goes, one of the four
pub const Needle = struct {
    long: f64,
    along: [2]f64,
    age: usize,
    size: f64,
    level: usize,

    fn point(how: Needle, from: [2]f64, u: f64, v: f64) [2]f64 {
        const x = from[0] + u * how.along[0] + v * @abs(how.along[1]);
        return .{ x, from[1] + u * how.along[1] + v * @abs(how.along[0]) };
    }
};

const needle_frames = 6;

/// the stab: a needle of light from the hand on, whole, darker, torn; from level 2 on two sparks of
/// gold run along it, on level 3 a red thread turns round it
pub fn needle(pen: anytype, scratch: *Scratch, from: [2]f64, how: Needle) void {
    if (how.age >= needle_frames) return;
    const now = float(how.age);
    const head = how.long + (7 - now) * how.size;
    const tail = 4 * now;
    const waist = head - 11 * how.size;
    if (waist <= tail) return;
    const wide = (9 - 1.6 * now) * how.size;
    const cooled: usize = 1 + @as(usize, @min(2, how.age / 2));
    const a = how.point(from, tail, 0);
    const b = how.point(from, waist, 0);
    const d = how.point(from, head, 0);
    bar(scratch, a, b, 0.6, wide, &.{ spans[cooled], spans[cooled + 1] });
    bar(scratch, b, d, wide, 0.6, &.{spans[cooled - 1]});
    bar(scratch, how.point(from, tail + 6, 0), d, 0.6, wide * 0.4, &.{.snow});
    const lit = accents[how.level];
    if (how.level == 2) for ([2]f64{ -1, 1 }) |side| {
        const off = side * (4.5 + 0.8 * now) * how.size;
        const front = head - 9 + 2 * side + 2 * now;
        const back = how.point(from, front - 15 + 2 * now, off);
        bar(scratch, back, how.point(from, front, off), 0.6, 2, &.{ lit[0], lit[1] });
    };
    if (how.level == 3) {
        var u = tail + 4;
        while (u < head + 1) : (u += 0.5) {
            const turn = u * 0.42 - now * 1.1;
            const off = trig.sin(turn) * (5 + 0.7 * now) * how.size;
            const p = how.point(from, u, off);
            const tone = if (trig.cos(turn) > 0) lit[1] else lit[2];
            cyborg_ink.disc(scratch, p[0], p[1], 0.9, tone, 1);
        }
    }
    if (how.age > 1) pipe_glass.tear(scratch, 0.2 * (now - 1), how.age);
    scratch.lay(pen, if (how.age < 3) .purple else .wine, no_floor);
}

// a puff of pollen as it swells, hangs and wears thin
const pollen = [3][4]*const [5]u8{
    .{ ".....", ".ws..", "wsso.", ".oo.." },
    .{ ".ws..", "wssso", "ssoor", ".orr." },
    .{ ".....", ".so..", "s..or", "..r.." },
};

pub const Motes = struct { ground: f64, seed: usize, level: usize, n: usize };

/// what flies off a hit, another thing each level: dew that falls and splits, pollen that glints
/// and climbs, red petals that rock down
pub fn motes(pen: anytype, at: [2]f64, age: usize, how: Motes) void {
    const now = float(age);
    for (0..how.n) |k| {
        const r = noise(k * 5 + how.seed, 3);
        const s = noise(k * 7 + how.seed, 8);
        const way = float(k) / float(@max(1, how.n - 1)) * 2 - 1 + (r - 0.5) * 0.4;
        if (how.level == 2 and k % 2 == 1) continue;
        const kind = if (how.level == 3 and k % 4 == 2) 2 else how.level;
        const life = ([4]f64{ 0, 13, 20, 27 })[kind] * (0.7 + 0.4 * s);
        if (now >= life) continue;
        const mote: Mote = .{ .r = r, .s = s, .way = way, .k = k, .life = life };
        switch (kind) {
            2 => mote.pollen_at(pen, at, now, how.ground),
            3 => mote.petal_at(pen, at, age, how.ground),
            else => mote.dew_at(pen, at, now, how.ground),
        }
    }
}

const Mote = struct {
    r: f64,
    s: f64,
    way: f64,
    k: usize,
    life: f64,

    fn pollen_at(mote: Mote, pen: anytype, at: [2]f64, now: f64, ground: f64) void {
        const out = ease.out(.cubic, now / mote.life);
        const sway = trig.sin(now * 0.25 + mote.r * 6) * 1.5;
        const x = @round(at[0] + mote.way * 17 * out + sway);
        const y = @round(@min(ground, at[1] + 3 - (3 + 9 * mote.s) * out));
        const shape = pollen[@min(2, @as(usize, @intFromFloat(now / mote.life * 3)))];
        for (shape, 0..) |row, j| for (row, 0..) |cell, i| {
            const tone: Color = switch (cell) {
                'w' => .snow,
                's' => .sand,
                'o' => .orange,
                'r' => .rust,
                else => continue,
            };
            const side = float(i) - 2;
            pen.put(x + if (mote.k % 4 == 0) side else -side, y + float(j) - 2, tone);
        };
    }

    fn petal_at(mote: Mote, pen: anytype, at: [2]f64, age: usize, ground: f64) void {
        const now = float(age);
        const out = ease.out(.cubic, now / mote.life);
        const climbs = 13 * (0.5 + mote.s) * trig.sin(@min(1, now / 9) * 1.57);
        const y = @min(ground, at[1] - climbs + @max(0, now - 7) * (0.7 + 0.5 * mote.r));
        const rocks = trig.sin(now * 0.35 + mote.r * 6) * 2.5;
        const x = at[0] + mote.way * 24 * out + rocks;
        const flat = (age / 4 + mote.k) % 2 == 0;
        const side: f64 = if ((age / 8 + mote.k) % 2 == 0) 1 else -1;
        pen.put(x, y, .red);
        pen.put(x + side, y, .red);
        pen.put(x + side, y - 1, if (now < mote.life * 0.6) .peach else .red);
        if (flat) pen.put(x + 2 * side, y - 1, .red) else pen.put(x, y + 1, .wine);
        pen.put(x - side, y + 1, .wine);
    }

    fn dew_at(mote: Mote, pen: anytype, at: [2]f64, now: f64, ground: f64) void {
        const up = 1.6 + 1.6 * mote.s;
        const y = @min(ground, at[1] - up * now + 0.17 * now * now);
        const x = at[0] + mote.way * 1.7 * now;
        pen.put(x, y, .snow);
        pen.put(x, y - 1, .sky);
        pen.put(x - mote.way, y + 1, .blue);
        if (now < mote.life * 0.6) pen.put(x + 1, y, .sky);
    }
};

pub const Bolt = struct { aim: f64, age: usize, size: f64 = 1.4, level: usize };

/// a drop on its way: a clean head, a torn comb behind it
pub fn bolt(pen: anytype, scratch: *Scratch, at: [2]f64, how: Bolt) void {
    const size = how.size;
    const age = float(how.age);
    if (how.level > 1) {
        const long = @min((12 + 4 * float(how.level)) * size, 5 + 5 * age);
        const lit = accents[how.level];
        bar(scratch, polar(at, how.aim + 180, long), at, 0.6, 4.6 * size, &.{ lit[1], lit[2] });
    }
    const tail = @min((9 + 3 * float(how.age % 2)) * size, 4 + 4 * age);
    bar(scratch, polar(at, how.aim + 180, tail), at, 0.6, 3.6 * size, &.{ .sky, .blue });
    cyborg_ink.disc(scratch, at[0], at[1], 2.1 * size, .sky, 1);
    const nose = polar(at, how.aim, 1);
    cyborg_ink.disc(scratch, nose[0], nose[1], 1.3 * size, .snow, 1);
    bar(scratch, at, polar(at, how.aim, 3.4 * size), 2, 0.6, &.{.snow});
    scratch.lay(pen, .navy, no_floor);
}
