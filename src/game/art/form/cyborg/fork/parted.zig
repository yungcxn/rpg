//! what the tone takes apart: a foe in its parts, a plate off a big one

const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const overtone = @import("overtone.zig");
const std = @import("std");

const float = cyborg_ink.float;
const since = cyborg_ink.since;
const Color = palette.Color;
const part = overtone.part;
const torn = overtone.torn;

fn cell(at: f64) f64 {
    return @floor(at + 0.5);
}

/// one bent plate off a big one's shell: flung turning, it bounces once and stays where it fell
pub fn plate(on: anytype, from: [2]f64, age: usize, out: f64, ground: f64) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const air = 22;
    const now = float(age);
    const bounce = part(age, air, air + 10);
    const lies = age >= air + 10;
    const high = if (age < air)
        (ground - from[1]) * (1 - now / air) + 96 * (now / air) * (1 - now / air)
    else
        20 * bounce * (1 - bounce);
    const at = [2]f64{
        from[0] + out * @min(1, now / air) + out * 0.2 * bounce,
        ground - 1 - high,
    };
    const turn: f64 = if (lies) 0 else now * 31;
    const a = std.math.degreesToRadians(turn);
    for ([_]bool{ true, false }) |edge| {
        var dy: f64 = -7;
        while (dy <= 7) : (dy += 1) {
            var dx: f64 = -7;
            while (dx <= 7) : (dx += 1) {
                const u = dx * trig.cos(a) + dy * trig.sin(a);
                const v = -dx * trig.sin(a) + dy * trig.cos(a) - u * u / 16 + 1;
                const grow: f64 = if (edge) 1.2 else 0;
                if (@abs(u) > 4.6 + grow or @abs(v) > 1.6 + grow) continue;
                const under: Color = if (v < 0.8) .orange else .rust;
                const tone: Color = if (v < -0.4) .sand else under;
                pen.put(cell(at[0]) + dx, cell(at[1]) + dy, if (edge) .ink else tone);
            }
        }
    }
}

const seeds = [_][2]f64{
    .{ -9, -13 }, .{ -8, -7 }, .{ -1, -11 }, .{ 5, -10 },
    .{ -2, -5 },  .{ 5, -5 },  .{ -6, -1 },  .{ 9, -2 },
};

// the crystals that grow out of its heart: which way, how far
const growth = [_][2]f64{ .{ -152, 6 }, .{ -28, 5 }, .{ -76, 9 }, .{ -112, 6 }, .{ -48, 8 } };

/// how far its parts stand off each other
pub fn opening(age: usize) f64 {
    return ease.out(.quart, @min(1, float(age + 1) / 7));
}

/// a crab taken apart like a drawing of a machine: every part hangs humming in its place for
/// `hang` frames, then drops, or is batted at `at`, arriving one after another. 1: the parts alone;
/// 2: they hang on blue strings; 3: crystals grow out of its heart, drive them apart and shatter
pub const Apart = struct { level: usize, hang: usize, at: ?[2]f64 = null };

/// `source.at(x, y)` is the foe's own px, 0, 0 its middle on the ground; its shade is the caller's
pub fn apart(pen: anytype, source: anytype, foot: [2]f64, age: usize, how: Apart) void {
    const x0, const ground = foot;
    const hang = how.hang;
    const at = how.at;
    const voice = overtone.voices[how.level - 1];
    const heart = [2]f64{ x0, ground - 11 };
    const open = opening(age);
    // its own px are a body's, white hot in the first frame
    const body = cyborg_ink.in_light(pen, if (age < 1) &.{.snow} else &.{});
    if (how.level == 3 and age < hang) for (growth, 0..) |spike, k| {
        const long = spike[1] * ease.out(.cubic, part(age, k / 2, k / 2 + 5));
        const middle = cyborg_ink.polar(heart, spike[0], long * 0.9);
        if (long > 1) overtone.crystal(pen, middle, spike[0], long, .{
            .slim = if (age + 2 >= hang) 0.4 else 0.27,
            .cold = k == 2,
        });
    };
    if (how.level == 3) if (since(age, hang)) |shattered| {
        overtone.chips(
            pen,
            heart,
            shattered,
            5,
            .{ .n = 7, .fan = 88, .speed = 3, .level = 3, .ground = ground },
        );
    };
    for (seeds, 0..) |seed, k| {
        const down = float(age -| (hang + k % 3));
        const hum: f64 = if (age < hang) (if ((age + k) % 2 == 0) 0.6 else -0.6) else 0;
        var base = [2]f64{
            x0 + seed[0] * (1 + open * 0.95),
            ground - 9 + (seed[1] + 7) * (1 + open * 1.5) - open * 5,
        };
        const lowest = ground + 1 + float(k % 3);
        var y0 = base[1] + down * down * 0.22;
        if (y0 > lowest - 2) y0 = lowest - 2 - @abs(trig.sin(down * 0.55)) * 5 * @max(
            0,
            1 - down / 14,
        );
        var gone = (down - 14) / 10;
        if (at) |target| if (age >= hang) {
            const flown = float(age - hang) / (4 + float(k) * 0.7);
            if (flown > 1) continue;
            const from = base;
            base = cyborg_ink.mix(from, target, flown);
            y0 = base[1];
            gone = 0;
            for ([_]f64{ -1, 1 }) |off| cyborg_ink.line(
                pen,
                cyborg_ink.mix(from, target, flown * 0.4)[0],
                cyborg_ink.mix(from, target, flown * 0.4)[1] + off,
                base[0],
                base[1] + off,
                &.{if (off < 0) voice.light else voice.rim},
            );
        };
        for (&owner, 0..) |*line, row| for (line, 0..) |own, column| {
            if (own != k) continue;
            const x = float(column) - box_w / 2;
            const y = float(row) - box_up;
            const index = source.at(@intFromFloat(x), @intFromFloat(y));
            if (index == 0 or torn(x + 88, y + overtone.strip_ground, 2, gone)) continue;
            const color: Color = @fromBackingInt(@intCast(index));
            const px = cell(base[0] + hum) + x - seed[0];
            const py = cell(y0) + y - seed[1];
            const shown = if (age < 1 and color != .ink) .snow else color;
            body.put(px, @min(py, lowest + 2), shown);
        };
        if (how.level == 2 and age < hang and age > 4) thread(pen, heart, base, age + k * 2);
    }
    if (at == null) if (since(age, hang + 6)) |landed| for ([_]f64{ -9, 0, 9 }, 0..) |off, k| {
        cyborg_ink.puff(pen, x0 + off, ground, 3, landed, 16, k, ground + 1);
    };
    if (how.level == 1) overtone.chips(pen, heart, age, 8, .{
        .n = 7,
        .fan = 80,
        .speed = 3.4,
        .level = 1,
        .ground = ground,
    });
}

fn thread(pen: anytype, a: [2]f64, b: [2]f64, t: usize) void {
    const far = trig.hypot(b[0] - a[0], b[1] - a[1]);
    var d: f64 = 3;
    while (d < far - 2) : (d += 0.5) {
        const p = cyborg_ink.mix(a, b, d / far);
        const off = trig.sin(d / far * std.math.pi * 2) * trig.cos(float(t) * 1.3) * 1.4;
        const lit = cyborg_ink.wrap(d - float(t) * 1.5, 9) < 2.5;
        const x = p[0] - (b[1] - a[1]) / far * off;
        pen.put(x, p[1] + (b[0] - a[0]) / far * off, if (lit) .snow else .sky);
    }
}

const box_w = 32;
const box_up = 24;
const box_h = 26;

// which part each px of a foe belongs to
const owner: [box_h][box_w]u8 = blk: {
    @setEvalBranchQuota(200_000);
    var out: [box_h][box_w]u8 = undefined;
    for (&out, 0..) |*line, row| for (line, 0..) |*own, column| {
        own.* = nearest(@as(f64, column) - box_w / 2, @as(f64, row) - box_up);
    };
    break :blk out;
};

fn nearest(x: f64, y: f64) u8 {
    var best: u8 = 0;
    var least: f64 = 1000000;
    for (seeds, 0..) |seed, k| {
        const across = x - seed[0];
        const down = y - seed[1];
        const d = across * across + down * down;
        if (d < least) {
            least = d;
            best = k;
        }
    }
    return best;
}
