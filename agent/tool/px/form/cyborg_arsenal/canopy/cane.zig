//! the umbrella itself, its needle of light, the drops on its cloth, its ribs, the flower

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");

const Color = kit.Color;
const float = kit.float;
const ground = kit.ground;

pub const spans = [_]Color{ .snow, .peach, .pink, .purple, .wine };
pub const dew = [_]Color{ .snow, .sky, .blue, .navy };

/// what a level adds beside the rose of the cloth: dew, pollen, red petals
pub const accents = [4][3]Color{
    .{ .snow, .sky, .blue },
    .{ .snow, .sky, .blue },
    .{ .sand, .orange, .rust },
    .{ .peach, .red, .wine },
};

/// the same umbrella made of the drops' light
pub const of_light = swap: {
    var map: [16]Color = undefined;
    for (&map, 0..) |*color, i| color.* = @fromBackingInt(@as(u4, i));
    map[@backingInt(Color.peach)] = .snow;
    map[@backingInt(Color.pink)] = .sky;
    map[@backingInt(Color.purple)] = .blue;
    map[@backingInt(Color.navy)] = .blue;
    map[@backingInt(Color.sky)] = .snow;
    map[@backingInt(Color.sand)] = .sky;
    break :swap map;
};

/// the same in flight: white, its panels a line apart
pub const of_white_light = swap: {
    var map = of_light;
    map[@backingInt(Color.pink)] = .snow;
    map[@backingInt(Color.purple)] = .sky;
    break :swap map;
};

/// taut it keeps the light of a blow, slack it only stops it
pub const Mood = enum { easy, taut, slack };

pub const Look = struct {
    at: [2]f64,
    aim: f64,
    // 0 a rapier, 1 a dome of 26 px
    open: f64 = 0,
    turn: f64 = 0,
    grown: f64 = 1,
    size: f64 = 1,
    drops: usize = 0,
    // the wind that fills the cloth
    full: f64 = 0,
    saw: bool = false,
    level: usize = 1,
    // the share of the cloth whose ribs are out, from its front side: it hangs limp there
    gone: f64 = 0,
    // a blow on the cloth: 1 as it lands
    dent: f64 = 0,
    mood: Mood = .easy,
    // the point is hidden below this row
    sunk: ?f64 = null,
};

/// three steps of a ramp, `marks` where the second and the third begin
pub fn step(value: f64, marks: [2]f64, tones: [3]Color) Color {
    if (value < marks[0]) return tones[0];
    return if (value < marks[1]) tones[1] else tones[2];
}

const Frame = struct {
    at: [2]f64,
    x: f64,
    y: f64,

    fn put(frame: Frame, c: Canvas, u: f64, v: f64, color: Color) void {
        const p = frame.point(u, v);
        c.put(p[0], p[1], color);
    }

    fn point(frame: Frame, u: f64, v: f64) [2]f64 {
        const x = frame.at[0] + u * frame.x - v * frame.y;
        return .{ x, frame.at[1] + u * frame.y + v * frame.x };
    }
};

fn frame_of(how: Look) Frame {
    const a = std.math.degreesToRadians(how.aim);
    return .{ .at = how.at, .x = @cos(a), .y = @sin(a) };
}

fn length(how: Look) f64 {
    return (18 - 4 * how.open) * how.grown * how.size;
}

pub fn tip(how: Look) [2]f64 {
    return frame_of(how).point(length(how) + 5 * how.grown, 0);
}

/// where a rib ends at the edge of the open cloth, `side` 1 before him, -1 behind
pub fn rib_end(how: Look, side: f64) [2]f64 {
    const wide = (1.8 + 11.4 * how.open) * how.size;
    return frame_of(how).point(length(how) - (14 - 6 * how.open) * how.size, side * (wide - 1));
}

pub fn draw(c: Canvas, how: Look) void {
    const frame = frame_of(how);
    const limp: f64 = if (how.mood == .slack) how.open else 0;
    const wide = (1.8 + 11.4 * how.open + 1.5 * how.dent - 1.6 * limp) * how.size;
    const deep = (13 - 6 * how.open + 3 * how.full - 3.5 * how.dent + 2.6 * limp) * how.size;
    const long = length(how) - 2 * how.dent;
    var u: f64 = -4;
    while (u < long + 5 * how.grown) : (u += 0.5) {
        const steel: Color = pick: {
            if (u < 0) break :pick .sand;
            if (u > long + 2) break :pick .snow;
            break :pick .sky;
        };
        frame.put(c, u, 0, steel);
    }
    frame.put(c, -4, 1, .sand);
    if (how.grown < 0.6) return;
    cloth(c, how, frame, .{ .wide = wide, .deep = deep, .long = long });
    if (how.drops > 0) wet(c, how, frame, .{ .wide = wide, .deep = deep, .long = long });
    if (how.saw) teeth(c, how, frame, .{ .wide = wide, .deep = deep, .long = long });
}

const Size = struct { wide: f64, deep: f64, long: f64 };

fn top_at(how: Look, size: Size, across: f64) f64 {
    const dome = 1 - @sqrt(@max(0, 1 - across * across));
    return size.long - size.deep * (dome * how.open + (1 - how.open) * @abs(across));
}

fn cloth(c: Canvas, how: Look, frame: Frame, size: Size) void {
    const hem = accents[how.level];
    var v = -size.wide;
    while (v <= size.wide) : (v += 0.5) {
        const across = v / size.wide;
        const slack = @max(0, how.gone * 2.4 - 1.2 + across) * how.open;
        const sag = @min(6, slack * 6) + @min(1, slack) * @sin(v * 0.5 + how.turn * 40);
        const round = std.math.asin(across) + how.turn;
        const panel = @mod(round / std.math.pi * 5, 1);
        const top = top_at(how, size, across) - sag;
        const low = size.long - size.deep - 1 + 2.4 * @sin(panel * std.math.pi) * how.open -
            sag;
        const odd = @mod(@floor(round / std.math.pi * 5), 2) == 0;
        const lit = v * @as(f64, if (frame.x > 0.3) 1 else -1) < 0.2 * size.wide;
        var u = low;
        while (u <= top) : (u += 0.5) {
            const tone: Color = pick: {
                if (panel < 0.17 and slack < 0.6) break :pick .navy;
                if (u > top - 1.4) break :pick .snow;
                if (how.level > 1 and u < low + 1.6) break :pick hem[1];
                if (how.level > 2 and odd and u < top - 3) break :pick .red;
                if (odd) break :pick (if (lit) .peach else .pink);
                if (lit) break :pick .pink;
                break :pick .purple;
            };
            frame.put(c, u, v, if (how.mood == .slack) dull(tone) else tone);
        }
        if (panel < 0.17 and how.open > 0.5) {
            if (slack > 0.6) continue;
            const drip = if (how.mood == .slack) .wine else hem[0];
            for (1..1 + how.level) |k| frame.put(c, low - float(k), v * 1.04, drip);
        }
    }
}

fn dull(tone: Color) Color {
    return switch (tone) {
        .snow, .peach, .sand, .sky => .purple,
        .pink, .red, .orange => .wine,
        .purple => .navy,
        .clear, .ink, .wine, .navy, .rust, .green, .lime, .blue => tone,
    };
}

// a bead a drop, spread over the open cloth; shut they are run together at the tip
fn wet(c: Canvas, how: Look, frame: Frame, size: Size) void {
    const places = [_]f64{ -0.1, 0.5, -0.62, 0.86, -0.92 };
    const count = @min(how.drops, places.len);
    if (how.open < 0.3) {
        const end = frame.point(size.long + 3, 0);
        const r = 1.6 + 0.35 * float(count);
        c.disc(end[0], end[1], r, .blue, 1);
        c.disc(end[0] - 0.4, end[1] - 0.4, r * 0.7, .sky, 1);
        c.disc(end[0] - 0.6, end[1] - 0.6, r * 0.4, .snow, 1);
        return;
    }
    for (places[0..count]) |place| {
        const p = frame.point(top_at(how, size, place) + 0.8, place * size.wide);
        const x = @round(p[0]);
        const y = @round(p[1]);
        for (0..5) |j| for (0..5) |i| {
            const tone: Color = switch (bead[j][i]) {
                'n' => .navy,
                'b' => .blue,
                's' => .sky,
                'w' => .snow,
                else => continue,
            };
            c.put(x + float(i) - 2, y + float(j) - 2, tone);
        };
    }
}

const bead = [5]*const [5]u8{ ".nnn.", "nwwsn", "nwssn", "nssbn", ".nnn." };

/// a hit: a white star for two frames, then its rays fly out and leave the middle empty
pub fn pop(
    c: Canvas,
    layer: Canvas,
    at: [2]f64,
    age: usize,
    seed: usize,
    size: f64,
    colors: []const Color,
    level: usize,
) void {
    if (size >= 7) motes(c, at, age, seed, level, 4 + 3 * level);
    if (age > 6 or (size < 6 and age > 3)) return;
    const now = float(age);
    const u = ease.out(.cubic, (now + 1) / 6);
    const rays = 7;
    for (0..rays) |k| {
        const short = 0.6 + 0.35 * kit.noise(k + seed, 2);
        const far = size * if (k % 3 == 1) 1.35 else short;
        const aim = float(k) * 360 / rays + 34 * kit.noise(k * 3 + seed, 4);
        const from = kit.polar(at, aim, if (age < 2) 0 else far * u * 0.72);
        const to = kit.polar(at, aim, far * (0.55 + 0.55 * u));
        const wide = size * 0.36 * (1 - now / 7);
        const cooled: usize = (age + 1) / 2;
        const extra = level > 1 and k % 2 == 1 and age > 1;
        const tone = if (extra) accents[level][@min(2, cooled - 1)] else colors[
            @min(colors.len - 1, cooled)
        ];
        const waist = kit.mix(from, to, 0.4);
        kit.bar(layer, from, waist, @max(0.8, wide * 0.7), @max(0.8, wide), &.{tone});
        kit.bar(layer, waist, to, @max(0.8, wide), 0.6, &.{tone});
    }
    if (age < 2) layer.disc(at[0], at[1], size * 0.42, .snow, 1);
    const edge: Color = if (colors[2] == .blue) .navy else .purple;
    kit.lay(c, layer, if (age < 5) edge else colors[colors.len - 1], ground + 2);
}

// the rim at full spin: two commas of light that chase each other round the edge of the cloth
fn teeth(c: Canvas, how: Look, frame: Frame, size: Size) void {
    const rim = size.long - size.deep;
    const beat: usize = @intFromFloat(@mod(how.turn * 1.4, 4));
    for ([2]f64{ -1, 1 }, 0..) |way, side| {
        const long: f64 = ([4]f64{ 13, 7, 11, 5 })[(beat + side * 2) % 4];
        var d: f64 = 0;
        while (d <= long) : (d += 0.5) {
            const u = d / long;
            const fat = 3.4 * @sin(@min(1, (1 - u) * 1.3) * std.math.pi / 2);
            var e: f64 = 0;
            while (e < fat) : (e += 0.5) {
                const lane = e / 3.4 + u * 0.8;
                const lit: usize = @intFromFloat(lane * 3);
                const tone = if (lit > 1) accents[how.level][1] else spans[@min(3, lit)];
                frame.put(c, rim + 3 - d, (size.wide + e - u * u * 5) * way, tone);
            }
        }
    }
    var v = -size.wide * 0.9;
    while (v < size.wide * 0.9) : (v += 0.5) {
        const wave = @mod(v / 5 + how.turn * 3, 2);
        if (wave < 0.9) frame.put(c, top_at(how, size, v / size.wide) + 1.2, v, .snow);
    }
}

/// the stab: a needle of light from the hand on, whole, darker, torn; from level 2 on two sparks of
/// gold run along it, on level 3 a red thread turns round it
pub fn needle(c: Canvas, layer: Canvas, from: [2]f64, how: Needle) void {
    if (how.age > 5) return;
    const now = float(how.age);
    const y = from[1];
    const point = how.long + (7 - now) * how.size;
    const tail = 4 * now;
    const waist = point - 11 * how.size;
    if (waist <= tail) return;
    const wide = (9 - 1.6 * now) * how.size;
    const cooled: usize = 1 + @as(usize, @min(2, how.age / 2));
    const at = struct {
        fn at(base: [2]f64, way: f64, u: f64, v: f64) [2]f64 {
            return .{ base[0] + u * way, base[1] + v };
        }
    }.at;
    const a = at(from, how.way, tail, 0);
    const b = at(from, how.way, waist, 0);
    const d = at(from, how.way, point, 0);
    kit.bar(layer, a, b, 0.6, wide, &.{ spans[cooled], spans[cooled + 1] });
    kit.bar(layer, b, d, wide, 0.6, &.{spans[cooled - 1]});
    kit.bar(layer, at(from, how.way, tail + 6, 0), d, 0.6, wide * 0.4, &.{.snow});
    const lit = accents[how.level];
    if (how.level == 2) for ([2]f64{ -1, 1 }) |side| {
        const off = side * (4.5 + 0.8 * now) * how.size;
        const head = point - 9 + 2 * side + 2 * now;
        const back = at(from, how.way, head - 15 + 2 * now, off);
        kit.bar(layer, back, at(from, how.way, head, off), 0.6, 2, &.{ lit[0], lit[1] });
    };
    if (how.level == 3) {
        var u = tail + 4;
        while (u < point + 1) : (u += 0.5) {
            const turn = u * 0.42 - now * 1.1;
            const off = @sin(turn) * (5 + 0.7 * now) * how.size;
            const tone = if (@cos(turn) > 0) lit[1] else lit[2];
            layer.disc(from[0] + u * how.way, y + off, 0.9, tone, 1);
        }
    }
    if (how.age > 1) kit.tear(layer, 0.2 * (now - 1), how.age);
    kit.lay(c, layer, if (how.age < 3) .purple else .wine, 63);
}

pub const Needle = struct { long: f64, way: f64 = 1, age: usize, size: f64, level: usize };

// a puff of pollen as it swells, hangs and wears thin
const pollen = [3][4]*const [5]u8{
    .{ ".....", ".ws..", "wsso.", ".oo.." },
    .{ ".ws..", "wssso", "ssoor", ".orr." },
    .{ ".....", ".so..", "s..or", "..r.." },
};

/// what flies off a hit, another thing each level: dew that falls and splits, pollen that glints
/// and climbs, red petals that rock down
pub fn motes(c: Canvas, at: [2]f64, age: usize, seed: usize, level: usize, count: usize) void {
    const now = float(age);
    for (0..count) |k| {
        const r = kit.noise(k * 5 + seed, 3);
        const s = kit.noise(k * 7 + seed, 8);
        const way = float(k) / float(@max(1, count - 1)) * 2 - 1 + (r - 0.5) * 0.4;
        if (level == 2 and k % 2 == 1) continue;
        const kind = if (level == 3 and k % 4 == 2) 2 else level;
        const life = ([4]f64{ 0, 13, 20, 27 })[kind] * (0.7 + 0.4 * s);
        if (now >= life) continue;
        const out = ease.out(.cubic, now / life);
        switch (kind) {
            2 => {
                const x = @round(at[0] + way * 17 * out + @sin(now * 0.25 + r * 6) * 1.5);
                const y = @round(@min(ground, at[1] + 3 - (3 + 9 * s) * out));
                const shape = pollen[@min(2, @as(usize, @intFromFloat(now / life * 3)))];
                for (shape, 0..) |row, j| for (row, 0..) |cell, i| {
                    const tone: Color = switch (cell) {
                        'w' => .snow,
                        's' => .sand,
                        'o' => .orange,
                        'r' => .rust,
                        else => continue,
                    };
                    const side = float(i) - 2;
                    c.put(x + if (k % 4 == 0) side else -side, y + float(j) - 2, tone);
                };
            },
            3 => {
                const y = @min(ground, at[1] - 13 * (0.5 + s) * @sin(@min(1, now / 9) * 1.57) +
                    @max(0, now - 7) * (0.7 + 0.5 * r));
                const x = at[0] + way * 24 * out + @sin(now * 0.35 + r * 6) * 2.5;
                const flat = (age / 4 + k) % 2 == 0;
                const side: f64 = if ((age / 8 + k) % 2 == 0) 1 else -1;
                c.put(x, y, .red);
                c.put(x + side, y, .red);
                c.put(x + side, y - 1, if (now < life * 0.6) .peach else .red);
                if (flat) c.put(x + 2 * side, y - 1, .red) else c.put(x, y + 1, .wine);
                c.put(x - side, y + 1, .wine);
            },
            else => {
                const up = 1.6 + 1.6 * s;
                const y = @min(ground, at[1] - up * now + 0.17 * now * now);
                const x = at[0] + way * 1.7 * now;
                c.put(x, y, .snow);
                c.put(x, y - 1, .sky);
                c.put(x - way, y + 1, .blue);
                if (now < life * 0.6) c.put(x + 1, y, .sky);
            },
        }
    }
}

/// a drop that falls: a heavy round belly, the short tail its fall draws out of it
pub fn raindrop(c: Canvas, layer: Canvas, at: [2]f64, tail: f64, level: usize) void {
    const top = [2]f64{ at[0], at[1] - 3 - tail };
    kit.bar(layer, top, .{ at[0], at[1] - 1 }, 0.6, 4.6, &.{ .sky, .blue });
    layer.disc(at[0], at[1], 3, .blue, 1);
    layer.disc(at[0], at[1], 2.4, .sky, 1);
    layer.disc(at[0] - 0.8, at[1] - 0.8, 1.2, .snow, 1);
    if (level > 1) layer.line(top[0], top[1] - 3, top[0], top[1], &.{accents[level][1]});
    kit.lay(c, layer, .navy, ground + 2);
}

/// a drop on its way: a clean head, a torn comb behind it
pub fn bolt(
    c: Canvas,
    layer: Canvas,
    at: [2]f64,
    aim: f64,
    age: usize,
    size: f64,
    level: usize,
) void {
    if (level > 1) {
        const long = @min((12 + 4 * float(level)) * size, 5 + 5 * float(age));
        const far = kit.polar(at, aim + 180, long);
        const lit = accents[level];
        kit.bar(layer, far, at, 0.6, 4.6 * size, &.{ lit[1], lit[2] });
    }
    const tail = @min((9 + 3 * float(age % 2)) * size, 4 + 4 * float(age));
    const back = kit.polar(at, aim + 180, tail);
    kit.bar(layer, back, at, 0.6, 3.6 * size, &.{ .sky, .blue });
    layer.disc(at[0], at[1], 2.1 * size, .sky, 1);
    const nose = kit.polar(at, aim, 1);
    layer.disc(nose[0], nose[1], 1.3 * size, .snow, 1);
    const end = kit.polar(at, aim, 3.4 * size);
    kit.bar(layer, at, end, 2, 0.6, &.{.snow});
    kit.lay(c, layer, .navy, 63);
}

/// an umbrella of light seen from the side: a dome whose ribs run together at its point, a red
/// scalloped hem, the hollow under it and the shaft that comes out of there
pub fn opened_light(c: Canvas, at: [2]f64, wide: f64, deep: f64, turn: f64) void {
    const sides = 8;
    var v = -wide;
    while (v <= wide) : (v += 0.5) {
        const inside = 5 * @sqrt(@max(0, 1 - (v / wide) * (v / wide)));
        var u = -inside;
        while (u < 0) : (u += 0.5) c.put(at[0] + u, at[1] + v, if (u < 1 - inside) .sky else .blue);
        u = 0;
        while (u < deep) : (u += 0.5) {
            const round = wide * @sqrt(1 - (u / deep) * (u / deep));
            if (@abs(v) > round) break;
            const part = std.math.asin(v / round) / std.math.pi + turn;
            const panel = @mod(part * sides, 1);
            if (u < 1.6 * @sin(panel * std.math.pi)) continue;
            const tone: Color = pick: {
                if (panel < 0.14 and round > 4) break :pick .blue;
                if (u < 4) break :pick .red;
                if (round - @abs(v) < 1.6 or round < 4) break :pick .snow;
                break :pick if (@mod(@floor(part * sides), 2) == 0) .snow else .sky;
            };
            c.put(at[0] + u, at[1] + v, tone);
        }
    }
    c.line(at[0] - 15, at[1], at[0], at[1], &.{.snow});
    c.line(at[0] + deep, at[1], at[0] + deep + 5, at[1], &.{.snow});
}

/// spans of light blown out of the ground: leaves that open flat like a flower; with `shuts`
/// they stand, then fold in on what is between them; level 2 has gold threads in its
/// heart, level 3 a second, red round of leaves under it
pub const Flower = struct {
    leaves: usize = 7,
    size: f64 = 1,
    shuts: bool = false,
    level: usize = 1,
    // how wide it opens: 180 lies flat on the grass, less stands like a tulip
    fan: f64 = 180,
    // level 3: a red round of leaves under it, or every other leaf of its own red
    lined: bool = true,
    // what flies off it, a level
    motes: usize = 4,
};

pub fn flower(c: Canvas, layer: Canvas, x: f64, age: usize, how: Flower) void {
    const count = 4 + how.motes * how.level;
    motes(c, .{ x, ground - 12 * how.size }, age, @intFromFloat(x), how.level, count);
    const last: usize = if (how.shuts) 24 else 12;
    if (age >= last) return;
    const now = float(age);
    const u = ease.out(.cubic, (now + 2) / 8);
    const fold = if (how.shuts) ease.out(.cubic, (now - 11) / 5) else 0;
    const dying = if (how.shuts) @max(0, now - 16) * 1.5 else now;
    const cooled: usize = @min(3, @as(usize, @intFromFloat(dying / 3)));
    const fat = 8 * (1 - dying / 13) * (0.5 + 0.5 * how.size);
    const lined = how.level == 3 and how.lined;
    if (lined) for (0..how.leaves + 1) |k| {
        const part = float(k) / float(how.leaves);
        const flat = -90 + (part - 0.5) * (how.fan + 16);
        const aim = flat + (-90 - flat) * fold * 0.7;
        const long = 31 * u * how.size;
        const from = [2]f64{ x + (part - 0.5) * 34 * fold, ground };
        const end = kit.polar(from, aim, long);
        const waist = kit.mix(from, end, 0.62);
        const tones = [2]Color{ if (cooled < 1) .peach else .red, if (cooled < 2) .red else .wine };
        kit.bar(layer, from, waist, 1, fat, &tones);
        kit.bar(layer, waist, end, fat, 0.6, &tones);
    };
    if (lined) kit.lay(c, layer, .wine, ground + 3);
    for (0..how.leaves) |k| {
        const part = float(k) / float(how.leaves - 1);
        const flat = -90 + (part - 0.5) * how.fan;
        const aim = flat + (-90 - flat) * fold * 0.86;
        const long = (if (k % 2 == 0) @as(f64, 25) else 17) * u * how.size * (1 + 0.3 * fold);
        const from = [2]f64{ x + (part - 0.5) * 26 * fold, ground - 1 };
        const root = kit.polar(from, aim, if (age < 3) 2 else long * 0.35 * (1 - fold));
        const end = kit.polar(from, aim + 4, long + 2);
        const waist = kit.mix(root, end, 0.6);
        const ramp: []const Color = if (how.level == 3 and !how.lined and k % 2 == 0)
            &.{ .peach, .red, .red, .wine }
        else
            &spans;
        const tones = [2]Color{ ramp[cooled], ramp[@min(3, 1 + cooled + k % 2)] };
        kit.bar(layer, root, waist, 1, fat, &tones);
        kit.bar(layer, waist, end, fat, 0.6, &tones);
    }
    if (age < 3) {
        const high = ground - (34 - 6 * now) * how.size;
        kit.bar(layer, .{ x, ground }, .{ x, high }, 9 * how.size, 1, &.{.snow});
    }
    if (how.shuts and age >= 14 and age < 18) {
        kit.bar(layer, .{ x, ground }, .{ x, ground - 40 + 3 * (now - 14) }, 8, 1, &.{.snow});
    }
    if (dying > 4) kit.tear(layer, (dying - 4) * 0.11, 3);
    kit.lay(c, layer, if (dying < 5) .purple else .wine, ground + 3);
    const threads = how.level == 2 or lined;
    if (threads and dying < 9) for (0..5) |k| {
        const aim = -90 + (float(k) - 2) * 21 * (1 - fold);
        const end = kit.polar(.{ x, ground - 2 }, aim, (20 + 6 * float(k % 2)) * u * how.size);
        c.line(x, ground - 2, end[0], end[1], &.{.orange});
        layer.disc(end[0], end[1], 1.4, .sand, 1);
        kit.lay(c, layer, .rust, 63);
    };
}

/// a rib off the umbrella: a steel needle, a rag of cloth at its joint; `at` is its point, `out`
/// how much of it has come out of the cloth
pub fn rib(layer: Canvas, at: [2]f64, aim: f64, wave: f64, level: usize, out: f64) void {
    const root = kit.polar(at, aim + 180, @min(out, rib_long));
    layer.line(root[0], root[1], at[0], at[1], &.{.sky});
    const neck = kit.polar(at, aim + 180, 5);
    layer.line(neck[0], neck[1], at[0], at[1], &.{.snow});
    const lit = kit.polar(neck, aim + 90, 1);
    layer.line(neck[0], neck[1], lit[0], lit[1], &.{.snow});
    if (out < rib_long) return;
    for (0..5) |k| {
        const d = float(k);
        const base = kit.polar(at, aim + 180, rib_long - 1 - d);
        const wide = (4 - d) * 0.8 + wave * 0.7 * (1 - d / 5);
        const side = kit.polar(base, aim + 90, @max(0.6, wide));
        layer.line(base[0], base[1], side[0], side[1], &.{if (k < 2) .pink else .peach});
    }
    layer.disc(root[0], root[1], 1.5 + 0.2 * float(level), accents[level][1], 1);
    layer.put(root[0], root[1], accents[level][0]);
    layer.put(root[0], root[1] - 1, .snow);
}

pub const rib_long = 15;

/// he drops point first: a wedge of light over him, a white one before his feet
pub fn plunge(c: Canvas, layer: Canvas, x: f64, lift: f64, age: usize, level: usize) void {
    const foot = [2]f64{ x + 2, ground - lift + 1 };
    const top = [2]f64{ foot[0], @max(0, foot[1] - 20 - 9 * float(age)) };
    const waist = [2]f64{ foot[0], foot[1] - 7 };
    const lit = accents[level][1];
    kit.bar(layer, top, waist, 1, 13 + 2 * float(level), &.{ lit, .pink, .peach, .purple });
    kit.bar(layer, waist, .{ foot[0], foot[1] + 7 }, 13, 0.6, &.{ .snow, .peach });
    if (age > 1) kit.tear(layer, 0.18, age);
    kit.lay(c, layer, .purple, ground + 2);
}
