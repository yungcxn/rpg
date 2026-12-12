//! the punch form's strip frames

const std = @import("std");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const fx = @import("fx.zig");
const cannon = @import("cannon.zig");
const charge = @import("cannon/charge.zig");

pub const width = 180;
const lunge = [5]f64{ 10, 18, 28, 40, 54 };
const lunge_len = [5]usize{ 2, 3, 4, 5, 6 };

const clod = [_][]const u8{
    "...kkkkk...",
    "..kussouk..",
    ".kuoosoouk.",
    "kuoouuoouuk",
    "kuuoouuuowk",
    "kwuuuuuwwwk",
    ".kwwuuwwwk.",
    "..kkkkkkk..",
};

const stone = [_][]const u8{
    "....kkkkkk.....",
    "...kbyyyybkk...",
    "..kbyWyyybbbk..",
    ".kbyyyybbbbbnk.",
    ".kbyybbbbbbbnk.",
    "kbbybbbnbbbbnnk",
    "kbbbbbbbnbbbnnk",
    "kbbbbbbbbnbnnnk",
    "knbbbbbbbbnnnnk",
    "knnbbbbbbnnnnnk",
    ".knnnbbnnnnnnk.",
    "..kkkkkkkkkkk..",
};

const ore = [_][]const u8{
    "......kkkkkkk......",
    "....kknnnnnwnkk....",
    "...knnbnnnnnwwnk...",
    "..knbbnnienwwwwnk..",
    "..knbnnnieiwnwwwk..",
    ".knnnnnnpiwwnnnwnk.",
    ".knnnwnnnpnnnieennk",
    "knnnwwwnnnnnipWinnk",
    "knnwwwpnnnnnnpinwnk",
    "knnwwpienwnnnnnwwnk",
    "knnwnpeinnwwnnnwwnk",
    "kknnnnpnnnwwwnnnnkk",
    ".kknnnnnnnnnnnnnkk.",
    "..kkkkkkkkkkkkkkk..",
};

const fist_big = [_][]const u8{
    "....nnnnnnnnn...",
    "...nyWWbyWWbWn..",
    "..nyyWWbyWWbWWn.",
    ".nyyyyybyyybyyWn",
    ".nbbbbbbbbbbbbyn",
    "nyyWWbyyWWbyWWyn",
    "nyyyWbyyyWbyyWyn",
    "nyyyybyyyybyyyyn",
    ".nbbbbbbbbbbbbn.",
    ".nyyWWWWyyn.....",
    "..nbbbbbbn......",
    "...nnnnnn.......",
};

fn tier_rows(tier: usize) []const []const u8 {
    return switch (tier) {
        1 => &clod,
        2 => &stone,
        else => &ore,
    };
}

fn breaks(lv: usize) bool {
    return lv % 2 == 1;
}

fn shatter(
    cv: Canvas,
    rows: []const []const u8,
    left: f64,
    top: f64,
    ix: f64,
    iy: f64,
    kf: f64,
    cell: usize,
    power: f64,
    seed: usize,
) void {
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (g == '.') continue;
        const ci = i / cell;
        const cj = j / cell;
        const ccx = left + fx.float(ci * cell) + fx.float(cell) / 2;
        const ccy = top + fx.float(cj * cell) + fx.float(cell) / 2;
        var dx = ccx - ix;
        var dy = ccy - iy - 3;
        const len = @max(1.0, std.math.hypot(dx, dy));
        dx /= len;
        dy /= len;
        const v = power * (0.5 + fx.noise(ci + 7, cj + seed));
        const up = -1.2 - fx.noise(cj, ci + seed) * 1.5;
        const px = left + fx.float(i) + dx * v * kf;
        var py = top + fx.float(j) + (dy * v + up) * kf + 0.32 * kf * kf;
        if (py > fx.ground) py = fx.ground - fx.float(j % 2);
        cv.put(px, py, g);
    };
}

fn crack(cv: Canvas, x: f64, y: f64, grow: f64, seed: usize) void {
    for (0..3) |b| {
        var px = x;
        var py = y;
        const dir = -0.9 + fx.float(b) * 0.9;
        var d: f64 = 0;
        while (d < grow) : (d += 1) {
            px += @cos(dir) + (fx.noise(@intFromFloat(d), b + seed) - 0.5) * 1.2;
            py += @sin(dir) + (fx.noise(b + seed, @intFromFloat(d)) - 0.5) * 1.4;
            cv.put(px, py, 'k');
        }
    }
}

fn dust(cv: Canvas, x: f64, kf: f64, ramp: []const u8, n: usize, seed: usize) void {
    if (kf > 9) return;
    for (0..n) |p| {
        const side: f64 = if (p % 2 == 0) 1 else -1;
        const dx = side * (2 + kf * (1.0 + fx.noise(p, seed)));
        const grow = if (kf < 4) kf else 8 - kf;
        const r = @max(0.0, 1.2 + grow * 0.5 + fx.noise(seed, p) * 0.8);
        if (r < 0.7) continue;
        fx.ragged(
            cv,
            x + dx,
            fx.ground - r * 0.7 - kf * 0.4,
            r,
            0.7,
            ramp[p % ramp.len],
            seed + p,
            1.0,
        );
    }
}

// FIXME: drive is 286 lines (to impact at ~442) in a 547 line file: its stages (lunge, fist,
// shatter, dust) as functions a reader can hold
fn drive(cv: Canvas, lv: usize, k: usize, x: f64, y: f64, back: bool) void {
    const kf = fx.float(k);
    switch (lv) {
        1 => if (back) {
            for (0..2) |l| cv.line(
                x - 13 + fx.float(l) * 2,
                y - 1 + fx.float(l) * 3,
                x - 4,
                y - 1 + fx.float(l) * 3,
                "W",
            );
        } else if (k <= 1) fx.star(cv, x + 2, y, 3, 2, "Ws"),
        2 => if (back) {
            for (0..3) |l| cv.line(
                x - 15 + fx.float(l) * 2,
                y - 3 + fx.float(l) * 3,
                x - 4,
                y - 3 + fx.float(l) * 3,
                if (l == 1) "W" else "y",
            );
        } else {
            fx.loop(cv, x + 1, y, 4, 4, 'y', 0, kf);
            fx.loop(cv, x + 2, y, 2.5, 3, 'W', 4, kf);
            cv.put(x + 3, y, 'W');
        },
        3 => if (back) {
            var d: f64 = 0;
            while (d < 24) : (d += 1) {
                const h = 5.5 * (1 - d / 24) + (fx.noise(@intFromFloat(d), k) - 0.5) * 1.8;
                var dy = -h;
                while (dy <= h) : (dy += 1) {
                    const e = @abs(dy) / @max(h, 0.5);
                    cv.put(
                        x - 1 - d,
                        y + dy,
                        if (e < 0.35 and d < 5)
                            'W'
                        else if (e < 0.6) 's' else if (e < 0.85) 'o' else 'r',
                    );
                }
            }
        } else {
            fx.ragged(cv, x + 2, y, 4.6, 1.0, 'r', k, 1.0);
            cv.disc(x + 2.5, y, 3.4, 'o', 1.0);
            cv.disc(x + 3, y, 2.0, 's', 1.0);
            cv.put(x + 3, y, 'W');
        },
        4 => if (back) {
            for (0..4) |r| {
                const rx = x - 3 - fx.float(r) * 5 - kf * 1.5;
                fx.loop(
                    cv,
                    rx,
                    y,
                    1.8,
                    5 + fx.float(r) * 1.8,
                    if (r == 0) 'e' else if (r == 1) 'i' else 'p',
                    0,
                    0,
                );
            }
            cv.line(x - 26, y, x - 4, y, "e");
            cv.line(x - 20, y - 3, x - 6, y - 3, "i");
            cv.line(x - 20, y + 3, x - 6, y + 3, "i");
        } else {
            var d: f64 = 0;
            while (d < 18) : (d += 1) {
                const h = 7 * (1 - d / 18);
                var dy = -h;
                while (dy <= h) : (dy += 1) {
                    const band = @mod(dy + d * 0.8 + kf * 2, 4);
                    const g: u8 = if (@abs(dy) > h - 1)
                        'p'
                    else if (band < 1.5) 'e' else if (band < 3) 'i' else 'W';
                    cv.put(x + 2 + d, y + dy, g);
                }
            }
        },
        else => if (back) {
            for (0..4) |r| {
                const rx = x - 5 - fx.float(r) * 6;
                fx.loop(
                    cv,
                    rx,
                    y,
                    2.4,
                    7 + fx.float(r) * 2.6,
                    if (r == 0) 'W' else 'y',
                    if (r >= 2) 5 else 0,
                    kf,
                );
            }
            for (0..6) |l| cv.line(
                x - 40,
                y - 10 + fx.float(l) * 4,
                x - 8,
                y - 10 + fx.float(l) * 4,
                if (l % 2 == 0) "W" else "y",
            );
            for (0..3) |g| {
                const behind = fx.float(3 - g) * 6;
                fx.stamp(cv, &fist_big, x + 9 - behind, y, 0.25 + fx.float(g) * 0.15);
            }
        } else {
            if (k < 4) for (0..3) |r| {
                const rr = 6 + fx.float(r) * 3 + kf * 3;
                fx.loop(
                    cv,
                    x + 14 + fx.float(r) * 3 + kf * 2,
                    y,
                    rr * 0.35,
                    rr,
                    if (r == 0) 'W' else 'y',
                    if (r == 2) 6 else 0,
                    0,
                );
            };
            fx.stamp(cv, &fist_big, x + 9, y, 1.0);
        },
    }
}

pub fn level(env: Env, lv: usize) ![]Canvas {
    const rig = try env.rig("punch", Env.cyborg_spec);
    const out = try env.arena.alloc(Canvas, cannon.frames);
    const li = lv - 1;
    const rel = cannon.release_of(lv);
    const cx: f64 = 24;
    const n = lunge_len[li];
    const tier: usize = switch (lv) {
        1 => 1,
        2, 3 => 2,
        else => 3,
    };
    const rows = tier_rows(tier);
    const contact = rig.mark("fist", 5, cx + lunge[li], fx.ground);
    const rw = fx.float(rows[0].len);
    const rh = fx.float(rows.len);
    const left = @round(contact.x + 2);
    const top = fx.ground - rh + 1;
    const after = [_]usize{ 5, 5, 6, 6, 6, 6, 6, 6, 7, 7, 8, 8, 9, 9 };
    const ramp = cannon.ramps[li];
    for (out, 0..) |*cv, t| {
        cv.* = try env.canvas(5);
        const charging = t >= cannon.start and t < rel;
        const c = if (t >= cannon.start) t - cannon.start else 0;
        const stage = if (charging) cannon.stage_at(c) else 0;
        var frame: usize = 0;
        var bx = cx;
        var gy = fx.ground;
        var tint: ?fx.Tint = null;
        const a = if (t >= rel) t - rel else 0;
        const lunging = t >= rel and a + 1 < n;
        if (charging) {
            frame = @min(3, stage);
            for (cannon.reach[1..], 1..) |r, s| {
                if (s <= stage and c >= r and c - r < 2) gy += 1;
            }
            charge.pool(cv.*, c, stage, cx);
        } else if (t >= rel) {
            const u = @min(1.0, fx.float(a + 1) / fx.float(n));
            const go = std.math.pow(f64, u, 1.8);
            if (lunging) {
                frame = 4;
            } else {
                const b = a + 1 - n;
                frame = if (b < after.len) after[b] else 0;
            }
            bx = cx + lunge[li] * go;
            const b = if (a + 1 >= n) a + 1 - n else 0;
            if (!breaks(lv) and a + 1 >= n and b >= 1 and b < 10) bx -= @min(
                3.0,
                fx.float(b) * 1.5,
            );
        }
        const fist = rig.mark("fist", frame, bx, gy);
        if (charging) tint = charge.flash_of(stage, t, c, fist.x, fist.y);
        const struck = t >= rel + n;
        const k = if (struck) t - rel - n else 0;
        const kf = fx.float(k);
        const ix = left;
        const iy = contact.y;
        if (!struck) {
            fx.stamp(cv.*, rows, left + rw / 2, top + rh / 2, 1.0);
        } else if (breaks(lv)) {
            if (k == 0) {
                fx.stamp(cv.*, rows, left + rw / 2 + 1, top + rh / 2, 1.0);
                fx.stamp_solid(cv.*, rows, left + rw / 2 + 1, top + rh / 2, 'W');
            } else {
                const power = [5]f64{ 1.6, 0, 2.4, 0, 3.4 };
                const cell: usize = if (lv == 5) 3 else 4;
                shatter(cv.*, rows, left, top, ix, iy, kf, cell, power[li], 3);
                dust(
                    cv.*,
                    left + rw / 2,
                    kf,
                    if (tier == 1) "uws" else if (tier == 2) "byn" else "pnw",
                    4 + lv,
                    5,
                );
            }
        } else {
            fx.stamp(
                cv.*,
                rows,
                left + rw / 2 + (if (k == 0) @as(f64, 1) else 0),
                top + rh / 2,
                1.0,
            );
            crack(cv.*, ix + 1, iy, @min(rw * 0.7, 3 + kf * 2), 4);
            if (k < 8) for (0..3) |p| {
                cv.put(
                    ix - 1 - fx.float(p) - kf * 0.5,
                    iy + kf * 1.2 + fx.float(p) * 0.3 - (if (k < 2) @as(f64, 2) else 0),
                    rows[3][2 + p],
                );
            };
            if (k < 6) dust(cv.*, left - 1, kf, if (tier == 2) "by" else "pn", 2, 6);
        }
        if (charging) {
            for (cannon.reach[1..], 1..) |r, s| {
                if (s > stage or c < r or c - r > 7) continue;
                const p = fx.float(c - r);
                const vx = bx - 7 - p * 0.6;
                const vy = gy - 13 - p * 1.6;
                fx.ragged(
                    cv.*,
                    vx,
                    vy,
                    1.2 + p * 0.45,
                    0.6,
                    if (p < 2) 'W' else 'y',
                    s + c,
                    @max(0.15, 1 - p * 0.13),
                );
                fx.ragged(
                    cv.*,
                    vx - 2,
                    vy + 2,
                    0.8 + p * 0.3,
                    0.4,
                    'W',
                    s + c + 9,
                    @max(0.1, 0.8 - p * 0.12),
                );
            }
            if (stage >= 3) {
                fx.oval(cv.*, bx + 4, fx.ground, 6 + fx.float(stage) * 2, 1.2, 'k', 0.35);
                for (0..stage * 2) |p| {
                    const lift = @mod(fx.float(c) * 0.5 + fx.noise(p, 3) * 9, 9);
                    cv.put(
                        bx - 10 + fx.noise(p, 1) * 26,
                        fx.ground - lift,
                        if (p % 2 == 0) 'u' else 'w',
                    );
                }
            }
        }
        if (t >= rel and lv >= 3 and a < n + 3) {
            const ghosts: usize = lv - 1;
            for (1..ghosts + 1) |g| {
                const back = fx.float(g) * lunge[li] / fx.float(ghosts + 1);
                const gx = bx - back;
                if (gx < cx) continue;
                const fade = if (a + 1 >= n) fx.float(a + 2 - n) * 0.2 else 0;
                const keep = 0.75 - fx.float(g) * 0.12 - fade;
                if (keep > 0.1) fx.ghost(cv.*, rig, 4, gx, fx.ground, ramp[@min(2, g)], keep);
            }
        }
        if ((lv == 5 and struck and k < 2) or (lv == 4 and struck and k == 0)) fx.dim(cv.*);
        fx.shade(cv.*, bx, fx.ground + 1, 7);
        const da = if (a + 1 >= n) a + 1 - n else 0;
        cv.remap = &cannon.maps[li];
        if (t >= rel and da < 8) drive(cv.*, lv, da, fist.x, fist.y, true);
        if (charging) cv.remap = &cannon.maps[stage];
        if (charging) cannon.aura_of(cv.*, rig, frame, bx, gy, t, stage);
        fx.body(cv.*, rig, frame, bx, gy, tint);
        if (charging) for (0..stage + 1) |p| {
            cv.put(
                fist.x - 1 + fx.float(p % 3),
                fist.y - 2 - fx.float(p / 3),
                if (p == stage and t % 2 == 0) 'W' else cannon.ramps[stage][2],
            );
        };
        if (charging) charge.charge(cv.*, t, c, stage, fist.x, fist.y, bx, fx.ground);
        cv.remap = &cannon.maps[li];
        if (t >= rel and da < 8) drive(cv.*, lv, da, fist.x, fist.y, false);
        if (struck and k < 14) impact(cv.*, lv, k, ix, iy);
        cv.remap = null;
    }
    return out;
}

fn impact(cv: Canvas, lv: usize, k: usize, x: f64, y: f64) void {
    const kf = fx.float(k);
    switch (lv) {
        1 => if (k < 2) fx.star(cv, x, y, 3 + kf, 2 + kf, "Ws"),
        2 => if (k < 4) {
            fx.loop(
                cv,
                x,
                y,
                3 + kf * 2.5,
                3 + kf * 2,
                if (k < 2) 'W' else 'y',
                if (k > 1) 5 else 0,
                0,
            );
            if (k < 2) fx.star(cv, x, y, 5, 4, "Wy");
        },
        3 => if (k < 7) {
            if (k < 2) {
                cv.disc(x, y, 8 - kf * 1.5, 's', 1.0);
                cv.disc(x, y, 5 - kf * 1.5, 'W', 1.0);
            }
            if (k < 4) fx.ragged(cv, x, y - 2 - kf, 5 + kf * 1.5, 1.6, 'r', k + 3, 1.0 - kf * 0.2);
            fx.loop(
                cv,
                x,
                y,
                5 + kf * 4,
                5 + kf * 3.4,
                if (k < 2) 's' else 'o',
                if (k > 2) 6 else 0,
                0,
            );
            fx.loop(
                cv,
                x,
                fx.ground - 1,
                5 + kf * 4,
                1.4 + kf * 0.8,
                if (k < 3) 'o' else 'r',
                if (k > 2) 6 else 0,
                0,
            );
        },
        4 => if (k < 8) {
            if (k < 2) fx.star(cv, x, y, 18, 12, "WWei");
            if (k < 2) cv.disc(x, y, 5 - kf * 2, 'W', 1.0);
            fx.loop(
                cv,
                x,
                y,
                5 + kf * 4.4,
                5 + kf * 3.4,
                if (k < 3) 'e' else 'i',
                if (k > 2) 7 else 0,
                0,
            );
            if (k > 0) fx.loop(cv, x, y, 3 + kf * 3.2, 3 + kf * 2.4, 'p', 5, kf);
            fx.loop(
                cv,
                x,
                fx.ground - 1,
                6 + kf * 5,
                1.5 + kf * 0.8,
                if (k < 3) 'e' else 'p',
                if (k > 2) 7 else 0,
                0,
            );
        },
        else => {
            if (k < 2) {
                cv.disc(x + 3, y, 15 - kf * 3, 'y', 1.0);
                cv.disc(x + 3, y, 11 - kf * 3, 'W', 1.0);
            }
            if (k < 4) for (0..12) |q| fx.ray(
                cv,
                x + 3,
                y,
                fx.float(q) * std.math.tau / 12 + 0.3,
                22 + kf * 5,
                if (q % 2 == 0) "WWyb" else "Wy",
            );
            fx.loop(
                cv,
                x + 3,
                fx.ground - 2,
                8 + kf * 6.5,
                2.5 + kf * 1.6,
                if (k < 4) 'W' else 'y',
                if (k > 6) 9 else 0,
                0,
            );
            if (k > 1) fx.loop(cv, x + 3, fx.ground - 2, 5 + kf * 4.5, 1.8 + kf * 1.2, 'e', 7, kf);
            if (k > 2 and k < 10) fx.loop(
                cv,
                x + 3,
                y,
                10 + kf * 4,
                9 + kf * 3.5,
                'b',
                13,
                kf * 0.2,
            );
        },
    }
}
