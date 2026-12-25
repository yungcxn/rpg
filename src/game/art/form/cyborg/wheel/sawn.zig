//! the loose wheel's rim at work: the cut it leaves, the sparks of its bite, curled shavings

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const wheel_rim = @import("rim.zig");
const flecks = @import("flecks.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// `floor`: the grass it is cut off by
pub const Cut = struct { size: f64, deg: f64, level: usize, seed: usize, floor: f64 };

/// `lean`: the way it is thrown, 1 to the right; a long cut raises dust off `line`, the grass under
/// the struck one; `floor` cuts all of it off
pub const Hit = struct {
    size: f64,
    deg: f64,
    level: usize,
    seed: usize,
    lean: f64 = 1,
    line: f64,
    floor: f64,
};

/// a blow of the rim whole: the cut, what flies off its ends, splinters of shell
pub fn struck(pen: anytype, layer: anytype, at: [2]f64, age: usize, hit: Hit) void {
    const k = hit.seed;
    if (hit.size >= 14) flecks.dust(pen, .{ at[0] - 4 * hit.lean, hit.line }, age, k * 5, .{
        .n = 3,
        .lean = -hit.lean,
        .floor = hit.floor,
    });
    const deg = if (hit.lean < 0) -hit.deg else hit.deg;
    sawcut(pen, layer, at, age, .{
        .size = hit.size,
        .deg = deg,
        .level = hit.level,
        .seed = k * 3 + 1,
        .floor = hit.floor,
    });
    // off both ends of the cut, the way the rim turns
    const aim = if (deg > 0 or (deg == 0 and hit.lean < 0)) deg + 180 else deg;
    flecks.throw(pen, cyborg_ink.polar(at, aim, hit.size * 0.7), age, k * 17, .{
        .level = hit.level,
        .n = @intFromFloat(hit.size / 3),
        .aim = aim,
        .fan = 13,
        .speed = hit.size / 2.6,
        .floor = hit.floor,
    });
    cyborg_ink.clods(pen, at, age, k * 13 + 2, .{
        .ground = hit.floor,
        .n = @intFromFloat(1 + hit.size / 7),
        .up = 1.6 + hit.size / 14,
        .lean = hit.lean * 0.8,
        .colors = &.{ .orange, .rust, .navy },
    });
    if (hit.level > 0) return;
    shavings(pen, at, age, k * 11, .{
        .n = @intFromFloat(hit.size / 6),
        .lean = hit.lean * 1.5,
        .floor = hit.floor,
    });
}

/// the blow's picture, a cut along the rim's tangent: there at once, then it opens into two lips
/// and breaks up, with teeth in it at level 2 and double at level 3
fn sawcut(pen: anytype, layer: anytype, at: [2]f64, age: usize, cut: Cut) void {
    lens(layer, at, age, cut);
    if (cut.level == 2 and age >= 2) {
        const second = cyborg_ink.polar(at, cut.deg + 90, 4 + cut.size * 0.12);
        lens(layer, second, age - 2, .{
            .size = cut.size * 0.72,
            .deg = cut.deg,
            .level = 2,
            .seed = cut.seed + 9,
            .floor = cut.floor,
        });
    }
    const accent = wheel_rim.accents[cut.level];
    layer.lay(pen, if (age < 5) accent[3] else .ink, cut.floor + 3);
}

const cut_lives = 10;

fn lens(layer: anytype, at: [2]f64, age: usize, cut: Cut) void {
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
        const on = cyborg_ink.polar(cyborg_ink.polar(at, cut.deg, s * long), cut.deg - 90, bow);
        for ([2]f64{ -1, 1 }) |lip| {
            if (gap == 0 and lip > 0) continue;
            const p = cyborg_ink.polar(on, cut.deg + 90, lip * gap * peak);
            var e = -thick;
            while (e <= thick) : (e += 0.5) {
                const q = cyborg_ink.polar(p, cut.deg + 90, e / 2);
                const deep = @abs(e) / @max(0.5, thick);
                layer.put(q[0], q[1], cut_tone(cut.level, age, deep));
            }
        }
        if (cut.level != 1 or age > 4) continue;
        const along = cyborg_ink.wrap((s + 1) * long, 6) / 6;
        if (peak < 0.35) continue;
        var tooth: f64 = 0;
        while (tooth < 3.4 * along) : (tooth += 0.5) {
            const q = cyborg_ink.polar(on, cut.deg - 90, thick / 2 + gap * peak + tooth);
            layer.put(q[0], q[1], cut_tone(cut.level, age, 0.8));
        }
    }
}

fn cut_tone(level: usize, age: usize, deep: f64) Color {
    const accent = wheel_rim.accents[level];
    if (age < 3) return if (deep < 0.6) accent[0] else accent[1];
    if (age < 6) return if (deep < 0.4) accent[1] else accent[2];
    return if (age < 8) accent[2] else accent[3];
}

pub const Grind = struct { power: f64, aim: f64, level: usize, floor: f64 };

/// the rim biting: thin sparks that leave a stretch of it along its tangent, each on its own beat,
/// bent back by the air, their tips torn off
pub fn grind(pen: anytype, at: [2]f64, t: usize, how: Grind) void {
    const accent = wheel_rim.accents[how.level];
    const power = how.power;
    const aim = how.aim;
    const lives = 4;
    const back: f64 = if (trig.cos(std.math.degreesToRadians(aim)) < 0) -1 else 1;
    for (0..if (power < 1) 4 else 6) |k| {
        const beat = t + k * 3;
        const age = float(beat % lives);
        const seed = beat / lives * 7 + k;
        const long = (7 + 5 * power) * (0.45 + 0.75 * noise(seed, 5));
        const way = aim + (noise(seed, 9) - 0.5) * 26;
        const root = cyborg_ink.polar(at, aim + 90, (float(k) - 2) * 0.9);
        var far = long * age * 0.26;
        const head = @min(long, long * (0.4 + 0.3 * age));
        while (far <= head) : (far += 0.5) {
            const u = far / long;
            if (u > 0.62 and cyborg_ink.wrap(far + 2 * age, 4) < 1.6) continue;
            const on = cyborg_ink.polar(root, way + back * 26 * u, far);
            const y = @min(how.floor + 1, on[1] + 3 * u * u);
            const cooled = u + age * 0.12;
            const hot = accent[if (cooled < 0.45) 0 else 1];
            pen.put(on[0], y + 1, accent[if (u < 0.5) 2 else 3]);
            pen.put(on[0], y, if (cooled < 0.9) hot else accent[2]);
        }
    }
}

const curls = [4][5][2]f64{
    .{ .{ 0, -1 }, .{ -1, 0 }, .{ -1, 1 }, .{ 0, 2 }, .{ 1, 1 } },
    .{ .{ -1, 0 }, .{ 0, -1 }, .{ 1, -1 }, .{ 2, 0 }, .{ 1, 1 } },
    .{ .{ 0, 1 }, .{ 1, 0 }, .{ 1, -1 }, .{ 0, -2 }, .{ -1, -1 } },
    .{ .{ 1, 0 }, .{ 0, 1 }, .{ -1, 1 }, .{ -2, 0 }, .{ -1, -1 } },
};

const Curls = struct { n: usize, lean: f64, floor: f64 };

/// curled shavings off a turned shell: they fly, roll over, bounce once and go dull
pub fn shavings(on: anytype, at: [2]f64, age: usize, seed: usize, how: Curls) void {
    // young they are still hot
    const pen = cyborg_ink.in_light(on, &.{ .snow, .sand });
    for (0..how.n) |k| {
        const up = 2.2 + 2.2 * noise(k + seed, 8);
        const out = how.lean * (0.4 + 0.9 * noise(k + seed, 3)) + (noise(k + seed, 6) - 0.5) * 1.6;
        const fall = 0.34;
        const land = (up + @sqrt(up * up + 2 * fall * @max(0, how.floor - at[1]))) / fall;
        const now = float(age);
        if (now > land + 14) continue;
        const flown = @min(now, land);
        const hop = if (now > land) cyborg_ink.toss(now - land, 1.2, 0.4) else 0;
        const x = at[0] + out * (flown + @min(6, @max(0, now - land)) * 0.5);
        const y = @min(how.floor, at[1] - up * flown + fall * flown * flown / 2) - hop;
        const flies: [2]Color = if (now < 5) .{ .snow, .sand } else .{ .sand, .orange };
        const tones: [2]Color = if (now < land) flies else .{ .rust, .wine };
        const count: usize = if (now > land + 8) 3 else 5;
        for (curls[(age / 2 + k) % 4][0..count], 0..) |px, i| {
            pen.put(x + px[0], y + px[1], tones[if (i < 2) 0 else 1]);
        }
    }
}
