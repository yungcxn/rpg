//! the vampire's Veinleash as drawn, through a pen as ink.zig's fx (frames of two ticks)

const std = @import("std");
const palette = @import("palette");
const vampire_ink = @import("ink.zig");
const trig = @import("engine:trig.zig");

const float = vampire_ink.float;
const noise = vampire_ink.noise;
const lerp = vampire_ink.lerp;

// x past its last whole `period`
fn past(x: f64, comptime period: f64) f64 {
    return x - period * @floor(x / period);
}

/// a swing drawn from the side laid on the screen for another facing: where a px along the way he
/// faces and a px down go
pub const Lay = struct {
    ahead: [2]f64 = .{ 1, 0 },
    down: [2]f64 = .{ 0, 1 },
    // the rope's shaded side, a px off it: under it, or beside one running up the screen
    shade: [2]f64 = .{ 0, 1 },

    pub const side: Lay = .{};

    pub fn at(lay: Lay, from: [2]f64, x: f64, y: f64) [2]f64 {
        return .{
            from[0] + lay.ahead[0] * x + lay.down[0] * y,
            from[1] + lay.ahead[1] * x + lay.down[1] * y,
        };
    }
};

pub const Rope = struct {
    angle: f64,
    length: f64,
    amp: f64,
    phase: f64,
    sag: f64,
    crack: bool = false,
};

/// a whip of blood out of the hand: `angle` its heading, a wave running out along it, the
/// slack sagging; a red rope lit pink on top, wine under it, the tip snow when it cracks
pub fn whip(pen: anytype, lay: Lay, hand: [2]f64, rope: Rope) void {
    const dir = [2]f64{ trig.cos(rope.angle), trig.sin(rope.angle) };
    const steps: usize = @intFromFloat(@round(rope.length * 1.6) + 2);
    var tip = hand;
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const wave = trig.sin(u * 7 - rope.phase) * rope.amp * (0.3 + u);
        const x = dir[0] * u * rope.length - dir[1] * wave;
        const y = dir[1] * u * rope.length + dir[0] * wave;
        const at = lay.at(hand, x, y);
        tip = .{ at[0], at[1] + rope.sag * u * u };
        pen.put(tip[0] + lay.shade[0], tip[1] + lay.shade[1], .wine);
        if (u < 0.55) pen.put(tip[0] - lay.shade[0], tip[1] - lay.shade[1], .red);
        pen.put(tip[0], tip[1], if (s % 6 == 3) .pink else .red);
    }
    pen.put(tip[0], tip[1], if (rope.crack) .snow else .pink);
    if (rope.crack) {
        pen.put(tip[0] + 1, tip[1], .peach);
        pen.put(tip[0], tip[1] - 1, .pink);
    }
}

/// the thin strands a higher level twines round the whip, half a wave behind it
pub fn strand(pen: anytype, lay: Lay, hand: [2]f64, rope: Rope, color: palette.Color) void {
    const dir = [2]f64{ trig.cos(rope.angle), trig.sin(rope.angle) };
    const steps: usize = @intFromFloat(@round(rope.length * 1.2) + 2);
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const wave = trig.sin(u * 13 - rope.phase * 1.3) * (rope.amp + 1.8) * trig.sin(u * 3);
        const x = dir[0] * u * rope.length - dir[1] * wave;
        const y = dir[1] * u * rope.length + dir[0] * wave;
        const at = lay.at(hand, x, y);
        pen.put(at[0], at[1] + rope.sag * u * u, color);
    }
}

/// the final lash's reach, px from the hand to the whip's tip
pub const lash_reach: f64 = 54;

const Swing = struct { angle: f64, length: f64 };

/// the whip's heading and length through one swing, `age` frames from its start (wind 0..3,
/// the sweep 4..5 cracking at 5, the follow 6..8)
pub fn swing_pose(age: usize, reach: f64) Swing {
    return switch (age) {
        0...3 => .{ .angle = -2.4 + float(age) * 0.05, .length = 18 + float(age) },
        4 => .{ .angle = -0.9, .length = reach * 0.8 },
        5 => .{ .angle = -0.05, .length = reach },
        else => .{ .angle = 0.3 + float(age - 6) * 0.12, .length = reach * 0.92 },
    };
}

/// the frame of a swing its whip cracks on
pub const crack_frame = 5;

/// the second lash, flat round the body from behind his whip side: the first lash's timing
pub fn across_pose(age: usize, reach: f64) Swing {
    return switch (age) {
        0...3 => .{ .angle = 2.8 - float(age) * 0.08, .length = 20 + float(age) },
        4 => .{ .angle = 1.2, .length = reach * 0.85 },
        5 => .{ .angle = 0.05, .length = reach },
        else => .{ .angle = -0.35 - float(age - 6) * 0.12, .length = reach * 0.92 },
    };
}

/// the sweep's smear: a thin crescent the whip's tip end cut, pink at its lead, red, then
/// wine at its tail (`to` the lead)
pub fn lash_smear(
    pen: anytype,
    lay: Lay,
    hand: [2]f64,
    from: f64,
    to: f64,
    length: f64,
    age: usize,
) void {
    if (age > 1) return;
    const step: f64 = if (to > from) 0.025 else -0.025;
    var a = from;
    while ((to - a) * step >= 0) : (a += step) {
        const lead = @abs(a - from) / @max(0.01, @abs(to - from));
        const thick = 1 + lead * 2;
        var r = length - thick;
        while (r <= length) : (r += 1) {
            const at = lay.at(hand, trig.cos(a) * r, trig.sin(a) * r * 0.7);
            if (age == 1 and !pen.kept(at[0], at[1], 0.5)) continue;
            const tail: palette.Color = if (lead > 0.35) .red else .wine;
            pen.put(at[0], at[1], if (lead > 0.8) .pink else tail);
        }
    }
}

/// a lash that cracked in the air at `tip`, `age` frames ago: a small star, a puff of blood, two
/// snow ticks flying off
pub fn air_crack(pen: anytype, tip: [2]f64, side: f64, ground: f64, age: usize) void {
    if (age < 3) vampire_ink.hit(pen, tip[0], tip[1], age, false);
    const thrown: f64 = if (side < 0) -std.math.pi + 1.6 else -1.6;
    if (age < 16) vampire_ink.spray(pen, tip[0], tip[1], ground, age, 61, 7, thrown, 1.1);
}

pub fn crack_ticks(pen: anytype, tip: [2]f64, side: f64, age: usize) void {
    if (age >= 5) return;
    var d: f64 = 0;
    while (d < 4) : (d += 1) {
        pen.put(tip[0] + side * (3 + d), tip[1] - 3 - d, .snow);
        pen.put(tip[0] + side * (3 + d), tip[1] + 3 + d, .snow);
    }
}

/// a whip that hit nothing coils back into the hand, `age` frames past its crack (1..8)
pub fn recoil(pen: anytype, lay: Lay, hand: [2]f64, reach: f64, age: usize, t: usize) void {
    if (age < 1 or age >= 9) return;
    const back = vampire_ink.ease_in(float(age - 1) / 8);
    whip(pen, lay, hand, .{
        .angle = 0.2 + back * 0.9,
        .length = reach * (1 - back) + 2,
        .amp = 3 * (1 - back),
        .phase = float(t) * 1.8,
        .sag = 5 * (1 - back),
    });
}

pub const Look = struct {
    sag: f64 = 0,
    // the share grown from the mob end, the writhe while it settles out of the lash
    grown: f64 = 1,
    wave: f64 = 0,
    // the fixed scatter of its capillaries, the phase of its falling drop
    seed: usize = 0,
    drip: usize = 0,
    // its shaded side (Lay.shade)
    shade: [2]f64 = .{ 0, 1 },
    // the bulges' way from the mob to the hand (each a third of it ahead of the last), null: it
    // pumps nothing
    flow: ?f64 = null,
};

/// the look of a vein the mockups drew between two points at frame `t`
pub fn drawn_look(from: [2]f64, sag: f64, t: usize, grown: f64, wave: f64) Look {
    return .{
        .sag = sag,
        .grown = grown,
        .wave = wave,
        .seed = @intFromFloat(@abs(from[0] * 3 + from[1])),
        .drip = @intFromFloat(@abs(from[0])),
        .flow = float(t) * 0.07,
    };
}

/// a vein of blood from a mob to the hand (`from` the mob end): a thick red cord, wine under
/// it, sagging; bulges pump along it toward the hand (`blood`: a pen of what the mob bleeds), drops
/// bead at its low point and fall, capillaries fan through the mob
pub fn cord(pen: anytype, blood: anytype, from: [2]f64, to: [2]f64, t: usize, look: Look) void {
    const grown = look.grown;
    if (grown <= 0) return;
    const len = @max(0.001, trig.hypot(to[0] - from[0], to[1] - from[1]));
    const steps: usize = @intFromFloat(@round(len * 1.5) + 2);
    const nx = -(to[1] - from[1]) / len;
    const ny = (to[0] - from[0]) / len;
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        if (u > grown) break;
        const writhe = trig.sin(u * 9 - float(t) * 1.3) * look.wave * (1 - u * 0.5);
        const x = lerp(from[0], to[0], u) + nx * writhe;
        const y = lerp(from[1], to[1], u) + trig.sin(u * std.math.pi) * look.sag + ny * writhe;
        pen.put(x + look.shade[0], y + look.shade[1], .wine);
        pen.put(x, y, .red);
        if (s % 5 == 2) pen.put(x - look.shade[0], y - look.shade[1], .wine);
    }
    if (look.flow) |flow| for (0..3) |k| {
        const pulse = @mod(flow + float(k) / 3, 1.0);
        if (pulse > grown) continue;
        const x = lerp(from[0], to[0], pulse);
        const y = lerp(from[1], to[1], pulse) + trig.sin(pulse * std.math.pi) * look.sag;
        vampire_ink.disc(blood, x, y, 1.3, .red, 1);
        blood.put(x, y, .pink);
        blood.put(x, y - 1, .snow);
    };
    if (look.flow != null and grown >= 1 and look.sag > 1.5) {
        const x = lerp(from[0], to[0], 0.5);
        const low = lerp(from[1], to[1], 0.5) + look.sag;
        const fall = (t * 2 + look.drip) % 16;
        if (fall < 9) {
            const y = low + 2 + float(fall * fall) * 0.25;
            blood.put(x, y, .red);
            blood.put(x, y - 1, .wine);
        }
    }
    const spread = @min(1, grown * 1.5);
    for (0..capillaries) |k| {
        const a = float(k) * (std.math.tau / float(capillaries)) + noise(k, look.seed) * 0.8;
        const reach = (4 + noise(k + 4, look.seed) * 4) * spread;
        const out = [2]f64{ trig.cos(a), trig.sin(a) };
        var d: f64 = 1;
        while (d <= reach) : (d += 1) {
            const bend = trig.sin(d * 0.9 + float(k)) * 0.6;
            pen.put(
                from[0] - out[0] * d + bend,
                from[1] - out[1] * d * 0.6,
                if (d < 3) .red else .wine,
            );
        }
        const lit = (t / 2 + k) % 4 == 0 and reach > 2;
        if (lit) pen.put(from[0] - out[0] * 3, from[1] - out[1] * 1.8, .pink);
    }
}

const capillaries = 6;

/// the heart the vein sits in, at the mob's middle: `beat` 0..1 the way from one beat to the next
/// (it swells, falls back, swells a little again), null: still; his own red, as the cord
/// (only what it pumps is the mob's)
pub fn heart(pen: anytype, at: [2]f64, beat: ?f64) void {
    const swell = if (beat) |phase| swell_at(phase) else 0;
    const r = 1.2 + swell * 1.1;
    vampire_ink.disc(pen, at[0], at[1], r + 1.1, .wine, 1);
    vampire_ink.disc(pen, at[0], at[1], r, .red, 1);
    vampire_ink.disc(pen, at[0] - 0.5, at[1] - 0.5, r * 0.45, .pink, 1);
    if (swell > 0.4) pen.put(at[0] - 1, at[1] - 1, .snow);
    const phase = beat orelse return;
    if (phase >= ring_out) return;
    const out = phase / ring_out;
    vampire_ink.loop(pen, at[0], at[1], 3 + out * 6, 2.5 + out * 5, .red, 3, phase);
}

// the share of a beat its ring runs out over the body
const ring_out = 0.3;

fn swell_at(phase: f64) f64 {
    if (phase < 0.2) return 1 - phase / 0.2;
    if (phase < 0.45) return 0.6 * (1 - (phase - 0.2) / 0.25);
    return 0;
}

/// the shaded side of a rope between two points
pub fn shade_of(from: [2]f64, to: [2]f64) [2]f64 {
    const steep = @abs(to[1] - from[1]) > @abs(to[0] - from[0]);
    return if (steep) .{ 1, 0 } else .{ 0, 1 };
}

/// how far a vein `age` frames out of its lash has calmed: it writhes, then hangs
pub fn calm_at(age: usize) f64 {
    return @min(1, float(age -| 1) / 5);
}
pub const writhe_most: f64 = 4;

/// a lash's crack on a mob: a snow star, a crescent splash of blood flung up both sides and a
/// spray thrown off (`blood`: a pen of what the mob bleeds)
pub fn crack(
    pen: anytype,
    blood: anytype,
    x: f64,
    y: f64,
    gy: f64,
    age: usize,
    seed: usize,
) void {
    vampire_ink.hit(pen, x, y, age, true);
    if (age < 5) {
        const r = 3 + float(age) * 2.4;
        var a: f64 = -2.6;
        while (a <= -0.5) : (a += 0.18) {
            const color: palette.Color = switch (age) {
                0, 1 => .pink,
                2, 3 => .red,
                else => .wine,
            };
            const out = [2]f64{ trig.cos(a), trig.sin(a) };
            blood.put(x + out[0] * r, y + out[1] * r * 0.8, color);
            blood.put(x - out[0] * r * 0.6, y + out[1] * r * 0.5 + 1, .red);
        }
    }
    vampire_ink.spray(blood, x, y, gy, age, seed, 7, -1.2, 1.7);
}

/// clods falling off a mob hauled `rise` frames ago, its feet at (x, feet)
pub fn clods(pen: anytype, x: f64, feet: f64, rise: usize) void {
    for (0..4) |k| pen.put(
        x - 4 + float(k) * 3,
        feet + 3 + past(float(rise) + float(k) * 2, 6),
        if (k % 2 == 0) .sand else .lime,
    );
}

/// the air torn over a mob slammed down, its feet at (x, feet)
pub fn streaks(pen: anytype, x: f64, feet: f64) void {
    for (0..5) |k| {
        const left = x - 9 + float(k) * 4;
        var d: f64 = 0;
        while (d < 10 + float(k % 2) * 6) : (d += 1) pen.put(
            left,
            feet - 14 - d - float(k % 3) * 2,
            if (k % 2 == 0) .snow else .sky,
        );
    }
}

fn ray(pen: anytype, x: f64, y: f64, angle: f64, len: f64, colors: []const palette.Color) void {
    var d: f64 = 0;
    while (d <= len) : (d += 0.5) {
        const share = d / (len + 0.01) * float(colors.len);
        const at: usize = @min(colors.len - 1, @as(usize, @intFromFloat(share)));
        pen.put(x + trig.cos(angle) * d, y + trig.sin(angle) * d, colors[at]);
    }
}

/// the slam (the user 2026-12-20: "more dramatic"): a white flash, a shock ring of dust, clods
/// and blood thrown up and out, a gout from the mob (`blood`: a pen of what it bleeds)
pub fn slam_burst(
    pen: anytype,
    blood: anytype,
    x: f64,
    gy: f64,
    age: usize,
    seed: usize,
) void {
    vampire_ink.dust(pen, x, gy, age, 24);
    if (age < 3) vampire_ink.hit(pen, x - 2, gy - 6, age, true);
    if (age < 2) star(pen, x, gy - 4, 14, 6, &.{ .snow, .peach, .pink });
    if (age < 6) vampire_ink.loop(
        pen,
        x,
        gy + 1,
        6 + float(age) * 6,
        1.5 + float(age) * 1.3,
        if (age < 2) palette.Color.snow else .sand,
        if (age < 2) 0 else 2,
        0,
    );
    if (age < 18) vampire_ink.spray(blood, x, gy - 6, gy, age, seed, 20, -1.57, 2.8);
    if (age < 14) vampire_ink.spray(blood, x - 3, gy - 2, gy, age, seed + 3, 8, -2.6, 2.2);
    if (age < 14) vampire_ink.spray(blood, x + 3, gy - 2, gy, age, seed + 5, 8, -0.5, 2.2);
    if (age < 12) vampire_ink.gout(blood, x - 4, gy - 8, gy, age, 4, 1.6);
    if (age < 12) for (0..6) |k| {
        const side: f64 = if (k % 2 == 0) -1 else 1;
        const v = 1.2 + noise(k, seed) * 1.4;
        const a = float(age);
        const cx = x + side * v * a * 1.3;
        const cy = gy - 2 - v * a * 1.6 + 0.3 * a * a;
        if (cy > gy) continue;
        pen.put(cx, cy, if (k % 3 == 0) .ink else .rust);
        pen.put(cx + 1, cy, .rust);
    };
}

fn star(
    pen: anytype,
    x: f64,
    y: f64,
    w: f64,
    h: f64,
    colors: []const palette.Color,
) void {
    ray(pen, x, y, 0, w, colors);
    ray(pen, x, y, std.math.pi, w, colors);
    ray(pen, x, y, std.math.pi / 2.0, h, colors);
    ray(pen, x, y, -std.math.pi / 2.0, h, colors);
}

/// the print a slammed mob leaves (the user 2026-12-20: "a print in the ground full of blood"):
/// a crater pressed in the shape of the body, its rim cracked, filled with blood that welled up
/// and splashed out in rays along the ground; it stays, drying from red to wine
pub fn blood_print(pen: anytype, x: f64, gy: f64, age: usize, seed: usize) void {
    const open = @min(1, float(age) / 3);
    const fill = @min(1, float(age) / 10);
    const dry = @min(1, float(age -| 20) / 30);
    const rx = 13 * open;
    const ry = 3.2 * open;
    // the scatter counts from the print's own corner
    var row = @floor(gy - ry);
    while (row <= gy + ry + 1) : (row += 1) {
        var column = @floor(x - rx - 1);
        while (column <= x + rx + 1) : (column += 1) {
            const dx = (column - x) / @max(rx, 0.1);
            const dy = (row - gy - 0.5) / @max(ry, 0.1);
            const d = dx * dx + dy * dy;
            if (d > 1.15) continue;
            if (d > 0.75) {
                pen.put(column, row, if (dy < 0) .ink else .wine);
                continue;
            }
            const spot = noise(@intFromFloat(@abs(column + 300)), @intFromFloat(@abs(row + 300)));
            const legs = @abs(past(column - x + 1, 5)) < 1 and @abs(dy) < 0.6;
            const fresh: palette.Color = if (d < 0.2 and age < 30) .pink else .red;
            const pool: palette.Color = if (dry > 0.5) .wine else fresh;
            pen.put(column, row, if (spot >= fill or legs) .ink else pool);
        }
    }
    for (0..7) |k| {
        const a = std.math.pi * (float(k) / 6) + (noise(k, seed) - 0.5) * 0.3;
        const len = (8 + noise(k + 3, seed) * 10) * @min(1, float(age) / 4);
        const out = [2]f64{ trig.cos(a), trig.sin(a) };
        var d: f64 = rx * 0.8;
        while (d < rx * 0.8 + len) : (d += 1) {
            const at = [2]f64{ x + out[0] * d, gy + 1 + out[1] * d * 0.22 };
            const thin = (d - rx * 0.8) / len;
            if (!pen.kept(at[0], at[1], 1.1 - thin)) continue;
            pen.put(at[0], at[1], if (dry <= 0.5 and thin < 0.4) .red else .wine);
        }
        if (age < 12) {
            const crack_len = 4 + noise(k, seed + 9) * 4;
            const way = [2]f64{ trig.cos(a + 0.5), trig.sin(a + 0.5) };
            var e: f64 = 0;
            while (e < crack_len) : (e += 1) {
                pen.put(x + way[0] * (rx + e), gy - 1 + way[1] * (ry + e * 0.3), .ink);
            }
        }
    }
}

/// a hauled vein's thrum at frame `t`: his feet braced it shakes harder
pub fn thrum_at(t: usize, braced: bool) f64 {
    return trig.sin(float(t) * 2.2) * @as(f64, if (braced) 1.3 else 0.7);
}

/// a braced vein glowing hotter till it rips (`glow` 0..1), its thrum `sag`
pub fn taut_glow(pen: anytype, hand: [2]f64, chest: [2]f64, sag: f64, glow: f64) void {
    const len = trig.hypot(chest[0] - hand[0], chest[1] - hand[1]);
    var d: f64 = 3;
    while (d < len - 3) : (d += 1) {
        const u = d / len;
        const x = lerp(hand[0], chest[0], u);
        const y = lerp(hand[1], chest[1], u) + sag * trig.sin(u * std.math.pi);
        if (pen.kept(x, y - 1, glow * 0.8)) pen.put(x, y - 1, .pink);
        if (pen.kept(x + 1, y + 2, glow * 0.5)) pen.put(x, y + 2, .red);
    }
}

/// blood already squeezed out where the braced vein sits (`side` away from him)
pub fn root_beads(blood: anytype, chest: [2]f64, side: f64, t: usize) void {
    for (0..3) |k| {
        const life = float((t + k * 3) % 7);
        blood.put(
            chest[0] + side * (2 + life),
            chest[1] - 3 + float(k) * 2 - life * 0.6,
            .red,
        );
    }
}

/// his strain: sweat off the face, sand scraped off behind the feet (`side` the way he faces)
pub fn strain(pen: anytype, face: [2]f64, feet: [2]f64, side: f64, t: usize) void {
    if ((t / 3) % 2 == 0) {
        pen.put(face[0] - side * 3, face[1] - 4, .snow);
        pen.put(face[0] - side * 4, face[1] - 6, .sky);
        pen.put(face[0] + side * 3, face[1] - 5, .snow);
    }
    if (t % 3 == 0) {
        pen.put(feet[0] - side * (5 + float(t % 5)), feet[1], .sand);
        pen.put(feet[0] - side * (7 + float(t % 4)), feet[1] - 1, .sand);
    }
}

/// the vein torn out at `chest` whipping back to the hand, `age` frames after the rip (0..9)
pub fn torn(pen: anytype, hand: [2]f64, chest: [2]f64, side: f64, age: usize, t: usize) void {
    if (age >= 10) return;
    const back = vampire_ink.ease_out(float(age) / 8);
    const end = [2]f64{
        lerp(chest[0], hand[0] + side * 8, back),
        lerp(chest[1], hand[1] - 6, back) + trig.sin(float(age)) * 4,
    };
    whip(pen, .{ .shade = shade_of(hand, chest) }, hand, .{
        .angle = trig.atan2(end[1] - hand[1], end[0] - hand[0]),
        .length = trig.hypot(end[0] - hand[0], end[1] - hand[1]),
        .amp = 3 * (1 - back),
        .phase = float(t) * 2,
        .sag = 2,
    });
}

/// the hole it leaves: a star, a spray out behind the mob, a gout, then the wound dripping
pub fn rip(
    pen: anytype,
    blood: anytype,
    at: [2]f64,
    side: f64,
    ground: f64,
    age: usize,
    t: usize,
) void {
    if (age < 3) vampire_ink.hit(pen, at[0], at[1], age, true);
    const thrown: f64 = if (side < 0) -std.math.pi + 0.4 else -0.4;
    if (age < 18) vampire_ink.spray(blood, at[0], at[1], ground, age, 91, 16, thrown, 2.6);
    if (age < 12) vampire_ink.gout(blood, at[0] + side, at[1] + 1, ground, age, 6, 1.6);
    if (age > 2) vampire_ink.wound(blood, at[0], at[1] + 2, ground, t, 9);
}

pub const Half = enum { back, front, whole };

/// the whip as a loop seen from the side: an ellipse of red rope, lit pink, a snow glint
/// racing round it; drawn by halves so the vampire stands inside it
pub fn ring(
    pen: anytype,
    x: f64,
    y: f64,
    rx: f64,
    ry: f64,
    t: usize,
    half: Half,
) void {
    if (rx < 1) return;
    const steps: usize = @intFromFloat(@round(rx * 6) + 12);
    const glint = past(float(t) * 0.9, std.math.tau);
    for (0..steps) |s| {
        const a = float(s) / float(steps) * std.math.tau;
        const down = trig.sin(a);
        switch (half) {
            .back => if (down > 0) continue,
            .front => if (down <= 0) continue,
            .whole => {},
        }
        const px = x + trig.cos(a) * rx;
        const py = y + down * ry;
        pen.put(px, py + 1, .wine);
        const rope: palette.Color = if (s % 7 == 0) .pink else .red;
        pen.put(px, py, if (@abs(a - glint) < 0.25) .snow else rope);
    }
}

/// the crimson reel's loop overhead at `charge` (0..1): it widens, a second strand past half,
/// drops drawn in from all round
pub fn lasso(pen: anytype, hand: [2]f64, charge: f64, t: usize) void {
    const r = loop_px(charge);
    ring(pen, hand[0] - 2, hand[1] - 3, r, 2.5 + charge, t, .whole);
    if (charge > 0.5) ring(pen, hand[0] - 2, hand[1] - 4, r - 2, 2 + charge, t + 3, .front);
    for (0..@as(usize, @intFromFloat(4 + charge * 8))) |k| {
        const life = (t + k * 3) % 8;
        const a = noise(k, (t + k * 3) / 8) * std.math.tau;
        const d = 26 * (1 - float(life) / 8) + 2;
        pen.put(
            hand[0] - 2 + trig.cos(a) * d,
            hand[1] - 3 + trig.sin(a) * d * 0.5,
            if (k % 3 == 0) .pink else .red,
        );
    }
}

/// blood rising off his feet while the loop turns
pub fn rising(pen: anytype, feet: [2]f64, t: usize) void {
    for (0..3) |k| {
        const rise = float((t + k * 4) % 10);
        pen.put(feet[0] - 4 + float(k) * 4, feet[1] - rise * 0.8, if (rise < 5) .wine else .red);
    }
}

fn loop_px(charge: f64) f64 {
    return 6 + charge * 12;
}

/// a stage of the charge reached `age` frames ago: a ring bursting off the loop, a star
pub fn full_flash(pen: anytype, hand: [2]f64, age: usize) void {
    if (age >= 5) return;
    vampire_ink.loop(
        pen,
        hand[0] - 2,
        hand[1] - 3,
        8 + float(age) * 5,
        4 + float(age) * 2.5,
        if (age < 2) palette.Color.snow else .pink,
        if (age < 2) 0 else 3,
        0,
    );
    if (age < 3) vampire_ink.hit(pen, hand[0] - 2, hand[1] - 4, age, true);
}

/// let go too early: the loop slows, sags and coils back into the hand, `age` frames on (0..11)
pub fn slack(
    pen: anytype,
    hand: [2]f64,
    ground: f64,
    charge: f64,
    age: usize,
    t: usize,
) void {
    if (age >= 12) return;
    const sag = vampire_ink.ease_in(float(age) / 12);
    const r = loop_px(charge) * (1 - sag);
    ring(pen, hand[0] - 2, hand[1] - 3 + sag * 8, r, 2 * (1 - sag) + 0.5, t, .whole);
    if (age < 8) vampire_ink.spray(pen, hand[0], hand[1], ground, age, 7, 4, 1.4, 0.6);
}

/// a vein broken `age` frames ago: the hand's half whips back, the mob's falls limp, the break
/// spits drops; `limp` (it dried or its mob fell): both halves only drop
pub fn snapped(
    pen: anytype,
    blood: anytype,
    chest: [2]f64,
    hand: [2]f64,
    ground: f64,
    age: usize,
    t: usize,
    limp: bool,
) void {
    if (age >= snap_frames) return;
    const u = vampire_ink.ease_out(float(age) / snap_frames);
    const middle = [2]f64{ lerp(chest[0], hand[0], 0.5), lerp(chest[1], hand[1], 0.5) };
    const drop = float(age * age) * 0.12;
    const own = [2]f64{ lerp(middle[0], hand[0], u), lerp(middle[1], hand[1], u) + drop * 0.5 };
    const far = [2]f64{ lerp(middle[0], chest[0], u), @min(ground, middle[1] + drop) };
    const wave: f64 = if (limp) 1 else 4 * (1 - u);
    broken(pen, hand, own, wave, t, limp);
    broken(pen, chest, far, wave * 0.6, t + 5, limp);
    if (!limp and age < 3) vampire_ink.hit(pen, middle[0], middle[1], age, false);
    const speed: f64 = if (limp) 0.5 else 1.5;
    vampire_ink.spray(blood, middle[0], middle[1], ground, age, 23, 6, -1.57, speed);
}

const snap_frames = 9;

// half a broken vein between its end and the break, more of it gone the shorter it gets
fn broken(pen: anytype, end: [2]f64, at: [2]f64, wave: f64, t: usize, limp: bool) void {
    const len = trig.hypot(at[0] - end[0], at[1] - end[1]);
    if (len < 1) return;
    const nx = -(at[1] - end[1]) / len;
    const ny = (at[0] - end[0]) / len;
    const steps: usize = @intFromFloat(@round(len * 1.5) + 1);
    const shade = shade_of(end, at);
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const writhe = trig.sin(u * 8 - float(t) * 1.6) * wave * u;
        const x = lerp(end[0], at[0], u) + nx * writhe;
        const y = lerp(end[1], at[1], u) + ny * writhe;
        if (limp and !pen.kept(x, y, 0.6)) continue;
        pen.put(x + shade[0], y + shade[1], .wine);
        pen.put(x, y, if (limp) .wine else .red);
    }
}
