//! the staff's light: thrusts, blows, cuts, what each level sheds, the opened ground, its leaves

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const Scratch = @import("../Scratch.zig");
const cyborg_ink = @import("../ink.zig");
const shaft = @import("shaft.zig");
const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

// the line the strips stand on, a world gives its own
const strip_ground = 56;

/// the staff's leaf of light on its own: it flies flat, turns over once and breaks into its kind
pub fn flung_leaf(
    pen: anytype,
    from: [2]f64,
    along: [2]f64,
    far: f64,
    age: usize,
    how: Flung,
) void {
    const flies = 6;
    const accent = shaft.accents[how.level];
    if (cyborg_ink.since(age, flies)) |gone| {
        const end: [2]f64 = .{ from[0] + along[0] * far, from[1] + along[1] * far };
        return shed(pen, .{ end[0], end[1] - 2 }, gone, .{
            .ground = how.ground,
            .n = 6,
            .seed = 31,
            .dir = -70,
            .spread = 90,
            .far = 18,
            .level = how.level,
        });
    }
    const on = far * ease.out(.cubic, float(age + 1) / flies);
    shaft.lance(pen, from, along, on - 6, @min(4, age), 2, how.level);
    const thin = ([flies]f64{ 1, 1.1, 0.7, 0.4, 0.8, 1 })[age];
    const deg: f64 = if (along[0] < 0) 180 else 90 * along[1];
    for ([_]f64{ 1, 0 }) |rim| {
        const root = on - 14 - rim;
        shaft.blade(pen, .{ from[0] + along[0] * root, from[1] + along[1] * root }, deg, .{
            .len = 19 + 2 * rim,
            .half = &.{ 1.5 + rim, 3.6 * thin + rim, 4.6 * thin + rim, 3 * thin + rim, 0.6 + rim },
            .ramp = if (rim > 0) &.{.ink} else &.{ accent.rim, accent.lit[1], .snow },
        });
    }
}

const Flung = struct { ground: f64 = strip_ground, level: usize };

pub const Blow = struct {
    ground: f64 = strip_ground,
    seed: usize,
    big: f64 = 1,
    dir: f64 = -90,
    level: usize,
};

/// its light comes a frame after the foe's flash, two white shapes never at once
pub fn blow(pen: anytype, at: [2]f64, since_hit: usize, how: Blow) void {
    if (since_hit == 0) return;
    const age = since_hit - 1;
    // a dark rim, so that the blow stays a shape of its own before a white foe
    for ([_]f64{ 1, 0 }) |rim| if (rim == 0 or age < 3) rays(pen, at, age, .{
        .n = 7,
        .r = 5 * how.big + rim,
        .ramp = if (rim > 0) &.{shaft.accents[how.level].halo} else shaft.accents[how.level].rays,
        .fat = rim,
    });
    shed(pen, at, age, .{
        .n = @intFromFloat(@round(if (how.level == 2) 1 + 2 * how.big else 4 * how.big)),
        .seed = how.seed,
        .dir = how.dir,
        .ground = how.ground,
        .far = 17 * how.big,
        .level = how.level,
    });
}

pub const Shed = struct {
    ground: f64 = strip_ground,
    n: usize,
    seed: usize,
    dir: f64 = -90,
    spread: f64 = 50,
    far: f64 = 18,
    level: usize,
};

/// the light that breaks off, a kind a level: needles, falling leaves, bolts
pub fn shed(pen: anytype, at: [2]f64, age: usize, how: Shed) void {
    // a leaf is a shape of its own, half as many are enough
    const n = if (how.level == 1) (how.n + 1) / 2 else how.n;
    for (0..n) |k| switch (how.level) {
        0 => needle(pen, at, age, k, how),
        1 => falling(pen, at, age, k, how),
        else => bolt(pen, at, age, k, how),
    };
}

// straight and fast, longest at the start, it drops with its point down
fn needle(pen: anytype, at: [2]f64, age: usize, k: usize, how: Shed) void {
    const life = 9 + 7 * noise(k + 3, how.seed);
    const part = float(age) / life;
    if (part >= 1) return;
    const ramp = shaft.accents[how.level].shed;
    const deg = how.dir + (noise(k, how.seed + 1) - 0.5) * 2 * how.spread;
    const far = how.far * (0.6 + 0.9 * noise(how.seed + 2, k));
    const long = 7 * (1 - part) + 1;
    var last: [2]f64 = undefined;
    for (0..2) |end| {
        const now = @max(0, float(age) + float(end) * 0.8);
        const u = @min(1, now / life);
        const p = shaft.tip(at, deg, far * (1 - (1 - u) * (1 - u) * (1 - u)));
        const y = @min(how.ground, p[1] + 0.09 * now * now);
        if (end == 1) {
            const lean = shaft.angle(last, .{ p[0], y });
            const tail = shaft.tip(.{ p[0], y }, lean + 180, long);
            const tone = ramp[@intFromFloat(part * float(ramp.len))];
            cyborg_ink.line(pen, tail[0], tail[1], p[0], y, &.{tone});
            if (part < 0.6) pen.put(p[0], y, .snow);
        }
        last = .{ p[0], y };
    }
}

// a point, a rib and a stem: tilted up, broad, on its edge, tilted down
const turning_leaf = [4][]const []const u8{
    &.{ "....kkk", "..kkSsk", ".kSSsok", ".kssok.", "kkkkk..", "k......" },
    &.{ "...kkk..", ".kkSSskk", "kkssook.", "..kkkk.." },
    &.{ "kk......", ".kkSskk.", "..ksookk", "...kkk.." },
    &.{ "kkk....", "kSskk..", "ksSSok.", ".kssok.", "..kkkkk", "......k" },
};

// flung up, then it turns over and rocks down from side to side and lies in the grass
fn falling(pen: anytype, at: [2]f64, age: usize, k: usize, how: Shed) void {
    const life = 26 + 12 * noise(k + 3, how.seed);
    const part = float(age) / life;
    if (part >= 1) return;
    const deg = how.dir + (noise(k, how.seed + 1) - 0.5) * 2 * how.spread;
    const far = how.far * (0.6 + 0.8 * noise(how.seed + 2, k));
    const u = @min(1, float(age + 1) / 9);
    const p = shaft.tip(at, deg, far * (1 - (1 - u) * (1 - u)));
    const sink = @max(0, float(age) - 5);
    const y = @min(how.ground + 1, p[1] + sink * 0.9);
    const lies = y > how.ground;
    const rock = trig.sin(sink * 0.34 + float(k) * 2) * @min(5, sink * 0.6);
    // it is dark by its last frames and sinks into the grass
    const cold = part > 0.8;
    const view = turning_leaf[if (lies) 2 else (age / 4 + k) % 4];
    for (view, 0..) |row, j| for (row, 0..) |cell, i| {
        const tone: Color = switch (cell) {
            'S' => if (cold) .orange else .snow,
            's' => if (cold) .rust else .sand,
            'o' => if (cold) .rust else .orange,
            'k' => if (part > 0.9) continue else .wine,
            else => continue,
        };
        pen.put(p[0] + rock + float(i) - 3, y + float(j) - 3, tone);
    };
}

// it jumps from corner to corner, another way every second frame, and is gone
fn bolt(pen: anytype, at: [2]f64, age: usize, k: usize, how: Shed) void {
    const life: usize = 4 + @as(usize, @intFromFloat(4 * noise(k + 3, how.seed)));
    if (age >= life) return;
    const deg = how.dir + (noise(k, how.seed + 1) - 0.5) * 2 * how.spread;
    const far = how.far * (0.7 + 0.8 * noise(how.seed + 2, k));
    const out = @min(1, float(age + 2) / 4);
    const gone = @max(0, float(age) - float(life) * 0.5) / float(life) * 1.8;
    const a = shaft.tip(at, deg, 3 + far * gone);
    const b = shaft.tip(at, deg, 3 + far * out);
    arc(pen, a, b, how.seed + k * 7 + age / 2, age * 2 >= life);
}

/// a jagged arc between two points: white at its core, a red shade under it
pub fn arc(pen: anytype, a: [2]f64, b: [2]f64, seed: usize, dying: bool) void {
    const long = trig.hypot(b[0] - a[0], b[1] - a[1]);
    if (long < 2) return;
    const count: usize = @max(2, @as(usize, @intFromFloat(long / 5)));
    const across: [2]f64 = .{ -(b[1] - a[1]) / long, (b[0] - a[0]) / long };
    for ([_]bool{ true, false }) |under| {
        var last = a;
        for (1..count + 1) |i| {
            const side: f64 = if ((i + seed) % 2 == 0) 1 else -1;
            const jag = if (i == count) 0 else side * (1.5 + 2.4 * noise(i, seed));
            const on = cyborg_ink.mix(a, b, float(i) / float(count));
            const p: [2]f64 = .{ on[0] + across[0] * jag, on[1] + across[1] * jag };
            const low: f64 = if (under) 1 else 0;
            const near = i * 2 <= count + 1;
            const alive: Color = if (near) .snow else .pink;
            const shade: Color = if (dying) .purple else .red;
            const core: Color = if (dying) .red else alive;
            const tone = if (under) shade else core;
            cyborg_ink.line(pen, last[0], last[1] + low, p[0], p[1] + low, &.{tone});
            last = p;
        }
    }
}

/// what is left of the wheel's light once the staff lies level in his hand
pub fn fading(pen: anytype, at: [2]f64, age: usize, level: usize) void {
    const dying = shaft.accents[level].dying;
    for ([_]f64{ 0, 180 }) |add| sweep(pen, .{
        .at = at,
        .rx = shaft.reach + 1,
        .ry = shaft.reach + 1,
        .a0 = add - 100,
        .a1 = add,
        .thick = 6 - float(age),
        .eat = 0.15 + 0.22 * float(age),
        .bands = if (age < 2) dying else dying[1..],
        .strands = true,
        .floor = 63,
    });
}

/// light driven into the earth: splits run from `x`, cool, and close
pub fn split(
    pen: anytype,
    at: [2]f64,
    ahead: [2]f64,
    age: usize,
    ways: []const [2]f64,
    level: usize,
) void {
    if (age > 34) return;
    const shed_ramp = shaft.accents[level].shed;
    const color = shed_ramp[@min(shed_ramp.len - 1, age / 7)];
    const aside: [2]f64 = .{ @abs(ahead[1]), @abs(ahead[0]) };
    for (ways, 0..) |way, n| {
        const u = @min(1, float(age + 1) / 5);
        const steps: usize = @intFromFloat(@abs(way[0]) / 6 + 1);
        const shut = @max(0, float(age) - 18) / 17;
        var last = at;
        for (1..steps + 1) |k| {
            const part = float(k) / float(steps);
            if (part > u + 0.1) break;
            const jag = (noise(k, n + 3) - 0.5) * 4;
            const on = way[0] * part;
            const off = way[1] * part + jag;
            const p: [2]f64 = .{
                at[0] + ahead[0] * on + aside[0] * off,
                at[1] + ahead[1] * on + aside[1] * off,
            };
            if (1 - part > shut) {
                cyborg_ink.line(pen, last[0], last[1] + 1, p[0], p[1] + 1, &.{.navy});
                cyborg_ink.line(pen, last[0], last[1], p[0], p[1], &.{color});
            }
            last = p;
        }
    }
}

const Standing = struct { half: []const f64, lean: f64, long: f64 = 1 };

// a lancet; one leaf with a young one at its foot; a blade with hooks
const standing = [3][]const Standing{
    &.{.{ .half = &.{ 1.8, 2.8, 3.2, 2.6, 1.6, 0.5 }, .lean = 10 }},
    &.{
        .{ .half = &.{ 1.2, 1.2, 1.8, 1.6, 1, 0.5 }, .lean = -34, .long = 0.45 },
        .{ .half = &.{ 1.8, 1.8, 3.2, 3, 1.8, 0.5 }, .lean = 12 },
    },
    &.{.{
        .half = &.{ 2.2, 1.8, 1.5, 1.4, 1.4, 4.6, 3.6, 2.8, 2.2, 1.8, 1.4, 1, 0.5 },
        .lean = 12,
    }},
};

pub const Leaf = struct { long: f64, falls: usize, level: usize };

pub const Fire = struct { part: f64 = 1, level: usize };

/// the light that burns on both leaves after a slam, of the level's kind: straight tongues, leaning
/// ones that curl, jagged ones; the leaves keep their length
pub fn burning(pen: anytype, roots: [2][2]f64, t: usize, fire: Fire) void {
    const accent = shaft.accents[fire.level];
    const deg = shaft.angle(roots[0], roots[1]);
    for (roots, [_]f64{ deg + 180, deg }, 0..) |root, way, end| for (0..3) |k| {
        // at his own end only the point burns, he stays clear
        if (end == 0 and k < 2) continue;
        const beat = t / 2 + end;
        const high = @round((4 + 5 * noise(k + 3 + end * 5, beat)) * fire.part);
        if (high < 1) continue;
        const at = shaft.tip(root, way, 1 + float(k) * 4);
        const side: f64 = if ((beat + k) % 2 == 0) -1 else 1;
        if (fire.level == 2) {
            const top: [2]f64 = .{ at[0] + side * 3, at[1] - 4 - high };
            arc(pen, .{ at[0], at[1] - 1 }, top, beat + k, high < 4);
            continue;
        }
        var up: f64 = 0;
        while (up <= high) : (up += 1) {
            const u = up / high;
            const bent = if (fire.level == 0) 0 else side * 3 * u * u;
            const x = @round(at[0] + bent);
            const y = @round(at[1]) - 2 - up;
            const wide: f64 = if (u < 0.5) 1 else 0;
            var dx = -wide;
            while (dx <= wide) : (dx += 1) {
                const tone = if (dx == 0 and u < 0.6) .snow else accent.rays[1];
                pen.put(x + dx, y, tone);
            }
        }
        pen.put(@round(at[0]) + side * 2, @round(at[1]) - 4 - high, accent.rays[3]);
    };
}

pub fn earth(pen: anytype, at: [2]f64, ahead: f64, age: usize, seed: usize, big: f64) void {
    cyborg_ink.clods(pen, .{ at[0], at[1] - 2 }, age, seed, .{
        .ground = at[1],
        .n = @intFromFloat(5 * big),
        .up = 2.4 + big * 0.5,
        .out = 1.3 + big * 0.3,
        .grass = true,
    });
    // all of it goes on ahead, he stays clear
    dust(pen, at[0] + 2 * ahead, at[1], age, 2 + big * 0.5, 9 * big * ahead, seed);
    dust(pen, at[0] + 8 * ahead, at[1], age, 2.4 + big * 0.7, 15 * big * ahead, seed + 3);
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
    const near = @min(s.rx, s.ry);
    const cos = trig.cos(s.tilt * shaft.rad);
    const sin = trig.sin(s.tilt * shaft.rad);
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
            if (rho > 1 or rho < 0.05 or (1 - rho) * near > s.thick + 1) continue;
            const t = turned((trig.atan2(ny, nx) / shaft.rad - s.a0) * way) / span;
            if (t > 1) continue;
            const local = trig.hypot(dx, dy) / rho;
            const depth = (1 - rho) * local;
            const lane: usize = @intFromFloat(@trunc(depth));
            const cut = s.eat + s.comb * noise(lane, s.seed + 7);
            if (t < cut) continue;
            const part = (t - s.eat) / (1 - s.eat);
            const point = (part - 0.9) / 0.1 * 0.5;
            const head: f64 = if (!s.blunt and part > 0.9) 1 - point else 1;
            const flat = 0.6 + 0.4 * local / @max(s.rx, s.ry);
            const grow = if (s.blunt) part * @sqrt(part) else widened(part);
            const w = @max(1, s.thick * flat * head * grow);
            if (depth > w) continue;
            if (s.split and w > 4 and @abs(depth - w * 0.5) < 0.5) {
                pen.put(x, y, s.bands[s.bands.len - 1]);
                continue;
            }
            var shade = depth / w * 0.72 + (1 - part) * 0.5;
            if (s.strands and lane % 3 == 2 and part < 0.85) shade += 0.22;
            if (depth > w - 1) shade = 1;
            const count = float(s.bands.len);
            pen.put(x, y, s.bands[@intFromFloat(@trunc(@min(count - 1, shade * count)))]);
        }
    }
}

/// dust off the ground: light above, dark below, holed at two thirds, then crumbs
pub fn dust(on: anytype, x: f64, y: f64, age: usize, size: f64, go: f64, seed: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    for (0..3) |k| {
        const life = 9 + float(k) * 3 + noise(seed, k) * 3;
        const part = float(age) / life;
        if (part >= 1) continue;
        const r = size * (1 - float(k) * 0.22) * (0.6 + part) * (1.2 - part * part);
        const px = x + go * (1 - (1 - part) * (1 - part)) * (1 + float(k) * 0.6);
        const py = y - r * 0.7 - part * 3 * float(k);
        if (part > 0.72) {
            for (0..4) |q| {
                const a = float(q) * 1.7 + float(k);
                pen.put(px + trig.cos(a) * r, py + trig.sin(a) * r * 0.6, .sand);
            }
            continue;
        }
        cyborg_ink.ragged(pen, px, py, r, 0.8, .rust, seed + k + age / 3, 1);
        cyborg_ink.ragged(pen, px, py - 0.8, r - 0.5, 0.7, .sand, seed + k + age / 3, 1);
        if (part > 0.5) cyborg_ink.disc(pen, px + 0.6, py - 0.2, r * 0.45, .green, 1);
    }
}

pub const Rays = struct { n: usize, r: f64, ramp: []const Color, fat: f64 = 0 };

/// rays round an empty middle, unequal, another set each frame
pub fn rays(pen: anytype, at: [2]f64, age: usize, how: Rays) void {
    if (age > 4) return;
    for (0..how.n) |k| {
        const a = (float(k) + noise(k, age + 5) * 0.8) / float(how.n) *
            std.math.tau;
        const long: f64 = if (k % 3 == age % 3) 1.9 else 1;
        const from = 2.5 + float(age) * how.r * 0.22 - how.fat;
        const len = how.r * long * (1 - float(age) * 0.2) * (0.6 + 0.4 * noise(age, k));
        const deg = a / shaft.rad;
        const wide: f64 = if (age < 2) 1.2 else 0.5;
        shaft.blade(pen, .{ at[0] + trig.cos(a) * from, at[1] + trig.sin(a) * from }, deg, .{
            .len = len + how.fat,
            .half = &.{ wide + how.fat, 0.8 * wide + how.fat, 0.5 + how.fat },
            .ramp = &.{how.ramp[@min(how.ramp.len - 1, age * how.ramp.len / 4)]},
        });
    }
}

/// a leaf of light out of the ground, of the level's own shape: up in two frames, it stands until
/// `falls`, then it breaks into what the level sheds
pub fn stands_up(pen: anytype, scratch: *Scratch, at: [2]f64, age: usize, leaf: Leaf) void {
    const level = leaf.level;
    const long = leaf.long;
    const breaks = 4;
    if (age < leaf.falls + breaks) {
        const grown = ([_]f64{ 0.55, 1.12, 1.04, 1 })[@min(3, age)];
        const accent = shaft.accents[level];
        const torn = cyborg_ink.since(age, leaf.falls);
        const holes: Torn = .{
            .under = scratch,
            .share = if (torn) |gone| 0.25 + 0.2 * float(gone) else 0,
            .seed = age,
        };
        const alive: []const Color = &.{ accent.rim, accent.lit[1], .snow };
        const born: []const Color = &.{ accent.rim, .snow };
        const whole = if (age < 2) born else alive;
        const ramp = if (torn != null) accent.dying[0..2] else whole;
        for (standing[level]) |shape| {
            var half: [13]f64 = undefined;
            for (shape.half, half[0..shape.half.len]) |w, *out| out.* = w * (0.8 + long / 60);
            shaft.blade(holes, .{ at[0], at[1] + 2 }, shape.lean - 90, .{
                .len = long * grown * shape.long,
                .half = half[0..shape.half.len],
                .ramp = ramp,
            });
        }
        scratch.lay(pen, if (torn == null) .ink else accent.halo, at[1] + 1);
    }
    cyborg_ink.clods(pen, at, age, @intFromFloat(at[0]), .{
        .ground = at[1] - 1,
        .n = 3,
        .up = 2.6,
        .out = 1.2,
        .grass = true,
    });
    const gone = cyborg_ink.since(age, leaf.falls) orelse return;
    shed(pen, .{ at[0] + long * 0.14, at[1] - long * 0.6 }, gone, .{
        .ground = at[1] - 1,
        .n = 2,
        .seed = @intFromFloat(at[0]),
        .far = 12,
        .dir = -70,
        .level = level,
    });
}

/// a whole turn's rest, 0 to 360
fn turned(deg: f64) f64 {
    return deg - 360 * @floor(deg / 360);
}

// how a cut's light widens along it: its part to the power 0.8
const widths = blk: {
    @setEvalBranchQuota(200_000);
    var out: [1026]f64 = undefined;
    for (&out, 0..) |*width, i| width.* = std.math.pow(f64, float(i) / 1024.0, 0.8);
    break :blk out;
};

fn widened(part: f64) f64 {
    const at = std.math.clamp(part, 0, 1) * 1024;
    const low: usize = @intFromFloat(@trunc(at));
    return widths[low] + (widths[low + 1] - widths[low]) * (at - float(low));
}

// what a breaking leaf has lost by now is not drawn
const Torn = struct {
    under: *Scratch,
    share: f64,
    seed: usize,

    pub fn put(self: Torn, x: f64, y: f64, color: Color) void {
        const column: usize = @intFromFloat(@max(0, @round(x)));
        const row: usize = @intFromFloat(@max(0, @round(y)));
        const seed = self.seed;
        const cell = noise((column + row / 2) / 3 + seed * 7, (row + column / 3) / 2 + seed);
        if (cell >= self.share) self.under.put(x, y, color);
    }
};
