//! what the cannon's heavies are drawn from: bolts, rings in space, the ionized fist, dust, pieces

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");

const Color = palette.Color;
const Cast = cyborg_ideas.Cast;
const Pose = cyborg_ideas.Pose;
const float = form_fx.float;
const noise = form_fx.noise;
const ground = form_fx.ground;
const tau = std.math.tau;

pub const ion = [_]Color{ .snow, .sky, .blue, .navy };
pub const violet = [_]Color{ .snow, .peach, .pink, .purple };
pub const earth = [_]Color{ .sand, .rust, .wine };
pub const steam = [_]Color{ .snow, .sky, .blue };

pub fn mix(a: f64, b: f64, u: f64) f64 {
    return a + (b - a) * u;
}

pub fn between(a: [2]f64, b: [2]f64, u: f64) [2]f64 {
    return .{ mix(a[0], b[0], u), mix(a[1], b[1], u) };
}

/// -1..1
pub fn jitter(a: usize, b: usize) f64 {
    return noise(a, b) * 2 - 1;
}

/// a jagged bolt: a thin core, its skin beside it, a twig now and then
pub fn bolt(c: Canvas, a: [2]f64, b: [2]f64, seed: usize, jag: f64, colors: []const Color) void {
    const far = std.math.hypot(b[0] - a[0], b[1] - a[1]);
    if (far < 1) return;
    const n: usize = @max(2, @as(usize, @intFromFloat(far / 4.5)));
    const across = [2]f64{ -(b[1] - a[1]) / far, (b[0] - a[0]) / far };
    var points: [24][2]f64 = undefined;
    const count = @min(n, points.len - 1);
    for (0..count + 1) |i| {
        const u = float(i) / float(count);
        const off = if (i == 0 or i == count) 0 else jitter(i * 7 + 3, seed) * jag;
        const on = between(a, b, u);
        points[i] = .{ on[0] + across[0] * off, on[1] + across[1] * off };
    }
    if (colors.len > 1) for (1..count + 1) |i| {
        const skin = colors[1];
        c.line(points[i - 1][0], points[i - 1][1], points[i][0], points[i][1], &.{ skin, skin });
        if (far > 14 and noise(i, seed + 5) > 0.72) {
            const side = jitter(seed, i);
            const x = points[i][0] + (b[0] - a[0]) / far * 4 + across[0] * side * 6;
            const y = points[i][1] + (b[1] - a[1]) / far * 4 + across[1] * side * 6;
            c.line(points[i][0], points[i][1], x, y, &.{skin});
        }
    };
    for (1..count + 1) |i| {
        c.line(points[i - 1][0], points[i - 1][1], points[i][0], points[i][1], colors[0..1]);
    }
}

pub const Ring = struct {
    r: f64,
    turn: f64,
    tilt: f64,
    thick: usize = 1,
    flat: f64 = 1,
    lit: [2]Color = .{ .snow, .sand },
    dark: [2]Color = .{ .rust, .wine },
};

pub const Side = enum { back, front };

/// a steel ring turning in space, one half of it at a time so the core stays between them
pub fn ring(c: Canvas, x: f64, y: f64, how: Ring, side: Side) void {
    const steps: usize = @intFromFloat(how.r * 14);
    for (0..steps) |s| {
        const a = float(s) / float(steps) * tau;
        const px = @cos(a) * @cos(how.turn) - @sin(a) * @sin(how.turn) * @sin(how.tilt);
        const py = @sin(a) * @cos(how.tilt);
        const depth = @cos(a) * @sin(how.turn) + @sin(a) * @cos(how.turn) * @sin(how.tilt);
        if ((depth >= 0) != (side == .front)) continue;
        for (0..how.thick) |k| {
            const r = how.r - float(k);
            const lit = if (py - px * 0.5 < -0.1 and k == 0) how.lit[0] else how.lit[1];
            const dark = if (k == 0) how.dark[1] else how.dark[0];
            c.put(x + px * r * how.flat, y + (py * 0.94 + depth * 0.34) * r, switch (side) {
                .front => lit,
                .back => dark,
            });
        }
    }
}

pub const Fall = struct { at: [2]f64, lies: bool };

/// thrown and falling, slowed by the air, still once it lies
pub fn flung(from: [2]f64, angle: f64, speed: f64, pull: f64, age: f64) Fall {
    const drag = 0.9;
    const far = speed * (1 - std.math.pow(f64, drag, age)) / (1 - drag);
    const y = from[1] + @sin(angle) * far + pull * age * age / 2;
    return .{
        .at = .{ from[0] + @cos(angle) * far, @min(y, ground) },
        .lies = y >= ground,
    };
}

/// a round cloud lit from above; it lives whole, then holes open in it
pub fn puff(c: Canvas, x: f64, y: f64, r: f64, spent: f64, colors: [3]Color) void {
    if (spent >= 1 or r < 0.6) return;
    var dy = -@ceil(r);
    while (dy <= r) : (dy += 1) {
        var dx = -@ceil(r);
        while (dx <= r) : (dx += 1) {
            const lumps = 0.8 * @sin(std.math.atan2(dy, dx) * 3 + x);
            const d = std.math.hypot(dx, dy);
            if (d > r + lumps * 0.6 or y + dy > ground + 1) continue;
            const gx: usize = @intFromFloat(@abs(@trunc((x + dx) / 2)) + 1);
            const gy: usize = @intFromFloat(@abs(@trunc((y + dy) / 2)) + 1);
            if (spent > 0.55 and noise(gx, gy + 31) < (spent - 0.55) * 2.3) continue;
            const light = (dy + dx * 0.4) / r;
            const mid: Color = if (light < 0.35) colors[1] else colors[2];
            c.put(x + dx, y + dy, if (light < -0.4) colors[0] else mid);
        }
    }
}

/// a lump of earth turning over, grass still on it
pub fn clod(c: Canvas, at: [2]f64, turn: usize, big: bool) void {
    const x = @round(at[0]);
    const y = @round(at[1]);
    const r: f64 = if (big) 2 else 1;
    c.disc(x, y, r, .wine, 1);
    const top = [4][2]f64{ .{ 0, -1 }, .{ 1, 0 }, .{ 0, 1 }, .{ -1, 0 } };
    const on = top[turn % 4];
    c.disc(x + on[0] * 0.5, y + on[1] * 0.5, r - 0.9, .rust, 1);
    c.put(x + on[0] * r, y + on[1] * r, .lime);
    if (big) c.put(x + on[0] * r + on[1], y + on[1] * r + on[0], .lime);
}

/// a sliver of steel along `angle`
pub fn sliver(c: Canvas, at: [2]f64, angle: f64, long: f64, colors: []const Color) void {
    const dx = @cos(angle) * long / 2;
    const dy = @sin(angle) * long / 2;
    c.line(at[0] - dx, at[1] - dy, at[0] + dx, at[1] + dy, colors);
}

pub fn clods(c: Canvas, from: [2]f64, age: usize, count: usize, speed: f64, seed: usize) void {
    if (age > 40) return;
    for (0..count) |k| {
        const angle = -std.math.pi / 2.0 + jitter(k, seed) * 1.1;
        const go = flung(from, angle, speed * (0.5 + noise(seed, k)), 0.24, float(age));
        if (go.lies and age > 24 + k % 9) continue;
        clod(c, go.at, if (go.lies) k else k + age / 3, k % 3 == 0 and !go.lies);
    }
}

/// the grass near a light
pub fn shine(c: Canvas, x: f64, reach: f64, near: Color) void {
    if (reach < 1) return;
    recolor(c, x, reach, near, .lime);
}

/// the grass gone dark under a storm
pub fn gloom(c: Canvas, x: f64, reach: f64) void {
    if (reach < 1) return;
    recolor(c, x, reach, .navy, .navy);
}

fn recolor(c: Canvas, x: f64, reach: f64, near: Color, far: Color) void {
    for (0..c.h) |row| for (0..c.w) |col| {
        const px = float(col);
        const py = float(row);
        const d = std.math.hypot(px - x, (py - ground) * 2.6) / reach;
        if (d > 1) continue;
        const index = c.px[row * c.w + col];
        if (index != @backingInt(Color.green) and index != @backingInt(Color.lime)) continue;
        if (Canvas.keep_at(px, py, 0.7 - d * 1.3)) {
            c.set(col, row, near);
        } else if (Canvas.keep_at(px, py, 1.2 * (1 - d))) c.set(col, row, far);
    };
}

/// lightning running over a struck body
pub fn crackle(c: Canvas, at: [2]f64, age: usize, count: usize, colors: []const Color) void {
    const beat = age / 2;
    for (0..count) |k| {
        const a = noise(k, beat) * tau;
        const b = a + 1 + noise(beat, k) * 1.4;
        const from = [2]f64{ at[0] + @cos(a) * 11, at[1] + @sin(a) * 8 };
        const to = [2]f64{ at[0] + @cos(b) * 11, at[1] + @sin(b) * 8 };
        bolt(c, from, to, beat * 5 + k, 2.4, colors);
    }
}

pub const Charge = struct { power: f64, colors: [4]Color = violet };

/// behind his body: teeth of light torn off the fist
pub fn ion_back(c: Canvas, cast: Cast, pose: Pose, t: usize, how: Charge) void {
    if (how.power <= 0) return;
    const at = cast.mark("fist", pose);
    for (0..9) |k| {
        const a = float(k) * tau / 9 + float(t / 2) * 0.7;
        const long = 3 + how.power * (1 + 4.5 * noise(k, t / 2));
        const x = at[0] + @cos(a) * 1.5;
        const y = at[1] + @sin(a) * 1.5;
        c.line(x, y, x + @cos(a) * long, y + @sin(a) * long, how.colors[2..4]);
        form_fx.ray(c, x, y, a, long * 0.7, how.colors[0..3]);
    }
}

const knuckles = Canvas.rows(&.{
    ".kkkkkk.", "kieWWWWk", "kpiiiiek", "kieWWWWk",
    "kpiiiiek", "kpieeWWk", ".kkkkkk.",
});
const knuckles_blue = Canvas.rows(&.{
    ".kkkkkk.", "kbyWWWWk", "knbbbbyk", "kbyWWWWk",
    "knbbbbyk", "knbyyWWk", ".kkkkkk.",
});

/// over his body: arcs climb from the shoulder to the knuckles, the plates stand off the arm
pub fn ion_front(c: Canvas, cast: Cast, pose: Pose, t: usize, how: Charge) void {
    if (how.power <= 0) return;
    const at = cast.mark("fist", pose);
    const root = cast.mark("paul", pose);
    const angle = std.math.atan2(at[1] - root[1], at[0] - root[0]);
    const across = [2]f64{ -@sin(angle), @cos(angle) };
    for (0..2) |k| {
        if (how.power < 0.3) break;
        const u = @mod(float(t) * 0.13 + float(k) * 0.5, 1);
        const on = between(root, at, u);
        const w = 5 + u * 2;
        bolt(c, .{ on[0] - across[0] * w, on[1] - across[1] * w }, .{
            on[0] + across[0] * w, on[1] + across[1] * w,
        }, t + k * 9, 2, how.colors[0..2]);
    }
    const violet_fist = how.colors[1] == .peach;
    const fist = if (violet_fist) knuckles else knuckles_blue;
    if (how.power > 0.6) form_fx.stamp(c, fist, at[0], at[1], 1);
    const off = 3 + how.power * 2.4;
    const mid = between(root, at, 0.55);
    for ([2]f64{ -1, 1 }) |side| {
        const x = mid[0] + across[0] * off * side;
        const y = mid[1] + across[1] * off * side;
        sliver(c, .{ x, y }, angle + 0.3 * side, 5, &.{ .ink, .sand, .ink });
    }
}

pub fn tint(cast: Cast, pose: Pose, how: Charge) ?form_fx.Tint {
    if (how.power <= 0) return null;
    const at = cast.mark("fist", pose);
    return .{
        .ramp = if (how.colors[1] == .peach) &.{ .purple, .pink, .peach, .snow } else &.{
            .navy, .blue, .sky, .snow,
        },
        .shift = 0,
        .x = at[0],
        .y = at[1],
        .radius = 2 + how.power * 2.2,
    };
}

/// the blow: the fist's way in torn rows, a clean edge ahead
pub fn streak(c: Canvas, at: [2]f64, long: f64, age: usize, colors: [4]Color) void {
    if (age > 3) return;
    for (0..7) |row| {
        const dy = float(row) - 3;
        const edge = @abs(dy) / 3;
        const start = float(age) * 0.3 * long * (0.6 + 0.6 * noise(row, 3));
        const back = long * (1 - edge * 0.6) * (0.5 + 0.5 * noise(row, age + 2));
        var d = start;
        while (d < back) : (d += 1) {
            const shade: usize = @intFromFloat(@min(3, edge * 2 + d / long * 2 + float(age)));
            c.put(at[0] - d, at[1] + dy, colors[shade]);
        }
    }
}

/// a burst with teeth: unequal spikes round one middle, white inside; the ground cuts it flat
pub fn spikes(c: Canvas, at: [2]f64, reach: f64, seed: usize, colors: []const Color) void {
    const n = 11;
    var dy = -@ceil(reach * 1.4);
    while (dy <= reach * 1.4) : (dy += 1) {
        if (at[1] + dy > ground + 1) break;
        var dx = -@ceil(reach * 1.4);
        while (dx <= reach * 1.4) : (dx += 1) {
            const a = std.math.atan2(dy, dx) + std.math.pi;
            const slot = a / tau * n;
            const k: usize = @intFromFloat(@mod(@floor(slot), n));
            const off = @abs(@mod(slot, 1) - 0.5 + jitter(k, seed) * 0.15) * 2;
            const long = reach * (0.55 + 0.85 * noise(k, seed + 7));
            const sharp = std.math.pow(f64, @max(0, 1 - off), 1.7);
            const edge = reach * 0.38 + (long - reach * 0.38) * sharp;
            const d = std.math.hypot(dx, dy) / @max(edge, 1);
            if (d > 1) continue;
            const deep: usize = @intFromFloat(d * d * float(colors.len) * 0.999);
            c.put(at[0] + dx, at[1] + dy, colors[deep]);
        }
    }
}

pub const Mob = struct {
    x: f64,
    lift: f64 = 0,
    flip: bool = true,
    walks: bool = false,
    hurt: ?usize = null,
    flash: bool = false,
};

/// a crab where the scene wants it, off the ground too
pub fn mob(c: Canvas, cast: Cast, t: usize, how: Mob) !void {
    form_fx.shade(c, how.x, ground + 1, if (how.lift > 10) 4 else 7);
    const still = if (how.walks) cast.crab_walk else cast.crab_idle;
    const rig = if (how.hurt != null) cast.crab_hurt else still;
    const beat = if (how.walks) (t / 3) % still.frames.len else (t / 6) % 2;
    const frame = if (how.hurt) |age| @min(age / 3, cast.crab_hurt.frames.len - 1) else beat;
    try rig.put(cast.env.arena, c, frame, how.x, ground - @round(how.lift), .{
        .flip = how.flip,
        .recolor = if (how.flash) .snow else null,
    });
}

/// a part of a broken ring, bent, two px thick
pub fn shell(c: Canvas, at: [2]f64, turn: f64, r: f64, colors: [3]Color) void {
    const steps = 14;
    const mid = [2]f64{ at[0] - @cos(turn) * r, at[1] - @sin(turn) * r };
    for (0..steps) |s| {
        const u = float(s) / (steps - 1) - 0.5;
        const a = turn + u * 1.25;
        const x = mid[0] + @cos(a) * r;
        const y = mid[1] + @sin(a) * r;
        c.put(x + @cos(a), y + @sin(a), if (u < 0.1) colors[0] else colors[1]);
        if (@abs(u) < 0.42) c.put(x, y, colors[1]);
        c.put(x - @cos(a), y - @sin(a), colors[2]);
    }
}
