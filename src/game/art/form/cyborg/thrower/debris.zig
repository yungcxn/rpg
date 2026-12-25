//! what flies and settles round the thrower's blows: lumps, clouds, strokes, tongues of fire

const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const jointed = @import("jointed.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

pub const up: f64 = -std.math.pi / 2.0;
const left: f64 = std.math.pi;
// the strips' ground line
const strip_ground = 56;

pub const shell = [_]Color{ .ink, .wine, .rust, .orange, .sand };
pub const iron = [_]Color{ .ink, .navy, .blue, .sky, .snow };
const earth = [_]Color{ .ink, .wine, .rust, .rust, .sand };
const splinters = [_]Color{ .ink, .purple, .pink, .peach, .snow };

pub fn polar(from: [2]f64, angle: f64, far: f64) [2]f64 {
    return .{ from[0] + trig.cos(angle) * far, from[1] + trig.sin(angle) * far };
}

/// what is left of 1 after `x`, e to the -x
fn fading(x: f64) f64 {
    const u = x / 32;
    var out = 1 - u * (1 - u / 2 * (1 - u / 3 * (1 - u / 4 * (1 - u / 5 * (1 - u / 6)))));
    for (0..5) |_| out *= out;
    return out;
}

/// a lozenge from its root along `angle`, thickest a third of the way
pub fn blade(pen: anytype, root: [2]f64, angle: f64, long: f64, wide: f64, color: Color) void {
    if (long < 0.5) return;
    const cos = trig.cos(angle);
    const sin = trig.sin(angle);
    var d: f64 = 0;
    while (d <= long) : (d += 0.5) {
        const u = d / long;
        const half = wide / 2 * (if (u < 0.33) 0.35 + u * 1.97 else (1 - u) / 0.67);
        const at = [2]f64{ root[0] + cos * d, root[1] + sin * d };
        var s = -half;
        while (s <= half) : (s += 0.5) pen.put(at[0] - sin * s, at[1] + cos * s, color);
    }
}

const chips = [_][]const []const u8{
    &.{ ".kkk.", "ksook", "kouwk", ".kkk." },
    &.{ ".kk.", "ksok", "kowk", ".kk." },
    &.{ "kkkk..", "kssok.", ".kouwk", "..kkk." },
    &.{ ".kkkk.", "ksoouk", "kouuwk", "kuuwwk", ".kkkk." },
};

pub const Throw = struct {
    // the world's line they lie down on
    ground: f64 = strip_ground,
    count: usize,
    angle: f64 = up,
    spread: f64 = 1.6,
    speed: f64 = 2.6,
    life: usize = 24,
    ramp: []const Color = &earth,
    big: bool = false,
    pull: f64 = 0.22,
    // what glows of them whatever the hour
    burning: []const Color = &.{},
};

/// lumps thrown on arcs that turn, land, lie and are gone
pub fn scatter(on: anytype, age: usize, from: [2]f64, seed: usize, how: Throw) void {
    const pen = cyborg_ink.in_light(on, how.burning);
    for (0..how.count) |k| {
        const early = noise(k + 5, seed) * float(how.life) * 0.4;
        const own = how.life - @as(usize, @intFromFloat(early));
        if (age >= own) continue;
        const way: Way = .{
            .angle = how.angle + (noise(k + 1, seed) - 0.5) * how.spread,
            .speed = how.speed * (0.5 + noise(k + 9, seed) * 0.7),
            .pull = how.pull,
            .ground = how.ground,
        };
        const at = way.at(from, float(age));
        const lying = at[1] >= how.ground - 1;
        const shape = pick: {
            if (float(age) > float(own) * 0.75) break :pick 1;
            if (how.big) break :pick 3;
            break :pick k % 3;
        };
        const turn: f64 = if (lying) 0 else @round(float(age) * (0.3 + noise(k, seed) * 0.4)) * 0.8;
        jointed.turned(pen, chips[shape], at, .{ .angle = turn, .ramp = how.ramp });
    }
}

/// how a thing is thrown, its speed in px a frame
pub const Way = struct {
    angle: f64,
    speed: f64,
    pull: f64,
    ground: f64 = strip_ground,

    /// where it is after `age`, sliding to rest where it meets the ground
    pub fn at(way: Way, from: [2]f64, age: f64) [2]f64 {
        const vx = trig.cos(way.angle) * way.speed;
        const vy = trig.sin(way.angle) * way.speed;
        const pull = way.pull;
        const floor = way.ground + 1 + cyborg_ink.wrap(@abs(way.angle * 7), 3);
        const lands = (-vy + @sqrt(vy * vy + 2 * pull * @max(0, floor - from[1]))) / pull;
        if (age <= lands) return .{ from[0] + vx * age, from[1] + vy * age + pull / 2 * age * age };
        const slide = 1 - fading((age - lands) * 0.4);
        return .{ from[0] + vx * (lands + slide * 2), floor };
    }
};

pub const Puff = struct {
    // the world's line it stands on
    ground: f64 = strip_ground,
    life: usize = 18,
    size: f64 = 4,
    // which way it leans, px a frame at its birth
    push: f64 = 1.4,
};

const cloud = [_]Color{ .wine, .rust, .sand };
const lumps = 6;
const rise = 0.35;

/// a rolling cloud: spikes for two frames, then lumps lit from above, then torn from its foot
pub fn puff(on: anytype, age: usize, at: [2]f64, seed: usize, how: Puff) void {
    if (age >= how.life) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const a = float(age);
    const u = a / float(how.life);
    const side = std.math.sign(how.push);
    if (age < 2) {
        const lean: f64 = if (how.push < 0) left + 0.35 else -0.35;
        for (0..3) |k| blade(
            pen,
            .{ at[0], at[1] - float(k) * 1.5 },
            lean + (float(k) - 1) * 0.3 * side,
            how.size * (1.2 + a) * (1 - float(k) * 0.2),
            how.size * 0.6,
            cloud[2 - k],
        );
        return;
    }
    const far = how.push * 4 * (1 - fading(a / 5));
    const keep = if (u < 0.45) 1 else 1.2 - (u - 0.45) * 2.2;
    const swell = 0.65 + 0.35 * trig.sin(@min(1, u * 1.8) * 1.57);
    for (0..lumps) |k| {
        const own = noise(k, seed + 7);
        const behind = float(k) / float(lumps);
        const r = how.size * swell * (0.42 + 0.42 * own);
        const spread = how.size * (0.7 + u) * (behind * 2 - 0.7);
        const x = at[0] + far - spread * side;
        const lump = how.size * noise(seed + 3, k) * (0.6 + u * 0.8);
        const y = at[1] - r * 0.7 - lump - a * rise * (0.6 + own);
        for (cloud, 0..) |color, tone| {
            const shift = float(tone);
            const inner = r - shift * (0.9 + shift * 0.35);
            if (inner < 0.6 and tone > 0) continue;
            var dy = -@ceil(inner);
            while (dy <= @ceil(inner)) : (dy += 1) {
                var dx = -@ceil(inner);
                while (dx <= @ceil(inner)) : (dx += 1) {
                    if (dx * dx + dy * dy > inner * inner + 0.4) continue;
                    const px = @round(x) + dx - shift * 0.4;
                    const py = @round(y) + dy - shift * 0.8;
                    if (py > how.ground + 5) continue;
                    if (torn(.{ px, py }, seed + k, keep)) pen.put(px, py, color);
                }
            }
        }
    }
}

// chunks of 2 px fall out of a shape as `keep` goes down, a tear and no dither
fn torn(at: [2]f64, seed: usize, keep: f64) bool {
    if (keep >= 1) return true;
    const column: i64 = @intFromFloat(@floor(at[0] / 2));
    const row: i64 = @intFromFloat(@floor(at[1] / 2));
    const x: usize = @intCast(column & 63);
    const y: usize = @intCast(row & 63);
    return noise(x + 3, y * 7 + seed) < keep;
}

/// strokes round an empty middle, two of them long
pub fn rays(
    pen: anytype,
    at: [2]f64,
    age: usize,
    size: f64,
    ramp: []const Color,
    seed: usize,
) void {
    if (age > 4) return;
    for (0..8) |k| {
        const a = (float(k) + noise(k, seed + age) * 0.7) * std.math.tau / 8;
        const long = size * (if (k % 4 == 1) @as(f64, 1.5) else 0.6 + noise(k, seed) * 0.4);
        const from = polar(at, a, size * (0.3 + float(age) * 0.28));
        const color = ramp[@min(ramp.len - 1, age / 2)];
        blade(pen, from, a, long * (1 - float(age) * 0.16), 2.4, color);
    }
}

pub fn tongue(pen: anytype, root: [2]f64, aim: f64, long: f64) void {
    blade(pen, root, aim, long, 5, .red);
    blade(pen, root, aim, long * 0.75, 3.4, .orange);
    blade(pen, root, aim, long * 0.45, 2, .sand);
}

pub const Bits = struct { ground: f64 = strip_ground, level: usize, size: f64 };

/// what a level throws off: clods and grass, splinters of light, tongues of flame
pub fn bits(pen: anytype, at: [2]f64, age: usize, seed: usize, how: Bits) void {
    switch (how.level) {
        1 => cyborg_ink.clods(pen, at, age, seed, .{
            .ground = how.ground,
            .n = 7,
            .up = 2 + how.size,
            .grass = true,
        }),
        2 => {
            scatter(pen, age, at, seed, .{
                .ground = how.ground,
                .count = 6,
                .spread = 2.8,
                .speed = 2.4 + how.size,
                .life = 20,
                .ramp = &splinters,
                .burning = splinters[1..],
            });
            steam(pen, at, age, seed);
        },
        else => for (0..6) |k| {
            const life = 16 - k;
            if (age >= life) continue;
            const way: Way = .{
                .angle = -0.35 - 2.4 * float(k) / 5,
                .speed = 1.6 + how.size * 0.8,
                .pull = 0.2,
                .ground = how.ground,
            };
            const long = (5 + 6 * noise(k, age / 2 + seed)) * (1 - float(age) / float(life));
            tongue(pen, way.at(at, float(age)), up - 0.3, long);
        },
    }
}

/// two flat jets to the sides
fn steam(pen: anytype, at: [2]f64, age: usize, seed: usize) void {
    if (age > 8) return;
    for ([2]f64{ -1, 1 }) |side| {
        const near = float(age) * 2.4;
        const root = [2]f64{ at[0] + side * (4 + near), at[1] - 3 - noise(seed, 3) * 3 };
        const aim = if (side < 0) left + 0.3 else -0.3;
        blade(pen, root, aim, 11 - float(age), 4 - float(age) * 0.4, .peach);
        blade(pen, root, aim, 6 - float(age) * 0.6, 2, .snow);
    }
}

test "debris: what fades fades as e does, a thrown thing comes to rest on its ground" {
    const t = std.testing;
    for (0..80) |step| {
        const x = float(step) / 5;
        try t.expectApproxEqAbs(@exp(-x), fading(x), 1e-7);
    }
    const way: Way = .{ .angle = -1, .speed = 3, .pull = 0.22, .ground = 200 };
    const lies = way.at(.{ 90, 180 }, 90);
    try t.expect(lies[1] >= 200 and lies[1] <= 204 and lies[0] > 90);
    try t.expectEqual(lies[1], way.at(.{ 90, 180 }, 200)[1]);
}
