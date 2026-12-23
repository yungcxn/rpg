//! the loose wheel's parts: the wheel from every side, its cable, its bite, its marks

const std = @import("std");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");

pub const Color = kit.Color;
pub const float = kit.float;
pub const noise = kit.noise;
pub const ground = kit.ground;
pub const radius = 7;
/// the hub's height when the rim stands on the ground
pub const low = ground - radius + 1;

pub const Look = struct {
    level: usize = 0,
    heat: f64 = 0,
    fast: bool = true,
    rx: f64 = radius,
    ry: f64 = radius,
    slope: f64 = 0,
    wall: [2]f64 = .{ -2, 0 },
    back: bool = false,
};

pub const flat: Look = .{ .rx = 8, .ry = 3.4, .wall = .{ 0, 3 } };

// steel, orange, yellow, white: lit side, body, shadow of the rim; the dark between the spokes
const rim_light = [4]Color{ .snow, .sand, .snow, .snow };
const rim_body = [4]Color{ .sky, .orange, .sand, .snow };
const rim_dark = [4]Color{ .blue, .rust, .orange, .sand };
const inner = [4]Color{ .navy, .wine, .wine, .rust };
const spoke_lit = [4]Color{ .sky, .orange, .sand, .snow };
const spoke_dark = [4]Color{ .blue, .rust, .orange, .sand };

/// the level's own colours, light to dark: brass, crimson, the blue of an arc
pub const accents = [3][4]Color{
    .{ .snow, .sand, .orange, .rust },
    .{ .snow, .pink, .red, .wine },
    .{ .snow, .sky, .blue, .navy },
};

/// a fast one turns 20 degrees a frame, so that its five spokes never seem to stand or run back
pub fn wheel(c: Canvas, place_at: [2]f64, t: usize, look: Look) void {
    const at = [2]f64{ @round(place_at[0]), @round(place_at[1]) };
    const warm: usize = @intFromFloat(std.math.clamp(look.heat, 0, 3));
    const turn = if (look.fast) float(t) * kit.tau / 18.0 else float(t / 2 % 6) * kit.tau / 30.0;
    const deep: usize = @intFromFloat(@max(@abs(look.wall[0]), @abs(look.wall[1])));
    for (0..deep) |k| {
        const u = float(deep - k) / float(deep);
        side(c, .{ at[0] + look.wall[0] * u, at[1] + look.wall[1] * u }, t, look, warm, k);
    }
    face(c, at, turn, look, warm);
}

fn reach(look: Look, a: f64) f64 {
    const teeth = teeth_of(look.level);
    const part = @mod(a, kit.tau / teeth) / (kit.tau / teeth);
    return look.rx + switch (look.level) {
        // studs, saw teeth, long raked blades
        0 => @as(f64, if (part < 0.42) 2.1 else 0),
        1 => 3.2 * part,
        else => 4.8 * part * part,
    };
}

fn teeth_of(level: usize) f64 {
    return switch (level) {
        0 => 9,
        1 => 8,
        else => 6,
    };
}

fn side(c: Canvas, at: [2]f64, t: usize, look: Look, warm: usize, k: usize) void {
    var dy = -look.ry;
    while (dy <= look.ry) : (dy += 1) {
        const half = look.rx * @sqrt(@max(0, 1 - dy * dy / (look.ry * look.ry)));
        var dx = -@round(half);
        while (dx <= half) : (dx += 1) {
            const along = if (look.wall[0] != 0) dy + 20 else dx + 20;
            const block = (@as(usize, @intFromFloat(along)) + t * 2) % 4 < 2;
            const cold: Color = if (block) .navy else .blue;
            const tone = if (warm > 0) rim_dark[warm - 1] else cold;
            c.put(at[0] + dx, at[1] + dy + look.slope * dx, if (k == 0 and block) .navy else tone);
        }
    }
}

fn face(c: Canvas, at: [2]f64, turn: f64, look: Look, warm: usize) void {
    const wide = look.rx + 4;
    const squash = look.rx / look.ry;
    const way: f64 = if (look.back) -1 else 1;
    var dy: f64 = -@round(look.ry + 4 / squash + @abs(look.slope) * wide);
    const bottom = -dy;
    while (dy <= bottom) : (dy += 1) {
        var dx: f64 = -wide;
        while (dx <= wide) : (dx += 1) {
            const v = (dy - look.slope * dx) * squash;
            const d = std.math.hypot(dx, v);
            const a = std.math.atan2(v, dx * way) - turn;
            if (d > reach(look, a)) continue;
            const slot = warm > 0 and in_slot(.{ dx * way, v }, turn);
            const tone = if (slot) inner[warm] else tone_at(look, warm, d, a, (dx + v) / look.rx);
            c.put(at[0] + dx, at[1] + dy, tone);
        }
    }
}

const slots = 6;

/// hot, the wheel shows six even slots: spokes that thin make a face of the glow
fn in_slot(p: [2]f64, turn: f64) bool {
    for (0..slots) |k| {
        const a = turn + float(k) * kit.tau / slots;
        const x = @round(@cos(a) * 3.9 - 0.5);
        const y = @round(@sin(a) * 3.9 - 0.5);
        if ((p[0] == x or p[0] == x + 1) and (p[1] == y or p[1] == y + 1)) return true;
    }
    return false;
}

fn tone_at(look: Look, warm: usize, d: f64, a: f64, shade: f64) Color {
    const accent = accents[look.level];
    if (d > look.rx) {
        // the teeth are steel, their tips wear the level's colour
        if (look.level > 0 and d < look.rx + 1.3) return rim_body[warm];
        return if (shade < 0.4) accent[1] else accent[2];
    }
    const rim: f64 = if (look.level == 2) 1.8 else 2.1;
    if (d > look.rx - rim) {
        // a glint that runs round tells the turn
        if (look.fast and @mod(a, kit.tau / 2.0) < 0.5) return .snow;
        if (shade < -0.95) return rim_light[warm];
        return if (shade < 0.3) rim_body[warm] else rim_dark[warm];
    }
    if (d < 1.3) return .snow;
    if (d < 2.4) return if (shade < 0.1) .sand else .orange;
    // level 3 rakes its spokes as it rakes its blades
    const rake: f64 = if (look.level == 2) 0.16 * d else 0;
    const spoke = @mod(a + rake, kit.tau / 5.0);
    const near = @min(spoke, kit.tau / 5.0 - spoke) * d;
    if (near < 0.8 or warm > 0) return if (shade < 0.2) spoke_lit[warm] else spoke_dark[warm];
    return inner[warm];
}

pub fn edge(c: Canvas, layer: Canvas) void {
    kit.lay(c, layer, .ink, 63);
}

/// the arm's fork, shut on the axle or open with nothing in it
pub fn fork(c: Canvas, hand: [2]f64, hub: [2]f64, held: bool) void {
    if (held) {
        kit.bar(c, hand, hub, 2, 2, &.{ .sky, .navy });
        c.put(hub[0], hub[1], .sand);
        return;
    }
    const long = @max(1, std.math.hypot(hub[0] - hand[0], hub[1] - hand[1]));
    const way = [2]f64{ (hub[0] - hand[0]) / long, (hub[1] - hand[1]) / long };
    for ([2]f64{ -1.6, 1.6 }) |off| {
        const root = [2]f64{ hand[0] - way[0] * 2, hand[1] - way[1] * 2 };
        const end = [2]f64{
            hand[0] + way[0] * 4 - way[1] * off,
            hand[1] + way[1] * 4 + way[0] * off,
        };
        kit.bar(c, root, end, 3, 1, &.{ .snow, .sky, .purple });
    }
    c.put(hand[0], hand[1], .sand);
}

/// hangs by `sag` px and lies on the ground; under one px it is taut and hums
pub fn cable(c: Canvas, a: [2]f64, b: [2]f64, sag: f64, t: usize) void {
    const taut = sag < 1;
    const hum: f64 = if (taut) float(t % 2) - 0.5 else 0;
    const long = std.math.hypot(b[0] - a[0], b[1] - a[1]) + sag;
    const via = [2]f64{ (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 2 * sag + hum };
    cable_over(c, a, via, b, t, taut, long);
}

pub fn cable_over(
    c: Canvas,
    a: [2]f64,
    via: [2]f64,
    b: [2]f64,
    t: usize,
    taut: bool,
    long: f64,
) void {
    const count: usize = @intFromFloat(@max(1, long * 2));
    for (0..count + 1) |i| {
        const p = kit.bend(a, via, b, float(i) / float(count));
        const y = @min(p[1], ground + 1);
        const link = (i / 2 + 1000 - t) % 6;
        const strand: Color = if (taut) .sky else .blue;
        c.put(p[0], y + 1, .ink);
        const lit: Color = if (taut) .snow else .sky;
        c.put(p[0], y, switch (link) {
            0, 1 => lit,
            5 => .navy,
            else => strand,
        });
    }
}

/// what a fast wheel drags behind it: `path` runs from its place now into the past
pub fn ribbon(c: Canvas, path: []const [2]f64, wide: f64, colors: [3]Color) void {
    for (0..path.len -| 1) |i| {
        const u = float(i) / float(path.len - 1);
        const w = wide * (1 - u);
        if (u > 0.55 and noise(i, 3) < u - 0.4) continue;
        kit.bar(c, path[i], path[i + 1], w, w * 0.9, &.{colors[if (u < 0.6) 1 else 2]});
    }
    for (0..path.len / 2) |i| {
        const u = 1 - float(i * 2) / float(path.len);
        kit.bar(c, path[i], path[i + 1], wide * 0.5 * u, wide * 0.45 * u, &.{colors[0]});
    }
}

pub const cold_ribbon = [3]Color{ .snow, .sky, .blue };

/// hot it drags the level's own colour
pub fn ribbon_of(heat: f64, level: usize) [3]Color {
    if (heat < 1) return cold_ribbon;
    const accent = accents[level];
    return .{ accent[0], accent[1], accent[2] };
}

pub const Cut = struct { size: f64, deg: f64, level: usize, seed: usize };

/// the blow's picture, a cut along the rim's tangent: there at once, then it opens into two lips
/// and breaks up, with teeth in it at level 2 and double at level 3
pub fn sawcut(c: Canvas, layer: Canvas, at: [2]f64, age: usize, cut: Cut) void {
    lens(layer, at, age, cut);
    if (cut.level == 2 and age >= 2) {
        const second = kit.polar(at, cut.deg + 90, 4 + cut.size * 0.12);
        lens(layer, second, age - 2, .{
            .size = cut.size * 0.72,
            .deg = cut.deg,
            .level = 2,
            .seed = cut.seed + 9,
        });
    }
    const accent = accents[cut.level];
    kit.lay(c, layer, if (age < 5) accent[3] else .ink, ground + 3);
}

const cut_lives = 10;

fn lens(layer: Canvas, at: [2]f64, age: usize, cut: Cut) void {
    if (age >= cut_lives) return;
    const now = float(age);
    const long = cut.size * (if (age == 0) @as(f64, 0.7) else 1 + 0.03 * now);
    const wide = @min(4.6, 1.4 + cut.size * 0.09);
    const gap = if (age < 3) 0 else @min(3.5, (now - 2) * 0.8) * @min(1, cut.size / 16);
    var s: f64 = -1;
    while (s <= 1) : (s += 0.4 / long) {
        const bow = 0.16 * long * (1 - s * s) - 0.08 * long;
        const peak = if (s > 0.2) (1 - s) / 0.8 else (1 + s) / 1.2;
        const thick = wide * peak * (if (age < 3) @as(f64, 1) else @max(0.25, 0.62 - 0.07 * now));
        const cell: usize = @intFromFloat((s + 1) * long / 5);
        if (age > 5 and noise(cell + cut.seed, 6) < (now - 5) / 5 + 0.2) continue;
        const on = kit.polar(kit.polar(at, cut.deg, s * long), cut.deg - 90, bow);
        for ([2]f64{ -1, 1 }) |lip| {
            if (gap == 0 and lip > 0) continue;
            const p = kit.polar(on, cut.deg + 90, lip * gap * peak);
            var e = -thick;
            while (e <= thick) : (e += 0.5) {
                const q = kit.polar(p, cut.deg + 90, e / 2);
                const deep = @abs(e) / @max(0.5, thick);
                layer.put(q[0], q[1], cut_tone(cut.level, age, deep));
            }
        }
        if (cut.level != 1 or age > 4) continue;
        const along = @mod((s + 1) * long, 6) / 6;
        if (peak < 0.35) continue;
        var tooth: f64 = 0;
        while (tooth < 3.4 * along) : (tooth += 0.5) {
            const q = kit.polar(on, cut.deg - 90, thick / 2 + gap * peak + tooth);
            layer.put(q[0], q[1], cut_tone(cut.level, age, 0.8));
        }
    }
}

fn cut_tone(level: usize, age: usize, deep: f64) Color {
    const accent = accents[level];
    if (age < 3) return if (deep < 0.6) accent[0] else accent[1];
    if (age < 6) return if (deep < 0.4) accent[1] else accent[2];
    return if (age < 8) accent[2] else accent[3];
}

/// the rim biting: thin sparks that leave a stretch of it along its tangent, each on its own beat,
/// bent back by the air, their tips torn off
pub fn grind(c: Canvas, at: [2]f64, t: usize, power: f64, aim: f64, level: usize) void {
    const accent = accents[level];
    const lives = 4;
    const back: f64 = if (@cos(std.math.degreesToRadians(aim)) < 0) -1 else 1;
    for (0..if (power < 1) 4 else 6) |k| {
        const beat = t + k * 3;
        const age = float(beat % lives);
        const seed = beat / lives * 7 + k;
        const long = (7 + 5 * power) * (0.45 + 0.75 * noise(seed, 5));
        const way = aim + (noise(seed, 9) - 0.5) * 26;
        const root = kit.polar(at, aim + 90, (float(k) - 2) * 0.9);
        var far = long * age * 0.26;
        const head = @min(long, long * (0.4 + 0.3 * age));
        while (far <= head) : (far += 0.5) {
            const u = far / long;
            if (u > 0.62 and @mod(far + 2 * age, 4) < 1.6) continue;
            const on = kit.polar(root, way + back * 26 * u, far);
            const y = @min(ground + 1, on[1] + 3 * u * u);
            const cooled = u + age * 0.12;
            const hot = accent[if (cooled < 0.45) 0 else 1];
            c.put(on[0], y + 1, accent[if (u < 0.5) 2 else 3]);
            c.put(on[0], y, if (cooled < 0.9) hot else accent[2]);
        }
    }
}

const curls = [4][5][2]f64{
    .{ .{ 0, -1 }, .{ -1, 0 }, .{ -1, 1 }, .{ 0, 2 }, .{ 1, 1 } },
    .{ .{ -1, 0 }, .{ 0, -1 }, .{ 1, -1 }, .{ 2, 0 }, .{ 1, 1 } },
    .{ .{ 0, 1 }, .{ 1, 0 }, .{ 1, -1 }, .{ 0, -2 }, .{ -1, -1 } },
    .{ .{ 1, 0 }, .{ 0, 1 }, .{ -1, 1 }, .{ -2, 0 }, .{ -1, -1 } },
};

/// curled shavings off a turned shell: they fly, roll over, bounce once and go dull
pub fn shavings(c: Canvas, at: [2]f64, age: usize, seed: usize, n: usize, lean: f64) void {
    for (0..n) |k| {
        const up = 2.2 + 2.2 * noise(k + seed, 8);
        const out = lean * (0.4 + 0.9 * noise(k + seed, 3)) + (noise(k + seed, 6) - 0.5) * 1.6;
        const fall = 0.34;
        const land = (up + @sqrt(up * up + 2 * fall * @max(0, ground - at[1]))) / fall;
        const now = float(age);
        if (now > land + 14) continue;
        const flown = @min(now, land);
        const hop = if (now > land) kit.toss(now - land, 1.2, 0.4) else 0;
        const x = at[0] + out * (flown + @min(6, @max(0, now - land)) * 0.5);
        const y = @min(ground, at[1] - up * flown + fall * flown * flown / 2) - hop;
        const flies: [2]Color = if (now < 5) .{ .snow, .sand } else .{ .sand, .orange };
        const tones: [2]Color = if (now < land) flies else .{ .rust, .wine };
        const count: usize = if (now > land + 8) 3 else 5;
        for (curls[(age / 2 + k) % 4][0..count], 0..) |px, i| {
            c.put(x + px[0], y + px[1], tones[if (i < 2) 0 else 1]);
        }
    }
}

/// a tyre's print on the grass, still bright where it is young
pub fn print(c: Canvas, x: f64, y: f64, age: f64, live: f64) void {
    if (age < 0 or age > live * (0.7 + 0.3 * noise(@intFromFloat(@abs(x)), 4))) return;
    const column: usize = @intFromFloat(@abs(@round(x)));
    const cooled: Color = if (age < 7) .orange else .wine;
    const tone: Color = if (age < 3) .sand else cooled;
    if (column % 4 != 3) c.put(x, y, tone);
    if (column % 4 < 2) c.put(x, y + 1, if (age < 5) .rust else .ink);
    if (column % 4 == 2 and age < live * 0.6) c.put(x, y - 1, if (age < 4) .orange else .wine);
}

pub fn dust(c: Canvas, x: f64, floor: f64, age: usize, seed: usize, n: usize, lean: f64) void {
    for (0..n) |k| {
        const drift = (float(k) - float(n - 1) / 2) * 5 + lean * @sqrt(float(age));
        const y = floor - 1 - float(k % 2) * 2;
        kit.puff(c, x + drift, y, 2.6 + float(k % 2), age + k, 17, seed + k);
    }
}

/// the grass round the hot wheel, one step up, brass coloured right under it
pub fn glow(c: Canvas, x: f64, floor: f64, r: f64) void {
    for (0..c.h) |row| for (0..c.w) |col| {
        const d = std.math.hypot(float(col) - x, (float(row) - floor) * 2.6) / r;
        if (d > 1) continue;
        const index = c.px[row * c.w + col];
        if (index != @backingInt(Color.green) and index != @backingInt(Color.lime)) continue;
        if (d < 0.4 and Canvas.keep_at(float(col), float(row), 0.5 - d * 0.6)) {
            c.set(col, row, .sand);
        } else if (Canvas.keep_at(float(col), float(row), 1.3 * (1 - d))) c.set(col, row, .lime);
    };
}

/// steam off a hot wound: a short curl that climbs, leans and thins out
pub fn wisp(c: Canvas, at: [2]f64, age: usize, seed: usize) void {
    const now = float(age);
    const long = @min(5, 1 + now * 0.7);
    var k: f64 = 0;
    while (k < long) : (k += 0.5) {
        const high = now * 1.3 + k;
        const x = at[0] + @sin(high * 0.45 + float(seed)) * (1 + high * 0.09);
        if (age > 9 and noise(@intFromFloat(k), seed) < (now - 9) / 7) continue;
        c.put(x, at[1] - high, if (age < 9) .snow else .sky);
        if (age < 11) c.put(x + 1, at[1] - high, .sky);
    }
}

pub const Stand = struct {
    lift: f64 = 0,
    flip: bool = false,
    depth: f64 = 0,
    far: bool = false,
};

/// his body, `depth` px nearer to the watcher (or behind, below zero)
pub fn figure(c: Canvas, cast: kit.Cast, pose: kit.Pose, how: Stand) void {
    form_fx.shade(c, pose.x, ground + 1 + how.depth, @max(3, 7 - how.lift * 0.12));
    copy(c, cast, pose, how, null);
}

/// an afterimage: his outline in one colour, half of the body dithered into it
pub fn ghost(c: Canvas, cast: kit.Cast, pose: kit.Pose, how: Stand, color: Color) void {
    copy(c, cast, pose, how, color);
}

fn copy(c: Canvas, cast: kit.Cast, pose: kit.Pose, how: Stand, color: ?Color) void {
    const rig = cast.rig(pose.move);
    const rows = rig.frames[pose.frame];
    const left = @round(pose.x - rig.spec.center);
    const top = @round(ground + how.depth - how.lift - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (empty(index)) continue;
        const x = left + if (how.flip) 48 - float(i) else float(i);
        const y = top + float(j);
        if (color) |tone| {
            const rim = i == 0 or j == 0 or i + 1 == row.len or j + 1 == rows.len or
                empty(row[i - 1]) or empty(row[i + 1]) or
                empty(rows[j - 1][i]) or empty(rows[j + 1][i]);
            if (rim or Canvas.keep_at(x, y, 0.3)) c.put(x, y, tone);
        } else c.put_raw(x, y, index);
    };
}

fn empty(index: u8) bool {
    return index == 0 or index == art.Grid.hole;
}

pub fn hand_of(cast: kit.Cast, pose: kit.Pose, how: Stand) [2]f64 {
    const hand = kit.hand_of(cast, pose, .{ .flip = how.flip, .lift = how.lift });
    return .{ hand[0], hand[1] + how.depth };
}
