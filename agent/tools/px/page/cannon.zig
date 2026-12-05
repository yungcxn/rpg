const std = @import("std");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const Rig = @import("Rig.zig");
const fx = @import("fx.zig");
const top_shot = @import("top_shot.zig");

const f = fx.f;
const noise = fx.noise;
const ground = fx.ground;

pub const frames = 156;
pub const width = 220;
pub const reach = [5]usize{ 0, 14, 34, 60, 92 };
pub const start = 4;
pub const ramps = [5][]const u8{ "useW", "nbyW", "rosW", "pbyW", "priW" };
const swaps = [5][]const u8{ "ys", "", "", "eyib", "yrnwbpeiselp" };
pub const maps = blk: {
    var out: [5][128]u8 = undefined;
    for (&out, swaps) |*m, sw| {
        for (m, 0..) |*g, i| g.* = i;
        var i = 0;
        while (i < sw.len) : (i += 2) m[sw[i]] = sw[i + 1];
    }
    break :blk out;
};
pub fn aura_of(cv: Canvas, rig: Rig, frame: usize, cx: f64, gy: f64, t: usize, stage: usize) void {
    switch (stage) {
        2 => fx.aura(cv, rig, frame, cx, gy, t, "oos", 1, 3, 0.55),
        3 => fx.aura(cv, rig, frame, cx, gy, t, "bpy", 2, 5, 0.8),
        4 => fx.aura(cv, rig, frame, cx, gy, t, if (t % 2 == 0) "rpi" else "prW", 2, 8, 0.95),
        else => {},
    }
}
const prism = "yWesyl";

pub const range = [5]f64{ 34, 52, 74, 100, 132 };
const flight = [5]usize{ 5, 8, 11, 15, 20 };
const heavy = [5]f64{ 1.2, 1.6, 1.9, 2.3, 2.7 };
pub const open_len = [5]usize{ 2, 2, 3, 3, 4 };

pub fn release_of(level: usize) usize {
    const hold = [5]usize{ 2, 6, 6, 6, 14 };
    return start + reach[level - 1] + hold[level - 1];
}

pub fn stage_at(c: usize) usize {
    var s: usize = 0;
    for (reach[1..], 1..) |r, i| {
        if (c >= r) s = i;
    }
    return s;
}

pub fn travel(li: usize, j: f64) f64 {
    const t = @min(1.0, j / f(flight[li]));
    return range[li] * (0.08 * t + 0.92 * std.math.pow(f64, t, heavy[li]));
}

pub fn charge(cv: Canvas, t: usize, c: usize, stage: usize, x: f64, y: f64, bx: f64, gy: f64) void {
    const cs = f(c - reach[stage]);
    switch (stage) {
        0 => {
            if (c >= 3) {
                if (t % 2 == 0) cv.put(x, y, 'W');
                fx.converge(cv, t, 3, 6, 9, x, y, 0, "y", 1);
            }
        },
        1 => {
            fx.converge(cv, t, 8, 7, 18, x, y, 3, "yWy", 2);
            cv.disc(x, y, 1.3, 'y', 1.0);
            cv.put(x, y, 'W');
        },
        2 => {
            fx.converge(cv, t, 5, 8, 22, x, y, 1, "os", 3);
            fx.converge(cv, t + 3, 5, 8, 18, x, y, 0, "sW", 4);
            for (0..9) |e| {
                const climb = @mod(f(t) * (1.2 + noise(e, 21)) + noise(e, 22) * 26, 26);
                const ex = bx - 9 + noise(e, 23) * 18 + @sin(f(t) * 0.5 + f(e)) * 1.2;
                cv.put(ex, gy - 2 - climb, if (climb < 8) 's' else if (climb < 17) 'o' else 'r');
            }
            const pulse = f(t % 6) / 6.0;
            fx.loop(cv, bx, gy, 8 + pulse * 4, 2.2 + pulse, 'o', 0, 0);
            if (t % 3 == 0) fx.ray(
                cv,
                x,
                y,
                -std.math.pi / 2.0 + (noise(t, 31) - 0.5) * 2,
                6,
                "so",
            );
            const grow = @min(1.4, cs * 0.06);
            const r: f64 = (if (t % 4 < 2) @as(f64, 3.4) else 2.8) + grow;
            fx.ragged(cv, x, y, r + 1.2, 0.8, 'r', t, 1.0);
            fx.orb(cv, x, y, r, "osW", 0.6);
        },
        3 => {
            wind(cv, t, x, y, 6 + @as(usize, @intFromFloat(@min(8.0, cs * 0.25))), 40, "eip", 11);
            for (0..5) |p| {
                const lift = @mod(f(t) * 0.7 + noise(p, 13) * 8, 8);
                cv.put(bx - 12 + noise(p, 14) * 26, gy - lift, if (p % 2 == 0) 'u' else 'w');
            }
            for (0..2) |o| {
                for (0..4) |j| {
                    const a = f(t) * 0.75 - f(j) * 0.32 + f(o) * std.math.pi;
                    const ox = x - 2 + @cos(a) * 10;
                    const oy = y + @sin(a) * 4.5;
                    if (j == 0) {
                        fx.orb(cv, ox, oy, 1.8, "ieW", 0);
                    } else cv.put(ox, oy, if (j == 1) 'e' else if (j == 2) 'i' else 'p');
                }
            }
            fx.converge(cv, t, 6, 9, 27, x, y, 1, "ie", 5);
            fx.converge(cv, t + 4, 6, 9, 22, x, y, 0, "eW", 6);
            if (t % 2 == 0) bolt(
                cv,
                x,
                y,
                x + (noise(t, 1) - 0.5) * 30,
                y + 4 + noise(t, 2) * 10,
                t,
                "eW",
            );
            if (t % 4 == 1) bolt(cv, x, y, bx + (noise(t, 8) - 0.5) * 24, gy, t + 5, "iW");
            const pulse = f(t % 6) / 6.0;
            fx.loop(cv, bx, gy, 10 + pulse * 5, 2.8 + pulse, 'i', 0, 0);
            fx.loop(cv, bx, gy, 7 + pulse * 3, 2 + pulse * 0.6, 'p', 6, f(t) * 0.2);
            const grow = @min(3.0, cs * 0.1);
            const r = (if (t % 4 < 2) @as(f64, 4.6) else 4.0) + grow;
            fx.ragged(cv, x, y, r + 1.4, 1.0, 'p', t, 1.0);
            fx.orb(cv, x, y, r, "pieW", 0.6);
        },
        else => {
            fx.loop(cv, bx, gy - 12, 22, 17, 'y', 9, f(t) * 0.12);
            fx.loop(cv, bx, gy - 12, 26, 20, 'n', 13, -f(t) * 0.08);
            for (0..14) |s| {
                const sx = bx - 18 + f(s) * 2.8 + (noise(s, 9) - 0.5) * 2;
                const len = 3 + noise(s, 2) * 6;
                const climb = @mod(f(t) * (2.4 + noise(s, 4)) + noise(s, 7) * 40, 40);
                const sy = gy - climb;
                const g = prism[(s + t / 2) % prism.len];
                var d: f64 = 0;
                while (d < len) : (d += 1) cv.put(sx, sy - d, if (d == 0) 'W' else g);
            }
            wind(cv, t, x, y, 12, 56, "Wyb", 17);
            for (0..8) |r| {
                const a = f(r) * std.math.tau / 8 + f(t) * 0.18;
                const len: f64 = if (r % 2 == 0) @as(f64, 11) else 6;
                fx.ray(
                    cv,
                    x + @cos(a) * 4,
                    y + @sin(a) * 4,
                    a,
                    len,
                    if (r % 2 == 0) "Wyb" else "e.",
                );
            }
            fx.converge(cv, t, 12, 8, 34, x, y, 2, "yesl", 7);
            if (t % 2 == 0) {
                const side: f64 = if (t % 4 == 0) -1 else 1;
                bolt(cv, bx + side * (10 + noise(t, 5) * 8), gy, x, y, t, "yW");
            }
            const pulse = f(t % 4) / 4.0;
            fx.loop(cv, bx, gy, 13 + pulse * 6, 3.4 + pulse, 'W', 0, 0);
            fx.loop(cv, bx, gy, 9 + pulse * 3, 2.4, prism[t % prism.len], 5, f(t) * 0.3);
            const grow = @min(4.0, cs * 0.16);
            const r = (if (t % 2 == 0) @as(f64, 6.2) else 5.4) + grow;
            fx.ragged(cv, x, y, r + 1.6, 1.0, 'n', t, 1.0);
            fx.orb(cv, x, y, r, "byWW", 0.8);
            cv.put(x + 2, y - 1, 'W');
        },
    }
    for (reach[1..], 1..) |r, s| {
        if (s > stage or c < r or c - r > 6) continue;
        const k = f(c - r);
        const ramp = ramps[s];
        const big = 2.5 + f(s) * (if (s >= 2) @as(f64, 2.4) else 1.6);
        fx.loop(
            cv,
            x,
            y,
            3 + k * big,
            2 + k * big * 0.75,
            if (k < 1) 'W' else ramp[2],
            if (k >= 3) 5 else 0,
            0,
        );
        if (k < 3) fx.loop(cv, x, y, 2 + k * big * 0.7, 1.5 + k * big * 0.5, ramp[3], 0, 0);
        if (k < 2) {
            const w = 5 + f(s) * 4 - k * 3;
            fx.star(cv, x, y, w, w * 0.7, &[_]u8{ 'W', 'W', ramp[2] });
        }
        if (s >= 3 and k >= 1) {
            fx.loop(
                cv,
                bx,
                gy,
                6 + k * f(s) * 3,
                2 + k * f(s) * 0.7,
                if (k < 3) 'W' else ramp[2],
                if (k > 3) 7 else 0,
                0,
            );
        }
    }
}

fn wind(
    cv: Canvas,
    t: usize,
    x: f64,
    y: f64,
    n: usize,
    r0: f64,
    glyphs: []const u8,
    seed: usize,
) void {
    for (0..n) |p| {
        const life: usize = 7;
        const shifted = t + p * life / n;
        const age = shifted % life;
        const round = shifted / life;
        const a = noise(p + seed * 31, round) * std.math.tau;
        const r = r0 * (1 - f(age) / f(life)) + 3;
        const len = 3 + r * 0.12;
        const ax = x + @cos(a) * r;
        const ay = y + @sin(a) * r * 0.75;
        const bx = x + @cos(a) * (r + len);
        const by = y + @sin(a) * (r + len) * 0.75;
        cv.line(ax, ay, bx, by, glyphs[(p + round) % glyphs.len .. (p + round) % glyphs.len + 1]);
    }
}

fn bolt(cv: Canvas, ax: f64, ay: f64, bx: f64, by: f64, t: usize, glyphs: []const u8) void {
    const n: usize = 5;
    var px = ax;
    var py = ay;
    for (1..n + 1) |i| {
        const u = f(i) / f(n);
        const jitter = if (i == n) 0 else (noise(i, t) - 0.5) * 6;
        const qx = ax + (bx - ax) * u + jitter;
        const qy = ay + (by - ay) * u + (noise(t, i) - 0.5) * 3;
        cv.line(px, py, qx, qy, glyphs[i % glyphs.len .. i % glyphs.len + 1]);
        px = qx;
        py = qy;
    }
}

pub fn gloom(cv: Canvas, cx: f64, cy: f64, r: f64, amount: f64) void {
    for (0..cv.h) |yi| for (0..cv.w) |xi| {
        const x = f(xi);
        const y = f(yi);
        const d = std.math.hypot(x - cx, (y - cy) * 2.6) / r;
        if (d > 1) continue;
        const g = cv.cells[yi * cv.w + xi];
        if (g != 'g' and g != 'l') continue;
        if (d > 0.7 and !Canvas.keep_at(x, y, amount * (1 - d) / 0.3)) continue;
        cv.cells[yi * cv.w + xi] = if (g == 'g') 'n' else 'b';
    };
}

pub fn pool(cv: Canvas, c: usize, stage: usize, cx: f64) void {
    if (stage == 4) {
        gloom(cv, cx + 2, ground - 1, @min(44.0, 18 + f(c - reach[4]) * 1.8), 1.0);
    } else if (stage == 3 and c > 70) gloom(cv, cx + 2, ground - 1, @min(20.0, f(c - 70)), 1.0);
}

pub fn flash_of(stage: usize, t: usize, c: usize, x: f64, y: f64) ?fx.Tint {
    if (stage > 0 and c - reach[stage] < 2) return .{ .solid = 'W', .x = x, .y = y };
    return switch (stage) {
        0 => null,
        1 => if (t % 4 < 2) .{
            .ramp = "nbyW",
            .shift = 1,
            .x = x,
            .y = y,
            .radius = 4.5,
        } else null,
        2 => if (t % 2 == 0) .{ .ramp = "rosW", .x = x, .y = y, .radius = 99 } else .{
            .ramp = "rosW",
            .shift = 1,
            .x = x,
            .y = y,
            .radius = 5,
        },
        3 => if (t % 2 == 0) .{
            .ramp = "pieW",
            .shift = 1,
            .x = x,
            .y = y,
            .radius = 99,
        } else .{ .ramp = "pieW", .shift = 2, .x = x, .y = y, .radius = 7 },
        else => switch (t % 3) {
            0 => .{ .solid = 'W', .x = x, .y = y },
            1 => .{ .ramp = "nbyW", .shift = 1, .x = x, .y = y, .radius = 99 },
            else => .{ .ramp = "nbyW", .shift = 2, .x = x, .y = y, .radius = 9 },
        },
    };
}

fn trail(cv: Canvas, x: f64, y: f64, v: f64, g: u8) void {
    var d: f64 = 3;
    while (d < 3 + v * 1.2) : (d += 1) {
        if (!Canvas.keep_at(x - d, y, 1 - (d - 3) / (v * 1.2 + 1))) continue;
        cv.put(x - d, y, g);
    }
}

fn saw(cv: Canvas, x: f64, y: f64, k: usize, v: f64) void {
    const r: f64 = 5;
    for (1..3) |b| {
        const back = f(b) * @max(2.5, v * 0.45);
        fx.oval(cv, x - back, y, r, r, if (b == 1) 'b' else 'n', 0.5 - f(b) * 0.15);
    }
    cv.disc(x, y, r + 1, 'n', 1.0);
    cv.disc(x, y, r, 'b', 1.0);
    fx.loop(cv, x, y, r - 1.6, r - 1.6, 'y', 0, 0);
    for (0..3) |q| {
        const a = f(k) * 0.8 + f(q) * std.math.tau / 3;
        fx.ray(cv, x, y, a, r - 1.5, "Wy");
    }
    cv.disc(x, y, 1.2, 'W', 1.0);
    for (0..6) |q| {
        const a = f(k) * 0.8 + f(q) * std.math.tau / 6;
        cv.put(x + @cos(a) * (r + 1.6), y + @sin(a) * (r + 1.6), if (q == 0) 'W' else 'y');
        cv.put(x + @cos(a + 0.25) * (r + 0.8), y + @sin(a + 0.25) * (r + 0.8), 'y');
    }
}

fn fly(cv: Canvas, lv: usize, k: usize, x: f64, y: f64, v: f64) void {
    switch (lv) {
        1 => {
            trail(cv, x - 1, y, v, 's');
            fx.stamp(cv, if (k % 2 == 0) &pip_a else &pip_b, x, y, 1.0);
        },
        2 => saw(cv, x, y, k, v),
        3 => {
            comet(cv, x, y, k, 1.7, 14 + v * 3);
            for (0..10) |e| {
                const age = f((k + e * 2) % 7);
                cv.put(
                    x - 10 - age * 3.5 - f(e),
                    y + age * 0.9 + (noise(e, k) - 0.5) * 8,
                    if (e % 2 == 0) 's' else 'o',
                );
            }
        },
        4 => helix(cv, x, y, k, std.math.clamp(v, 3.0, 5.0)),
        else => {},
    }
}

fn end(cv: Canvas, lv: usize, k: usize, x: f64, y: f64) void {
    const kf = f(k);
    switch (lv) {
        1 => switch (k) {
            0 => {
                fx.star(cv, x, y, 4, 3, "Wso");
                cv.disc(x, y, 1.2, 'W', 1.0);
            },
            1, 2, 3, 4 => for (0..3) |q| {
                if (k < 3) fx.loop(
                    cv,
                    x,
                    y,
                    2 + kf * 1.5,
                    1.6 + kf * 1.2,
                    if (k == 1) 's' else 'o',
                    if (k == 2) 4 else 0,
                    0,
                );
                cv.put(x - 1 + f(q) * 1.5, y - 1 + kf * 1.2 + f(q % 2), if (k < 3) 's' else 'u');
            },
            else => {},
        },
        2 => switch (k) {
            0 => {
                cv.disc(x, y, 4, 'W', 1.0);
                fx.loop(cv, x, y, 6, 6, 'y', 0, 0);
            },
            1...7 => {
                fx.loop(
                    cv,
                    x,
                    y,
                    4 + kf * 2.5,
                    3 + kf * 2,
                    if (k < 3) 'y' else 'b',
                    if (k > 2) 6 else 0,
                    kf,
                );
                for (0..5) |q| {
                    const a = f(q) * std.math.tau / 5 + 0.4;
                    const d = 3 + kf * 2.4;
                    const sx = x + @cos(a) * d;
                    const sy = y + @sin(a) * d + 0.18 * kf * kf;
                    if (sy > ground) continue;
                    cv.line(
                        sx,
                        sy,
                        sx + @cos(a + 1.2) * 2,
                        sy + @sin(a + 1.2) * 2,
                        if (k < 4) "y" else "b",
                    );
                    cv.put(sx, sy, if (k < 3) 'W' else 'n');
                }
            },
            else => {},
        },
        3 => hit(cv, 3, k, x, y, 13),
        4 => hit(cv, 4, k, x, y, 14),
        else => top_shot.end(cv, k, x, y),
    }
}

pub fn standing(env: Env, lv: usize) ![]Canvas {
    const gun = try env.rig("cannon", Env.cyborg_spec);
    const brace = try env.rig("brace", Env.cyborg_spec);
    const out = try env.arena.alloc(Canvas, frames);
    const li = lv - 1;
    const rel = release_of(lv);
    const cx: f64 = 22;
    const aim = gun.mark("fist", 2, cx, ground);
    const mx = aim.x + 3;
    const my = aim.y - 0.5;
    const after = [_]usize{ 3, 3, 4, 4, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 7, 7 };
    const ol = open_len[li];
    const fl = flight[li];
    const kick = [5]f64{ 0, 0, 2, 3, 7 };
    for (out, 0..) |*cv, t| {
        cv.* = try env.canvas(7);
        var body_frame: usize = 0;
        var rig = gun;
        var bx = cx;
        var tint: ?fx.Tint = null;
        var cpt: [2]f64 = .{ 0, 0 };
        const charging = t >= start and t < rel;
        const c = if (t >= start) t - start else 0;
        const stage = if (charging) stage_at(c) else 0;
        if (charging) {
            rig = brace;
            body_frame = ((t - start) / 6) % 2;
            const m = brace.mark("fist", body_frame, cx, ground);
            cpt = .{ m.x + 2.5, m.y - 1 };
            tint = flash_of(stage, t, c, cpt[0], cpt[1]);
            pool(cv.*, c, stage, cx);
        } else if (t >= rel) {
            const a = t - rel;
            body_frame = if (a < after.len) after[a] else 0;
            const back = if (a < 3) f(a + 1) / 3 else if (a < 14) 1 else @max(
                0.0,
                1 - f(a - 13) / 8,
            );
            bx = cx - @round(kick[li] * back);
            if (lv >= 4 and a < 2) tint = .{
                .ramp = ramps[li],
                .shift = 1,
                .x = mx,
                .y = my,
                .radius = 6,
            };
            if (kick[li] >= 2 and a >= 1 and a < 6) fx.ragged(
                cv.*,
                bx + 6,
                ground - 1,
                1 + f(a) * 0.4,
                0.6,
                'u',
                a,
                0.8,
            );
        }
        if ((lv == 5 and t >= rel and t < rel + 3) or (lv == 4 and t == rel)) fx.dim(cv.*);
        fx.shade(cv.*, bx, ground + 1, 7);
        const k = if (t >= rel) t - rel else 0;
        const flying = t >= rel and k >= ol and k - ol <= fl;
        const j = if (flying) f(k - ol) else 0;
        const lead = [5]f64{ 2, 5, 6, 8, 15 };
        const sx = mx + lead[li] + travel(li, j);
        const v = if (flying and j > 0) travel(li, j) - travel(li, j - 1) else 0;
        if (flying and lv >= 3) fx.oval(cv.*, sx, ground, 2 + f(lv), 1.2, 'n', 0.55);
        cv.remap = if (charging) &maps[stage] else &maps[li];
        if (charging) aura_of(cv.*, rig, body_frame, bx, ground, t, stage);
        fx.body(cv.*, rig, body_frame, bx, ground, tint);
        if (charging) charge(cv.*, t, c, stage, cpt[0], cpt[1], cx, ground);
        if (t >= rel) {
            if (k < ol) {
                if (lv == 5) top_shot.swell(
                    cv.*,
                    k,
                    mx + lead[li],
                    my,
                ) else open(cv.*, lv, k, mx, my, t);
            } else if (k - ol < fl) {
                if (lv == 5) top_shot.fly(cv.*, k, sx, my, v) else fly(cv.*, lv, k, sx, my, v);
            } else {
                end(cv.*, lv, k - ol - fl, mx + lead[li] + range[li], my);
            }
        }
        cv.remap = null;
    }
    return out;
}

const pip_a = [_][]const u8{
    "..ooss.",
    ".osssWs",
    "osWWWWs",
    ".osssWs",
    "..ooss.",
};
const pip_b = [_][]const u8{
    "...oss.",
    "ooosWWs",
    "..osWWs",
    "...oss.",
};

fn open(cv: Canvas, level: usize, k: usize, x: f64, y: f64, t: usize) void {
    const kf = f(k);
    switch (level) {
        1 => if (k == 0) {
            fx.star(cv, x, y, 4, 3, "Wso");
            cv.disc(x, y, 1.2, 'W', 1.0);
        } else {
            fx.loop(cv, x + 1, y, 3, 3, 's', 0, 0);
            cv.put(x + 1, y, 'W');
        },
        2 => {
            fx.loop(
                cv,
                x + 2,
                y,
                4 + kf * 3,
                4 + kf * 3,
                if (k == 0) 'W' else 'y',
                if (k == 1) 6 else 0,
                kf,
            );
            fx.oval(cv, x + 2, y, 3.5 - kf, 4.5 - kf, 'y', 1.0);
            fx.oval(cv, x + 2, y, 2.2 - kf * 0.5, 3 - kf, 'W', 1.0);
            fx.star(cv, x + 2, y, 7 - kf * 2, 5 - kf, "Wy");
        },
        3 => {
            for (0..8) |r| {
                const a = f(r) * std.math.tau / 8 + kf * 0.4;
                fx.ray(cv, x + 1, y, a, 6 + kf * 4 + f(r % 2) * 3, "Wso");
            }
            fx.ragged(cv, x + 1, y, 3.5 + kf * 2.2, 1.2, 'o', t, 1.0);
            fx.orb(cv, x + 1, y, 1.5 + kf, "sW", 0);
        },
        4 => {
            const w = 6 + kf * 3;
            fx.ray(cv, x, y, -0.7, w, "Wei");
            fx.ray(cv, x, y, 0.7, w, "Wei");
            fx.ray(cv, x, y, std.math.pi - 0.7, w * 0.6, "ei");
            fx.ray(cv, x, y, std.math.pi + 0.7, w * 0.6, "ei");
            fx.loop(cv, x + 2, y, 4 + kf * 3, 3 + kf * 3, 'i', if (k > 0) 6 else 0, 0);
            fx.orb(cv, x + 1, y, 4 - kf * 0.8, "pieW", 0);
            if (k >= 1) {
                fx.orb(cv, x + 3 + kf, y - kf * 2.5, 3, "pieW", 0.6);
                fx.orb(cv, x + 3 + kf, y + kf * 2.5, 2.4, "pi", 0);
            }
        },
        else => {
            const r = 4 + kf * 2;
            for (0..8) |q| {
                const a = f(q) * std.math.tau / 8 + kf * 0.25;
                fx.ray(cv, x + 2, y, a, r + 6 + f(q % 2) * 5, "Wyb.");
            }
            fx.loop(cv, x + 2, y, r + 3, r + 3, 'y', if (k > 0) 8 else 0, 0);
            fx.orb(cv, x + 2, y, r, "byWW", 1);
        },
    }
}

fn comet(cv: Canvas, x: f64, y: f64, k: usize, s: f64, tail: f64) void {
    var d: f64 = 1;
    while (d <= tail) : (d += 1) {
        const t = d / tail;
        const h = s * 3.8 * std.math.pow(f64, 1 - t, 0.7) + (noise(
            @intFromFloat(d),
            k,
        ) - 0.5) * 1.6;
        var dy = -h;
        while (dy <= h) : (dy += 1) {
            const e = @abs(dy) / @max(h, 0.6);
            const g: u8 = if (e < 0.3 and d < 6)
                'W'
            else if (e < 0.55) 's' else if (e < 0.85) 'o' else 'r';
            if (t > 0.6 and !Canvas.keep_at(x - d, y + dy, 1.4 - t)) continue;
            cv.put(x - d, y + dy, g);
        }
    }
    fx.ragged(cv, x, y, s * 4.2, 0.9, 'r', k, 1.0);
    cv.disc(x + 0.5, y, s * 3.3, 'o', 1.0);
    cv.disc(x + 1, y, s * 2.3, 's', 1.0);
    cv.disc(x + 1.5, y, s * 1.2, 'W', 1.0);
}

fn helix_pos(x: f64, y: f64, k: f64, o: usize) [3]f64 {
    const ph = k * 0.8 + f(o) * std.math.pi;
    return .{ x, y + @sin(ph) * 10, @cos(ph) };
}

fn helix(cv: Canvas, x: f64, y: f64, k: usize, sp: f64) void {
    var d: f64 = 0;
    while (d < 30) : (d += 1) {
        const h = 5.4 * std.math.pow(
            f64,
            1 - d / 30,
            0.7,
        ) + (noise(@intFromFloat(d), k) - 0.5) * 1.2;
        var dy = -h;
        while (dy <= h) : (dy += 1) {
            const e = @abs(dy) / @max(h, 0.5);
            cv.put(
                x - d,
                y + dy,
                if (e < 0.4 and d < 8) 'W' else if (e < 0.7) 'e' else if (e < 0.9) 'i' else 'p',
            );
        }
    }
    fx.orb(cv, x + 1, y, 4.6, "pieW", 1.2);
    var j: usize = 12;
    while (j >= 1) : (j -= 1) {
        for (0..2) |o| {
            const p = helix_pos(x - f(j) * sp * 0.4, y, f(k) - f(j) * 0.4, o);
            const q = helix_pos(x - f(j - 1) * sp * 0.4, y, f(k) - f(j - 1) * 0.4, o);
            if (j > 9 and !Canvas.keep_at(p[0], p[1], 0.5)) continue;
            if (j < 7) {
                cv.line(p[0], p[1], q[0], q[1], "ii");
                cv.line(p[0], p[1], q[0], q[1], if (j < 4) "W" else "e");
            } else cv.line(p[0], p[1], q[0], q[1], "p");
        }
    }
    const a = helix_pos(x, y, f(k), 0);
    const b = helix_pos(x, y, f(k), 1);
    if (@abs(a[1] - b[1]) > 3) {
        const top = @min(a[1], b[1]);
        const bot = @max(a[1], b[1]);
        var yy = top + 2;
        while (yy < bot - 1) : (yy += 1) {
            const jx = (noise(@intFromFloat(yy + 40), k) - 0.5) * 3;
            cv.put(x + 1 + jx, yy, if (noise(k, @intFromFloat(yy + 40)) > 0.5) 'W' else 'e');
        }
    } else fx.star(cv, x + 1, y, 6, 4, "We");
    const back = if (a[2] < b[2]) a else b;
    const fore = if (a[2] < b[2]) b else a;
    fx.orb(cv, back[0], back[1], 5.0, "pie", 0.6);
    fx.orb(cv, fore[0], fore[1], 6.6, "pieW", 1.4);
    for (0..6) |m| {
        const age = f((k + m * 3) % 8);
        cv.put(
            x - 6 - age * 3 - f(m),
            y + (noise(m, k / 2) - 0.5) * (8 + age * 2),
            if (m % 2 == 0) 'W' else 'e',
        );
    }
}

pub fn hit(cv: Canvas, level: usize, k: usize, x: f64, y: f64, seed: usize) void {
    const kf = f(k);
    switch (level) {
        1 => switch (k) {
            0 => {
                fx.star(cv, x - 2, y, 4, 3, "Wso");
                cv.disc(x - 2, y, 1.3, 'W', 1.0);
            },
            1, 2 => {
                for (0..5) |q| {
                    const a = -std.math.pi * (0.15 + 0.7 * f(q) / 4) + std.math.pi;
                    const d = 2 + kf * 2;
                    cv.put(
                        x - 2 + @cos(a) * d,
                        y + @sin(a) * d + kf * 0.5,
                        if (k == 1) 's' else 'o',
                    );
                }
            },
            else => {},
        },
        2 => switch (k) {
            0, 1 => {
                fx.oval(cv, x - 3, y, 2 - kf, 5, 'b', 1.0);
                fx.oval(cv, x - 3, y, 1, 3.5, 'W', 1.0);
                for (0..7) |q| {
                    const a = -std.math.pi * (0.55 + 0.4 * noise(q, seed + k));
                    const d = 2 + noise(seed, q + k) * 6;
                    fx.ray(cv, x - 3, y - 2, a, d, "Wy");
                }
            },
            2, 3, 4 => {
                const s = kf - 2;
                fx.loop(
                    cv,
                    x,
                    y,
                    4 + s * 3,
                    4 + s * 2.5,
                    if (k == 2) 'W' else 'y',
                    if (k == 4) 6 else 0,
                    s,
                );
                for (0..4) |q| {
                    const a = f(q) * std.math.tau / 4 + 0.6;
                    const d = 3 + s * 3.5;
                    fx.ray(cv, x + @cos(a) * d, y + @sin(a) * d, a, 2.5, if (k < 4) "Wy" else "b");
                }
            },
            else => {},
        },
        3 => switch (k) {
            0 => {
                cv.disc(x, y, 10, 's', 1.0);
                cv.disc(x, y, 7, 'W', 1.0);
            },
            1, 2, 3 => {
                fx.ragged(cv, x, y, 9 + kf * 2.6, 2.6, 'r', seed + k, 1.0);
                fx.ragged(cv, x, y, 7 + kf * 2, 2.2, 'o', seed + k + 9, 1.0);
                fx.ragged(cv, x, y, 4 + kf * 1.2, 1.4, 's', seed + k + 3, 1.0);
                if (k == 1) cv.disc(x, y, 2.4, 'W', 1.0);
                fx.loop(
                    cv,
                    x,
                    ground - 1,
                    6 + kf * 5,
                    1.6 + kf,
                    if (k < 3) 'o' else 'r',
                    if (k > 1) 6 else 0,
                    0,
                );
                embers(cv, x, y, kf, 14, seed);
            },
            4, 5, 6, 7, 8 => {
                const s = kf - 3;
                fx.ragged(
                    cv,
                    x - 1,
                    y - 3 - s * 2.4,
                    5 + s * 1.2,
                    1.6,
                    'u',
                    seed + 4,
                    1.0 - s * 0.16,
                );
                fx.ragged(
                    cv,
                    x + 4,
                    y - 6 - s * 3,
                    4 + s * 0.8,
                    1.3,
                    'w',
                    seed + 5,
                    0.9 - s * 0.18,
                );
                if (k < 7) fx.ragged(cv, x, y, 4.5 - s * 0.7, 1.2, 'o', seed + k, 0.75);
                embers(cv, x, y, kf, 14, seed);
            },
            else => {},
        },
        4 => switch (k) {
            0 => {
                cv.disc(x, y, 7, 'e', 1.0);
                cv.disc(x, y, 5, 'W', 1.0);
                fx.star(cv, x, y, 21, 15, "WWei");
            },
            1, 2, 3, 4, 5, 6 => {
                if (k < 4) {
                    fx.ragged(cv, x, y, 12 - kf * 1.5, 2.8, 'p', seed + k, 1.0);
                    fx.ragged(cv, x, y, 9.5 - kf * 1.5, 2.2, 'i', seed + k + 7, 1.0);
                    fx.ragged(cv, x, y, 6 - kf, 1.6, 'e', seed + k + 3, 1.0);
                }
                fx.loop(
                    cv,
                    x,
                    y,
                    6 + kf * 4.4,
                    4.5 + kf * 3.2,
                    if (k < 3) 'e' else 'i',
                    if (k > 2) 7 else 0,
                    0,
                );
                fx.loop(
                    cv,
                    x,
                    ground - 1,
                    6 + kf * 5,
                    1.5 + kf * 0.8,
                    if (k < 3) 'e' else 'p',
                    if (k > 2) 7 else 0,
                    0,
                );
                if (k < 5) fx.loop(cv, x, y, 3 + kf * 2.2, 2 + kf * 1.5, 'p', 5, kf);
                const sw = 13 - kf * 2.2;
                if (sw > 1) fx.star(cv, x, y, sw, sw * 0.7, "Wei");
                if (k < 3) cv.disc(x, y, 3 - kf, 'W', 1.0);
                for (0..6) |q| {
                    const a = f(q) * std.math.tau / 6 + 0.5;
                    const d = 5 + kf * 4.6;
                    const px = x + @cos(a) * d;
                    const py = y + @sin(a) * d * 0.8;
                    if (k < 5) {
                        fx.hoop(cv, px, py, if (k < 3) 'e' else 'i');
                        fx.hoop(cv, px, py, 'i');
                        cv.put(px, py, if (k < 3) 'W' else 'e');
                    } else cv.put(px, py, 'p');
                }
                for (0..8) |m| {
                    const a = noise(m, seed) * std.math.tau;
                    const d = 4 + kf * (2 + noise(seed, m) * 2);
                    if (k > 1) cv.put(
                        x + @cos(a) * d,
                        y + @sin(a) * d * 0.7 - kf * 0.6,
                        if (m % 2 == 0) 'e' else 'p',
                    );
                }
            },
            else => {},
        },
        else => {
            switch (k) {
                0 => {
                    cv.disc(x, y, 10, 'y', 1.0);
                    cv.disc(x, y, 8, 'W', 1.0);
                    for (0..8) |q| fx.ray(cv, x, y, f(q) * std.math.tau / 8 + 0.2, 20, "WWy");
                },
                1...10 => {
                    const s = kf;
                    fx.loop(
                        cv,
                        x,
                        y + 2,
                        6 + s * 4,
                        3 + s * 1.8,
                        if (k < 4) 'W' else 'y',
                        if (k > 5) 9 else 0,
                        0,
                    );
                    if (k >= 2) fx.loop(
                        cv,
                        x,
                        y + 2,
                        4 + (s - 1) * 3,
                        2 + (s - 1) * 1.3,
                        prism[k % prism.len],
                        7,
                        s,
                    );
                    if (k < 4) {
                        cv.disc(x, y, 8 - s * 2, 'y', 1.0);
                        cv.disc(x, y, 6 - s * 2, 'W', 1.0);
                    }
                    sparks(cv, x, y, s, 14, seed);
                },
                else => {},
            }
        },
    }
}

fn embers(cv: Canvas, x: f64, y: f64, kf: f64, n: usize, seed: usize) void {
    for (0..n) |e| {
        const a = -std.math.pi * (0.1 + 0.8 * noise(e, seed));
        const v = 1.6 + noise(seed, e) * 1.8;
        const ex = x + @cos(a) * v * kf * 1.4;
        const ey = y + @sin(a) * v * kf + 0.25 * kf * kf;
        if (ey > ground) continue;
        cv.put(
            ex,
            ey,
            if ((e + @as(usize, @intFromFloat(kf))) % 3 == 0) 'W' else if (e % 2 == 0) 's' else 'o',
        );
    }
}

fn sparks(cv: Canvas, x: f64, y: f64, kf: f64, n: usize, seed: usize) void {
    for (0..n) |e| {
        const a = -std.math.pi * (0.05 + 0.9 * noise(e, seed));
        const v = 2 + noise(seed, e) * 2.2;
        const ex = x + @cos(a) * v * kf * 1.4;
        const ey = y + @sin(a) * v * kf + 0.25 * kf * kf;
        if (ey > ground) continue;
        const g = if (e % 3 == 0) 'W' else prism[(e + @as(usize, @intFromFloat(kf))) % prism.len];
        cv.put(ex, ey, g);
        if (kf < 4) cv.put(ex - @cos(a), ey - @sin(a), g);
    }
}
