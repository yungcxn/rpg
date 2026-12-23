//! the vampire's drawn fx, one source for the mockups (px page set_*) and the game's view

// every fn draws through `pen`: put(x, y, palette.Color) at a point rounded half even, and
// kept(x, y, share): the 4x4 dither keeping that share there; the strips' frames are two ticks

const std = @import("std");
const trig = @import("engine:trig.zig");

pub fn float(n: usize) f64 {
    return @floatFromInt(n);
}

/// a to b by t, t held to 0..1
pub fn lerp(a: f64, b: f64, t: f64) f64 {
    return a + (b - a) * std.math.clamp(t, 0, 1);
}

pub fn ease_out(t: f64) f64 {
    const u = 1 - std.math.clamp(t, 0, 1);
    return 1 - u * u * u;
}

pub fn ease_in_out(t: f64) f64 {
    const u = std.math.clamp(t, 0, 1);
    return u * u * (3 - 2 * u);
}

pub fn ease_in(t: f64) f64 {
    const u = std.math.clamp(t, 0, 1);
    return u * u;
}

/// frames since `start`, null before it
pub fn since(t: usize, start: usize) ?usize {
    return if (t >= start) t - start else null;
}

/// a fixed hash of two counters in 0..1 (the strips' scatter)
pub fn noise(a: usize, b: usize) f64 {
    var h: u32 = @truncate(a *% 2654435761 +% b *% 40503 +% 12345);
    h ^= h >> 13;
    h *%= 0x5bd1e995;
    h ^= h >> 15;
    return float(h & 0xffff) / 65536.0;
}

/// a hit: a short white star with a pink rim
pub fn hit(pen: anytype, x: f64, y: f64, age: usize, big: bool) void {
    if (age > 2) return;
    const arm: f64 = if (big) 4 else 2.5;
    const grow: f64 = if (age == 0) 1.0 else 1.4;
    const reach = arm * grow;
    var d: f64 = 1;
    while (d <= reach) : (d += 1) {
        for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |o| {
            const rim = d > reach - 1 or age != 0;
            pen.put(x + o[0] * d, y + o[1] * d, if (rim) .pink else .snow);
        }
    }
    if (big and age == 0) for ([4][2]f64{ .{ 1, 1 }, .{ -1, 1 }, .{ 1, -1 }, .{ -1, -1 } }) |o| {
        pen.put(x + o[0] * 2, y + o[1] * 2, .snow);
    };
    pen.put(x, y, .snow);
}

/// a drop of blood in flight: a round head with a lit side and a tapering trail
pub fn drop(pen: anytype, x: f64, y: f64, dx: f64, dy: f64) void {
    const len = @max(0.001, trig.hypot(dx, dy));
    const ux = dx / len;
    const uy = dy / len;
    pen.put(x - ux * 4, y - uy * 4, .wine);
    pen.put(x - ux * 3, y - uy * 3, .wine);
    pen.put(x - ux * 2, y - uy * 2, .red);
    pen.put(x - ux, y - uy, .red);
    pen.put(x, y, .red);
    pen.put(x + 1, y, .red);
    pen.put(x, y + 1, .wine);
    pen.put(x + 1, y + 1, .red);
    pen.put(x, y - 1, .pink);
}

/// blood thrown in a fan from (x, y) along `dir` (radians, y down), falling under gravity and
/// lying where it lands: fresh red, then dried wine
pub fn spray(
    pen: anytype,
    x: f64,
    y: f64,
    gy: f64,
    age: usize,
    seed: usize,
    count: usize,
    dir: f64,
    speed: f64,
) void {
    const gravity = 0.24;
    const t = float(age);
    for (0..count) |k| {
        const a = dir + (noise(k, seed) - 0.5) * 1.3;
        const v = speed * (0.45 + noise(k + 17, seed));
        const vx = trig.cos(a) * v;
        const vy = trig.sin(a) * v;
        const floor = gy + noise(k + 5, seed) * 3 - 1;
        const land = (-vy + @sqrt(vy * vy + 2 * gravity * @max(0, floor - y))) / gravity;
        if (t >= land) {
            const fresh = t - land < 12;
            const lx = x + vx * land;
            pen.put(lx, floor, if (fresh) .red else .wine);
            pen.put(lx + 1, floor, .wine);
            if (k % 3 == 0) pen.put(lx - 1, floor, if (fresh) .red else .wine);
            continue;
        }
        const px = x + vx * t;
        const py = y + vy * t + 0.5 * gravity * t * t;
        const fall = vy + gravity * t;
        const len = @max(0.001, trig.hypot(vx, fall));
        const ux = vx / len;
        const uy = fall / len;
        if (k % 3 == 0) {
            drop(pen, px, py, vx, fall);
            continue;
        }
        pen.put(px, py, .red);
        pen.put(px + 1, py, .red);
        pen.put(px, py - 1, .pink);
        pen.put(px - ux * 1.5, py - uy * 1.5, .wine);
    }
}

/// blood on the ground: a flat splat that dries from red to wine
pub fn splat(pen: anytype, x: f64, y: f64, size: f64, age: usize) void {
    const fresh = age < 12;
    const n: usize = @intFromFloat(@round(3 + size * 3));
    for (0..n) |k| {
        const a = noise(k, @intFromFloat(@round(x * 7 + y))) * std.math.tau;
        const r = noise(k + 9, @intFromFloat(@round(x))) * size;
        pen.put(
            x + trig.cos(a) * r * 1.6,
            y + trig.sin(a) * r * 0.6,
            if (fresh and k % 3 == 0) .red else .wine,
        );
    }
    pen.put(x, y, if (fresh) .red else .wine);
}

/// a gout of blood from a wound: drops thrown up and out, falling back to the ground
pub fn gout(pen: anytype, x: f64, y: f64, gy: f64, age: usize, seed: usize, power: f64) void {
    for (0..9) |k| {
        const spread = (noise(k, seed) - 0.5) * 1.6;
        const up = 1.2 + noise(k + 3, seed) * 1.4 * power;
        const tt = float(age) * 0.9;
        const px = x + spread * tt * 1.6;
        const py = y - up * tt + 0.09 * tt * tt * 2;
        if (py > gy) continue;
        put_tone(pen, px, py, gout_tone(k));
        if (age < 3) pen.put(px, py + 1, .red);
    }
}

// the gout's three tones: every fourth drop lit, every third dark, the rest red
const Tone = enum { pink, wine, red };

fn gout_tone(k: usize) Tone {
    if (k % 4 == 0) return .pink;
    if (k % 3 == 0) return .wine;
    return .red;
}

fn put_tone(pen: anytype, x: f64, y: f64, tone: Tone) void {
    switch (tone) {
        .pink => pen.put(x, y, .pink),
        .wine => pen.put(x, y, .wine),
        .red => pen.put(x, y, .red),
    }
}

/// a filled disc, `keep` of it kept by the dither (1 all)
pub fn disc(pen: anytype, cx: f64, cy: f64, radius: f64, color: anytype, keep: f64) void {
    var y = @trunc(cy - radius - 1);
    while (y < @trunc(cy + radius + 2)) : (y += 1) {
        var x = @trunc(cx - radius - 1);
        while (x < @trunc(cx + radius + 2)) : (x += 1) {
            const inside = (x - cx) * (x - cx) + (y - cy) * (y - cy) <= radius * radius;
            if (inside and (keep >= 1.0 or pen.kept(x, y, keep))) pen.put(x, y, color);
        }
    }
}

pub fn arc_at(from: [2]f64, to: [2]f64, lift: f64, u: f64) [2]f64 {
    const x = lerp(from[0], to[0], u);
    const y = lerp(from[1], to[1], u) - trig.sin(u * std.math.pi) * lift;
    return .{ x, y };
}

/// a drop flying home along an arc (u 0..1 of the way), a short tail of smaller drops behind
pub fn drop_home(pen: anytype, from: [2]f64, to: [2]f64, u: f64, lift: f64) void {
    if (u < 0 or u > 1) return;
    const lags = [_]f64{ 0.24, 0.17, 0.1, 0.05 };
    for (lags, 0..) |lag, k| {
        if (u - lag < 0) continue;
        const at = arc_at(from, to, lift, u - lag);
        switch (k) {
            0 => pen.put(at[0], at[1], .wine),
            1 => pen.put(at[0], at[1], .red),
            else => disc(pen, at[0], at[1], 1.0, .red, 1.0),
        }
    }
    const at = arc_at(from, to, lift, u);
    disc(pen, at[0], at[1], 1.7, .red, 1.0);
    pen.put(at[0], at[1], .pink);
    pen.put(at[0] + 1, at[1], .pink);
    pen.put(at[0], at[1] - 1, .snow);
}

/// a stack gained: a ring of pink and snow sparks flying out of the rim for a few frames
pub fn pop(pen: anytype, x: f64, y: f64, age: usize) void {
    if (age > 5) return;
    const r = 2 + float(age) * 2.2;
    for (0..8) |k| {
        const a = float(k) / 8 * std.math.tau + 0.3;
        const px = x + trig.cos(a) * r;
        const py = y + trig.sin(a) * r * 0.7;
        switch (age) {
            0...1 => pen.put(px, py, .snow),
            2...3 => pen.put(px, py, .pink),
            else => pen.put(px, py, .red),
        }
    }
    if (age < 2) pen.put(x, y, .snow);
}

/// a wound on a body: a short dark slash lit at its top end, a drop running off it to the
/// ground and a fleck there
pub fn wound(pen: anytype, x: f64, y: f64, gy: f64, t: usize, seed: usize) void {
    pen.put(x - 2, y + 2, .ink);
    pen.put(x - 1, y + 2, .wine);
    pen.put(x - 1, y + 1, .red);
    pen.put(x, y, .red);
    pen.put(x + 1, y - 1, .pink);
    pen.put(x + 2, y - 2, .ink);
    pen.put(x, y + 1, .ink);
    // a drop falls every 10 to 13 frames by the wound (constant periods: no divide)
    const at = t + seed * 5;
    const fall = switch (seed % 4) {
        0 => at % 10,
        1 => at % 11,
        2 => at % 12,
        else => at % 13,
    };
    const dy = float(fall) * float(fall) * 0.3;
    if (y + 2 + dy < gy) pen.put(x - 1, y + 2 + dy, .red) else pen.put(x - 1, gy + 1, .red);
    pen.put(x - 1 + float(seed % 2), gy + 1, .wine);
}

/// a ring of dust kicked up off the ground
pub fn dust(pen: anytype, x: f64, gy: f64, age: usize, size: f64) void {
    if (age > 9) return;
    const r = size * (0.4 + ease_out(float(age) / 9) * 1.2);
    const keep = 1 - float(age) / 10;
    for (0..18) |k| {
        const a = float(k) / 18 * std.math.tau;
        const px = x + trig.cos(a) * r;
        const py = gy + trig.sin(a) * r * 0.32 - float(age) * 0.25 * @max(0, -trig.sin(a));
        if (!pen.kept(px, py, keep)) continue;
        if (k % 3 == 0) pen.put(px, py, .snow) else pen.put(px, py, .sand);
    }
    if (age < 5) for (0..5) |k| {
        const a = std.math.pi + float(k) / 4 * std.math.pi;
        pen.put(x + trig.cos(a) * r * 0.6, gy - 2 - float(age) * 0.8 + trig.sin(a), .sand);
    };
}

/// the hand's sweep behind a strike: a band through the hand's last marks, purple at the
/// newest end, navy behind, thinning as it ages
pub fn smear(pen: anytype, points: []const [2]f64, age: usize) void {
    if (age > 2 or points.len < 2) return;
    const keep = 1 - float(age) * 0.35;
    for (points[0 .. points.len - 1], points[1..], 0..) |a, b, i| {
        const newest = i + 2 == points.len;
        const steps: usize = @intFromFloat(@ceil(trig.hypot(b[0] - a[0], b[1] - a[1]) * 2));
        for (0..steps + 1) |s| {
            const u = float(s) / float(@max(1, steps));
            const x = lerp(a[0], b[0], u);
            const y = lerp(a[1], b[1], u);
            if (!pen.kept(x, y, keep)) continue;
            pen.put(x, y + 1, .navy);
            if (newest and age == 0) pen.put(x, y, .purple) else pen.put(x, y, .navy);
            if (newest and age == 0) pen.put(x, y - 1, .pink);
        }
    }
}

/// talon cuts side by side along a bowed path, a gap apart with clear ground between: fresh a
/// snow core fading to peach at the ends, then red with pink glints, then broken wine
pub fn talon_cuts(pen: anytype, from: [2]f64, to: [2]f64, bow: f64, age: usize, count: usize) void {
    if (age > 5) return;
    const dx = to[0] - from[0];
    const dy = to[1] - from[1];
    const len = trig.hypot(dx, dy);
    const nx = -dy / len;
    const ny = dx / len;
    const steps: usize = @intFromFloat(@round(len * 2));
    for (0..count) |k| {
        const off = (float(k) - float(count - 1) / 2) * 3;
        const shorter = 0.1 * float(k % 2);
        for (0..steps + 1) |s| {
            const u = float(s) / float(steps);
            if (u < shorter or u > 1 - shorter * 0.5) continue;
            const swell = trig.sin(u * std.math.pi);
            const x = from[0] + dx * u + nx * (off + bow * swell);
            const y = from[1] + dy * u + ny * (off + bow * swell);
            switch (age) {
                0, 1 => if (swell > 0.45) pen.put(x, y, .snow) else pen.put(x, y, .peach),
                2 => if (swell > 0.8) pen.put(x, y, .pink) else pen.put(x, y, .red),
                3 => if (swell > 0.3) pen.put(x, y, .red) else pen.put(x, y, .wine),
                else => if (pen.kept(x, y, 0.8 - float(age - 4) * 0.4)) pen.put(x, y, .wine),
            }
            if (age < 2 and swell > 0.6) pen.put(x + nx, y + ny, .pink);
        }
    }
}

/// the talons' shine on a winding hand: a snow point and a pink one, a second snow blinking
pub fn glint(pen: anytype, hand: [2]f64, t: usize) void {
    pen.put(hand[0] + 1, hand[1] - 1, .snow);
    pen.put(hand[0] + 2, hand[1], .pink);
    if (t % 2 == 0) pen.put(hand[0] + 2, hand[1] - 2, .snow);
}

/// blood out of a rake's cut (x0 to x1 on the struck body's near side, its ground gy): beads well
/// up along it, then spurt out in short jets toward the vampire (dir_x: -1 he stands left) and
/// up, fall and fleck the ground; a thin run trickles down the shell into a pool; `moved` how far
/// the body was knocked on since (the jets leave from where it stood)
pub fn bleed(
    pen: anytype,
    x0: f64,
    x1: f64,
    gy: f64,
    age: usize,
    k: usize,
    power: f64,
    moved: f64,
    dir_x: f64,
) void {
    const top = gy - 18;
    const spots = 4;
    for (0..spots) |i| {
        const u = (float(i) + 0.5) / spots;
        const x = lerp(x0, x1, u);
        const y = lerp(top, gy - 5, u);
        if (age >= 1 and age < 4) {
            pen.put(x, y, .red);
            pen.put(x + 1, y + 1, .wine);
            if (age == 1) pen.put(x - 1, y, .snow);
        }
        if (age >= 2 and i % 2 == 0 and age < 30) {
            const run = @min(float(age - 2) * 0.5, @min(6, gy - y - 1));
            var d: f64 = 0;
            while (d < run) : (d += 1) {
                if (d + 1 >= run) pen.put(x, y + d, .red) else pen.put(x, y + d, .wine);
            }
        }
        const jet_age = since(age, 1 + i % 2) orelse continue;
        if (jet_age > 22 or (i == 3 and k < 2)) continue;
        const up = -2.0 - noise(i, k + 3) * 0.9;
        const dir = if (dir_x < 0) up else -std.math.pi - up;
        const count = 3 + @as(usize, @intFromFloat(power * 2));
        const seed = k * 31 + i * 7 + 2;
        spray(pen, x - moved, y, gy, jet_age, seed, count, dir, 1.25 * power);
    }
    if (age > 3) splat(pen, x0 + 2 * -dir_x, gy + 1, 1.2 + @min(2.0, float(age) * 0.05), age);
}

/// a ring of dots round (cx, cy), radii rx and ry, broken into `gaps` gaps, turned by `turn`
pub fn loop(
    pen: anytype,
    cx: f64,
    cy: f64,
    rx: f64,
    ry: f64,
    color: anytype,
    gaps: usize,
    turn: f64,
) void {
    const steps: usize = @max(16, @as(usize, @intFromFloat(@trunc((rx + ry) * 4))));
    // the gap a step falls in, counted up as it goes (s * gaps * 2 / steps with no divide)
    var part: usize = 0;
    var past: usize = 0;
    for (0..steps) |s| {
        if (s > 0) past += gaps * 2;
        while (past >= steps) : (past -= steps) part += 1;
        if (gaps > 0 and part % 2 == 1) continue;
        const a = float(s) / float(steps) * std.math.tau + turn;
        pen.put(cx + trig.cos(a) * rx, cy + trig.sin(a) * ry, color);
    }
}

// a level 2 drain claw's talons reach this far (px)
const claw_reach: f64 = 8;

/// where level 2's drops land: between the talons, a third of their reach out
pub fn claw_cup(palm: [2]f64, toward: [2]f64) [2]f64 {
    const base = trig.atan2(toward[1] - palm[1], toward[0] - palm[0]);
    const x = palm[0] + trig.cos(base) * claw_reach * 0.4;
    const y = palm[1] + trig.sin(base) * claw_reach * 0.4;
    return .{ x, y };
}

/// a drop caught in the cup: a snow flash, a ring of pink flung out, a red bead left a frame
pub fn catch_splash(pen: anytype, at: [2]f64, age: usize) void {
    if (age == 0) pen.put(at[0], at[1], .snow);
    const r = 1.5 + float(age) * 1.2;
    for (0..6) |k| {
        const a = float(k) / 6 * std.math.tau + float(age);
        if (age > 2 and k % 2 == 0) continue;
        const x = at[0] + trig.cos(a) * r;
        const y = at[1] + trig.sin(a) * r * 0.7;
        if (age < 2) pen.put(x, y, .pink) else pen.put(x, y, .red);
    }
    if (age < 2) pen.put(at[0], at[1] + 1, .red);
}

const ClawTone = enum { snow, pink, wine, red };

// a claw's tone along it: dark at the root, red, lit toward the tip, snow at it
fn claw_tone(u: f64) ClawTone {
    if (u > 0.85) return .snow;
    if (u > 0.6) return .pink;
    if (u < 0.3) return .wine;
    return .red;
}

/// level 2's hand: three hooked talons of blood, twice the hand's size, spread open from the
/// palm toward the mob, breathing in length, lit on top and at the tips, a dark ring round the
/// hand; a catch (`caught`: frames since the last drop landed) clenches them in for 2 frames
pub fn blood_claw(pen: anytype, palm: [2]f64, toward: [2]f64, t: usize, caught: ?usize) void {
    const base = trig.atan2(toward[1] - palm[1], toward[0] - palm[0]);
    const clench: f64 = if (caught) |age| (if (age < 2) 0.45 else 0) else 0;
    const reach = claw_reach + float(t % 6) / 2 - clench * 4;
    const r = 3 + float(t % 4) * 0.5;
    var a: f64 = 0;
    while (a < std.math.tau) : (a += 0.35) {
        if (!pen.kept(palm[0] + trig.cos(a) * r, palm[1], 0.6)) continue;
        pen.put(palm[0] + trig.cos(a) * r, palm[1] + trig.sin(a) * r * 0.8, .wine);
    }
    for (0..3) |k| {
        const spread = (float(k) - 1) * (0.8 - clench);
        var s: f64 = 1;
        while (s <= reach) : (s += 0.5) {
            const u = s / reach;
            const hook = (float(k) - 1) * u * u * -0.9 * (1 + clench * 2);
            const bend = spread * (1 - 0.25 * u) + hook + u * u * 0.2;
            const x = palm[0] + trig.cos(base + bend) * s;
            const y = palm[1] + trig.sin(base + bend) * s;
            switch (claw_tone(u)) {
                .snow => pen.put(x, y, .snow),
                .pink => pen.put(x, y, .pink),
                .wine => pen.put(x, y, .wine),
                .red => pen.put(x, y, .red),
            }
        }
    }
    pen.put(palm[0], palm[1], .snow);
}

/// a thread of blood pulled between two points, sagging `sag` px at its middle, a lit bead
/// running along it; `bright` (drawn taut): solid red, the bead snow
pub fn thread(pen: anytype, from: [2]f64, to: [2]f64, sag: f64, t: usize, bright: bool) void {
    const len = trig.hypot(to[0] - from[0], to[1] - from[1]);
    const steps: usize = @intFromFloat(@round(len * 1.5) + 1);
    const pulse = @mod(float(t) * 0.09, 1.0);
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const x = lerp(from[0], to[0], u);
        const y = lerp(from[1], to[1], u) + trig.sin(u * std.math.pi) * sag;
        const near = @abs(u - pulse) < 0.06;
        if (bright) {
            if (near) pen.put(x, y, .snow) else pen.put(x, y, .red);
        } else if (near) {
            pen.put(x, y, .pink);
        } else if (s % 2 == 1) pen.put(x, y, .red) else pen.put(x, y, .wine);
    }
}

/// three spears of clotted blood out of a wound: out in two frames, held, then crumbling
pub fn spikes(pen: anytype, at: [2]f64, age: usize, seed: usize) void {
    const long = 15 * ease_out(@min(1, float(age + 1) / 3));
    for (0..3) |k| {
        const a = -std.math.pi / 2.0 + (float(k) - 1) * 0.6 + (float(seed) - 1) * 0.5;
        const reach = long * (0.7 + noise(k, seed + 3) * 0.5);
        const way = [2]f64{ trig.cos(a), trig.sin(a) };
        for (0..@intFromFloat(reach * 2)) |n| {
            const s = float(n) / 2;
            const u = s / reach;
            if (age > 4 and noise(n, k + seed) > 0.45) continue;
            const half = 1.6 * (1 - u);
            const x = at[0] + way[0] * s;
            const y = at[1] + way[1] * s;
            pen.put(x + half, y, .wine);
            pen.put(x - half, y, .red);
            if (u > 0.8) {
                pen.put(x, y, .snow);
            } else if (u > 0.55) pen.put(x, y, .pink) else pen.put(x, y, .red);
        }
    }
}

/// the bite's crunch: a snow fang flash with pink chips flying off
pub fn crunch(pen: anytype, x: f64, y: f64, age: usize) void {
    const r = 2 + float(age) * 2;
    for (0..6) |k| {
        const a = float(k) / 6 * std.math.tau + 0.5;
        if (age == 0) pen.put(x + trig.cos(a) * r, y + trig.sin(a) * r, .snow);
        if (age != 0) pen.put(x + trig.cos(a) * r, y + trig.sin(a) * r, .pink);
    }
    if (age == 0) {
        pen.put(x, y - 1, .snow);
        pen.put(x, y + 1, .snow);
        pen.put(x - 1, y, .snow);
    }
}

/// a thread of blood running down from the mouth to the chin, dripping off
pub fn chin_drip(pen: anytype, mouth: [2]f64, age: usize) void {
    pen.put(mouth[0], mouth[1] + 1, .red);
    if (age > 7) pen.put(mouth[0], mouth[1] + 2, .wine);
    const fall = (age * 3) % 18;
    if (fall < 10) pen.put(mouth[0], mouth[1] + 3 + float(fall), .red);
}

/// dark murk: an uneven dithered blob, purple at its heart, navy, ink at its rim
pub fn murk(pen: anytype, cx: f64, cy: f64, w: f64, h: f64, keep: f64, seed: f64) void {
    var y = @floor(cy - h);
    while (y <= cy + h) : (y += 1) {
        var x = @floor(cx - w);
        while (x <= cx + w) : (x += 1) {
            const ex = (x - cx) / w;
            const ey = (y - cy) / h;
            const lead = 0.2 * trig.sin(x * 0.9 + seed);
            const e = ex * ex + ey * ey + lead * trig.cos(y * 1.3 + seed * 2);
            if (e > 1) continue;
            if (!pen.kept(x, y, keep * (0.95 - 0.5 * e))) continue;
            if (e < 0.3) pen.put(x, y, .purple) else if (e < 0.75) pen.put(x, y, .navy) else {
                pen.put(x, y, .ink);
            }
        }
    }
}

const TestPen = struct {
    dots: usize = 0,
    pub fn put(self: *TestPen, _: f64, _: f64, _: Color) void {
        self.dots += 1;
    }
    pub fn kept(_: *TestPen, _: f64, _: f64, share: f64) bool {
        return share > 0.5;
    }
    const Color = enum { ink, wine, red, pink, snow, peach, navy, purple, sand };
};

test "the rake's fx draw dots while fresh and none past their ages" {
    var pen: TestPen = .{};
    talon_cuts(&pen, .{ 0, 0 }, .{ 16, 19 }, -3, 0, 4);
    hit(&pen, 0, 0, 0, true);
    try std.testing.expect(pen.dots > 100);
    pen.dots = 0;
    talon_cuts(&pen, .{ 0, 0 }, .{ 16, 19 }, -3, 6, 4);
    hit(&pen, 0, 0, 3, true);
    smear(&pen, &.{ .{ 0, 0 }, .{ 5, 5 } }, 3);
    try std.testing.expectEqual(@as(usize, 0), pen.dots);
}
