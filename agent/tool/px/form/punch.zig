//! the punch form's strip frames

const std = @import("std");
const palette = @import("palette");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const FormStrip = @import("Strip.zig");
const FormRig = @import("Rig.zig");
const form_fx = @import("fx.zig");
const cannon = @import("cannon.zig");
const charge = @import("cannon/charge.zig");

pub const width = 180;
const lunge = [5]f64{ 10, 18, 28, 40, 54 };
const lunge_len = [5]usize{ 2, 3, 4, 5, 6 };

const clod = Canvas.rows(&.{
    "...kkkkk...",
    "..kussouk..",
    ".kuoosoouk.",
    "kuoouuoouuk",
    "kuuoouuuowk",
    "kwuuuuuwwwk",
    ".kwwuuwwwk.",
    "..kkkkkkk..",
});

const stone = Canvas.rows(&.{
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
});

const ore = Canvas.rows(&.{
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
});

const fist_big = Canvas.rows(&.{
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
});

fn tier_rows(tier: usize) []const []const u8 {
    return switch (tier) {
        1 => clod,
        2 => stone,
        else => ore,
    };
}

fn breaks(level: usize) bool {
    return level % 2 == 1;
}

fn shatter(
    canvas: Canvas,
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
        if (g == @backingInt(palette.Color.clear)) continue;
        const ci = i / cell;
        const cj = j / cell;
        const ccx = left + form_fx.float(ci * cell) + form_fx.float(cell) / 2;
        const ccy = top + form_fx.float(cj * cell) + form_fx.float(cell) / 2;
        var dx = ccx - ix;
        var dy = ccy - iy - 3;
        const len = @max(1.0, std.math.hypot(dx, dy));
        dx /= len;
        dy /= len;
        const v = power * (0.5 + form_fx.noise(ci + 7, cj + seed));
        const up = -1.2 - form_fx.noise(cj, ci + seed) * 1.5;
        const px = left + form_fx.float(i) + dx * v * kf;
        var py = top + form_fx.float(j) + (dy * v + up) * kf + 0.32 * kf * kf;
        if (py > form_fx.ground) py = form_fx.ground - form_fx.float(j % 2);
        canvas.put_index(px, py, g);
    };
}

fn crack(canvas: Canvas, x: f64, y: f64, grow: f64, seed: usize) void {
    for (0..3) |b| {
        var px = x;
        var py = y;
        const dir = -0.9 + form_fx.float(b) * 0.9;
        var d: f64 = 0;
        while (d < grow) : (d += 1) {
            px += @cos(dir) + (form_fx.noise(@intFromFloat(d), b + seed) - 0.5) * 1.2;
            py += @sin(dir) + (form_fx.noise(b + seed, @intFromFloat(d)) - 0.5) * 1.4;
            canvas.put(px, py, .ink);
        }
    }
}

fn dust(canvas: Canvas, x: f64, kf: f64, ramp: []const palette.Color, n: usize, seed: usize) void {
    if (kf > 9) return;
    for (0..n) |p| {
        const side: f64 = if (p % 2 == 0) 1 else -1;
        const dx = side * (2 + kf * (1.0 + form_fx.noise(p, seed)));
        const grow = if (kf < 4) kf else 8 - kf;
        const r = @max(0.0, 1.2 + grow * 0.5 + form_fx.noise(seed, p) * 0.8);
        if (r < 0.7) continue;
        form_fx.ragged(
            canvas,
            x + dx,
            form_fx.ground - r * 0.7 - kf * 0.4,
            r,
            0.7,
            ramp[p % ramp.len],
            seed + p,
            1.0,
        );
    }
}

// the trail behind a driving fist, per level
pub fn drive_trail(canvas: Canvas, level: usize, k: usize, x: f64, y: f64) void {
    const kf = form_fx.float(k);
    switch (level) {
        1 => {
            for (0..2) |l| canvas.line(
                x - 13 + form_fx.float(l) * 2,
                y - 1 + form_fx.float(l) * 3,
                x - 4,
                y - 1 + form_fx.float(l) * 3,
                &.{.snow},
            );
        },
        2 => {
            for (0..3) |l| canvas.line(
                x - 15 + form_fx.float(l) * 2,
                y - 3 + form_fx.float(l) * 3,
                x - 4,
                y - 3 + form_fx.float(l) * 3,
                if (l == 1) &.{.snow} else &.{.sky},
            );
        },
        3 => {
            var d: f64 = 0;
            while (d < 24) : (d += 1) {
                const h = 5.5 * (1 - d / 24) + (form_fx.noise(@intFromFloat(d), k) - 0.5) * 1.8;
                var dy = -h;
                while (dy <= h) : (dy += 1) {
                    const e = @abs(dy) / @max(h, 0.5);
                    const color: palette.Color = color: {
                        if (e < 0.35 and d < 5) break :color .snow;
                        if (e < 0.6) break :color .sand;
                        if (e < 0.85) break :color .orange;
                        break :color .red;
                    };
                    canvas.put(x - 1 - d, y + dy, color);
                }
            }
        },
        4 => {
            for (0..4) |r| {
                const rx = x - 3 - form_fx.float(r) * 5 - kf * 1.5;
                form_fx.loop(
                    canvas,
                    rx,
                    y,
                    1.8,
                    5 + form_fx.float(r) * 1.8,
                    switch (r) {
                        0 => .peach,
                        1 => .pink,
                        else => .purple,
                    },
                    0,
                    0,
                );
            }
            canvas.line(x - 26, y, x - 4, y, &.{.peach});
            canvas.line(x - 20, y - 3, x - 6, y - 3, &.{.pink});
            canvas.line(x - 20, y + 3, x - 6, y + 3, &.{.pink});
        },
        else => {
            for (0..4) |r| {
                const rx = x - 5 - form_fx.float(r) * 6;
                form_fx.loop(
                    canvas,
                    rx,
                    y,
                    2.4,
                    7 + form_fx.float(r) * 2.6,
                    if (r == 0) .snow else .sky,
                    if (r >= 2) 5 else 0,
                    kf,
                );
            }
            for (0..6) |l| canvas.line(
                x - 40,
                y - 10 + form_fx.float(l) * 4,
                x - 8,
                y - 10 + form_fx.float(l) * 4,
                if (l % 2 == 0) &.{.snow} else &.{.sky},
            );
            for (0..3) |g| {
                const behind = form_fx.float(3 - g) * 6;
                form_fx.stamp(canvas, fist_big, x + 9 - behind, y, 0.25 + form_fx.float(g) * 0.15);
            }
        },
    }
}

// the flash on a driving fist, per level
pub fn drive_flash(canvas: Canvas, level: usize, k: usize, x: f64, y: f64) void {
    const kf = form_fx.float(k);
    switch (level) {
        1 => if (k <= 1) form_fx.star(canvas, x + 2, y, 3, 2, &.{ .snow, .sand }),
        2 => {
            form_fx.loop(canvas, x + 1, y, 4, 4, .sky, 0, kf);
            form_fx.loop(canvas, x + 2, y, 2.5, 3, .snow, 4, kf);
            canvas.put(x + 3, y, .snow);
        },
        3 => {
            form_fx.ragged(canvas, x + 2, y, 4.6, 1.0, .red, k, 1.0);
            canvas.disc(x + 2.5, y, 3.4, .orange, 1.0);
            canvas.disc(x + 3, y, 2.0, .sand, 1.0);
            canvas.put(x + 3, y, .snow);
        },
        4 => {
            var d: f64 = 0;
            while (d < 18) : (d += 1) {
                const h = 7 * (1 - d / 18);
                var dy = -h;
                while (dy <= h) : (dy += 1) {
                    const band = @mod(dy + d * 0.8 + kf * 2, 4);
                    const g: palette.Color = g: {
                        if (@abs(dy) > h - 1) break :g .purple;
                        if (band < 1.5) break :g .peach;
                        if (band < 3) break :g .pink;
                        break :g .snow;
                    };
                    canvas.put(x + 2 + d, y + dy, g);
                }
            }
        },
        else => {
            if (k < 4) for (0..3) |r| {
                const rr = 6 + form_fx.float(r) * 3 + kf * 3;
                form_fx.loop(
                    canvas,
                    x + 14 + form_fx.float(r) * 3 + kf * 2,
                    y,
                    rr * 0.35,
                    rr,
                    if (r == 0) .snow else .sky,
                    if (r == 2) 6 else 0,
                    0,
                );
            };
            form_fx.stamp(canvas, fist_big, x + 9, y, 1.0);
        },
    }
}

// the rock the fist drives into: whole, then shattered (odd levels) or cracked
const Target = struct {
    rows: []const []const u8,
    tier: usize,
    left: f64,
    top: f64,
    hit: [2]f64,
};

fn rock(canvas: Canvas, level: usize, target: Target, struck: bool, k: usize) void {
    const kf = form_fx.float(k);
    const rows = target.rows;
    const tier = target.tier;
    const left = target.left;
    const top = target.top;
    const rw = form_fx.float(rows[0].len);
    const rh = form_fx.float(rows.len);
    const ix = target.hit[0];
    const iy = target.hit[1];
    if (!struck) {
        form_fx.stamp(canvas, rows, left + rw / 2, top + rh / 2, 1.0);
    } else if (breaks(level)) {
        if (k == 0) {
            form_fx.stamp(canvas, rows, left + rw / 2 + 1, top + rh / 2, 1.0);
            form_fx.stamp_solid(canvas, rows, left + rw / 2 + 1, top + rh / 2, .snow);
        } else {
            const power = [5]f64{ 1.6, 0, 2.4, 0, 3.4 };
            const cell: usize = if (level == 5) 3 else 4;
            shatter(canvas, rows, left, top, ix, iy, kf, cell, power[level - 1], 3);
            dust(
                canvas,
                left + rw / 2,
                kf,
                switch (tier) {
                    1 => &.{ .rust, .wine, .sand },
                    2 => &.{ .blue, .sky, .navy },
                    else => &.{ .purple, .navy, .wine },
                },
                4 + level,
                5,
            );
        }
    } else {
        form_fx.stamp(
            canvas,
            rows,
            left + rw / 2 + (if (k == 0) @as(f64, 1) else 0),
            top + rh / 2,
            1.0,
        );
        crack(canvas, ix + 1, iy, @min(rw * 0.7, 3 + kf * 2), 4);
        if (k < 8) for (0..3) |p| {
            canvas.put_index(
                ix - 1 - form_fx.float(p) - kf * 0.5,
                iy + kf * 1.2 + form_fx.float(p) * 0.3 - (if (k < 2) @as(f64, 2) else 0),
                rows[3][2 + p],
            );
        };
        if (k < 6) dust(
            canvas,
            left - 1,
            kf,
            if (tier == 2) &.{ .blue, .sky } else &.{ .purple, .navy },
            2,
            6,
        );
    }
}

// the vapour puffs at each charge stage, then the ground's dust from stage 3
fn steam(canvas: Canvas, c: usize, stage: usize, bx: f64, gy: f64) void {
    for (cannon.reach[1..], 1..) |r, s| {
        if (s > stage or c < r or c - r > 7) continue;
        const p = form_fx.float(c - r);
        const vx = bx - 7 - p * 0.6;
        const vy = gy - 13 - p * 1.6;
        form_fx.ragged(
            canvas,
            vx,
            vy,
            1.2 + p * 0.45,
            0.6,
            if (p < 2) .snow else .sky,
            s + c,
            @max(0.15, 1 - p * 0.13),
        );
        form_fx.ragged(
            canvas,
            vx - 2,
            vy + 2,
            0.8 + p * 0.3,
            0.4,
            .snow,
            s + c + 9,
            @max(0.1, 0.8 - p * 0.12),
        );
    }
    if (stage >= 3) {
        form_fx.oval(canvas, bx + 4, form_fx.ground, 6 + form_fx.float(stage) * 2, 1.2, .ink, 0.35);
        for (0..stage * 2) |p| {
            const lift = @mod(form_fx.float(c) * 0.5 + form_fx.noise(p, 3) * 9, 9);
            canvas.put(
                bx - 10 + form_fx.noise(p, 1) * 26,
                form_fx.ground - lift,
                if (p % 2 == 0) .rust else .wine,
            );
        }
    }
}

// the lunge's after images in the level's ramp, fading as the punch lands
fn after_images(canvas: Canvas, rig: FormRig, level: usize, a: usize, bx: f64, cx: f64) void {
    const level_index = level - 1;
    const n = lunge_len[level_index];
    const ramp = cannon.ramps[level_index];
    const ghosts: usize = level - 1;
    for (1..ghosts + 1) |g| {
        const back = form_fx.float(g) * lunge[level_index] / form_fx.float(ghosts + 1);
        const gx = bx - back;
        if (gx < cx) continue;
        const fade = if (a + 1 >= n) form_fx.float(a + 2 - n) * 0.2 else 0;
        const keep = 0.75 - form_fx.float(g) * 0.12 - fade;
        if (keep > 0.1) form_fx.ghost(canvas, rig, 4, gx, form_fx.ground, ramp[@min(2, g)], keep);
    }
}

pub fn level_frames(env: Env, level: usize) ![]Canvas {
    const rig = try env.rig("punch", Env.cyborg_spec);
    const out = try env.arena.alloc(Canvas, cannon.frames);
    const level_index = level - 1;
    const rel = cannon.release_of(level);
    const cx: f64 = 24;
    const n = lunge_len[level_index];
    const tier: usize = switch (level) {
        1 => 1,
        2, 3 => 2,
        else => 3,
    };
    const rows = tier_rows(tier);
    const contact = rig.mark("fist", 5, cx + lunge[level_index], form_fx.ground);
    const target: Target = .{
        .rows = rows,
        .tier = tier,
        .left = @round(contact.x + 2),
        .top = form_fx.ground - form_fx.float(rows.len) + 1,
        .hit = .{ @round(contact.x + 2), contact.y },
    };
    const after = [_]usize{ 5, 5, 6, 6, 6, 6, 6, 6, 7, 7, 8, 8, 9, 9 };
    for (out, 0..) |*canvas, t| {
        canvas.* = try env.canvas(5);
        const charging = t >= cannon.start and t < rel;
        const c = if (t >= cannon.start) t - cannon.start else 0;
        const stage = if (charging) cannon.stage_at(c) else 0;
        var frame: usize = 0;
        var bx = cx;
        var gy = form_fx.ground;
        var tint: ?form_fx.Tint = null;
        const a = if (t >= rel) t - rel else 0;
        const lunging = t >= rel and a + 1 < n;
        if (charging) {
            frame = @min(3, stage);
            for (cannon.reach[1..], 1..) |r, s| {
                if (s <= stage and c >= r and c - r < 2) gy += 1;
            }
            charge.pool(canvas.*, c, stage, cx);
        } else if (t >= rel) {
            const u = @min(1.0, form_fx.float(a + 1) / form_fx.float(n));
            const go = std.math.pow(f64, u, 1.8);
            if (lunging) {
                frame = 4;
            } else {
                const b = a + 1 - n;
                frame = if (b < after.len) after[b] else 0;
            }
            bx = cx + lunge[level_index] * go;
            const b = if (a + 1 >= n) a + 1 - n else 0;
            if (!breaks(level) and a + 1 >= n and b >= 1 and b < 10) bx -= @min(
                3.0,
                form_fx.float(b) * 1.5,
            );
        }
        const fist = rig.mark("fist", frame, bx, gy);
        if (charging) tint = charge.flash_of(stage, t, c, fist.x, fist.y);
        const struck = t >= rel + n;
        const k = if (struck) t - rel - n else 0;
        rock(canvas.*, level, target, struck, k);
        if (charging) steam(canvas.*, c, stage, bx, gy);
        if (t >= rel and level >= 3 and a < n + 3) after_images(canvas.*, rig, level, a, bx, cx);
        const dims = struck and ((level == 5 and k < 2) or (level == 4 and k == 0));
        if (dims) form_fx.dim(canvas.*);
        form_fx.shade(canvas.*, bx, form_fx.ground + 1, 7);
        const da = if (a + 1 >= n) a + 1 - n else 0;
        canvas.remap = &cannon.maps[level_index];
        if (t >= rel and da < 8) drive_trail(canvas.*, level, da, fist.x, fist.y);
        if (charging) canvas.remap = &cannon.maps[stage];
        if (charging) cannon.aura_of(canvas.*, rig, frame, bx, gy, t, stage);
        form_fx.body(canvas.*, rig, frame, bx, gy, tint);
        if (charging) for (0..stage + 1) |p| {
            canvas.put(
                fist.x - 1 + form_fx.float(p % 3),
                fist.y - 2 - form_fx.float(p / 3),
                if (p == stage and t % 2 == 0) .snow else cannon.ramps[stage][2],
            );
        };
        if (charging) charge.frame(canvas.*, t, c, stage, fist.x, fist.y, bx, form_fx.ground);
        canvas.remap = &cannon.maps[level_index];
        if (t >= rel and da < 8) drive_flash(canvas.*, level, da, fist.x, fist.y);
        if (struck and k < 14) impact(canvas.*, level, k, target.hit[0], target.hit[1]);
        canvas.remap = null;
    }
    return out;
}

pub fn impact(canvas: Canvas, level: usize, k: usize, x: f64, y: f64) void {
    const kf = form_fx.float(k);
    switch (level) {
        1 => if (k < 2) form_fx.star(canvas, x, y, 3 + kf, 2 + kf, &.{ .snow, .sand }),
        2 => if (k < 4) {
            form_fx.loop(
                canvas,
                x,
                y,
                3 + kf * 2.5,
                3 + kf * 2,
                if (k < 2) .snow else .sky,
                if (k > 1) 5 else 0,
                0,
            );
            if (k < 2) form_fx.star(canvas, x, y, 5, 4, &.{ .snow, .sky });
        },
        3 => if (k < 7) {
            if (k < 2) {
                canvas.disc(x, y, 8 - kf * 1.5, .sand, 1.0);
                canvas.disc(x, y, 5 - kf * 1.5, .snow, 1.0);
            }
            if (k < 4) {
                form_fx.ragged(
                    canvas,
                    x,
                    y - 2 - kf,
                    5 + kf * 1.5,
                    1.6,
                    .red,
                    k + 3,
                    1.0 - kf * 0.2,
                );
            }
            form_fx.loop(
                canvas,
                x,
                y,
                5 + kf * 4,
                5 + kf * 3.4,
                if (k < 2) .sand else .orange,
                if (k > 2) 6 else 0,
                0,
            );
            form_fx.loop(
                canvas,
                x,
                form_fx.ground - 1,
                5 + kf * 4,
                1.4 + kf * 0.8,
                if (k < 3) .orange else .red,
                if (k > 2) 6 else 0,
                0,
            );
        },
        4 => if (k < 8) {
            if (k < 2) form_fx.star(canvas, x, y, 18, 12, &.{ .snow, .snow, .peach, .pink });
            if (k < 2) canvas.disc(x, y, 5 - kf * 2, .snow, 1.0);
            form_fx.loop(
                canvas,
                x,
                y,
                5 + kf * 4.4,
                5 + kf * 3.4,
                if (k < 3) .peach else .pink,
                if (k > 2) 7 else 0,
                0,
            );
            if (k > 0) form_fx.loop(canvas, x, y, 3 + kf * 3.2, 3 + kf * 2.4, .purple, 5, kf);
            form_fx.loop(
                canvas,
                x,
                form_fx.ground - 1,
                6 + kf * 5,
                1.5 + kf * 0.8,
                if (k < 3) .peach else .purple,
                if (k > 2) 7 else 0,
                0,
            );
        },
        else => {
            if (k < 2) {
                canvas.disc(x + 3, y, 15 - kf * 3, .sky, 1.0);
                canvas.disc(x + 3, y, 11 - kf * 3, .snow, 1.0);
            }
            if (k < 4) for (0..12) |q| form_fx.ray(
                canvas,
                x + 3,
                y,
                form_fx.float(q) * std.math.tau / 12 + 0.3,
                22 + kf * 5,
                if (q % 2 == 0) &.{ .snow, .snow, .sky, .blue } else &.{ .snow, .sky },
            );
            form_fx.loop(
                canvas,
                x + 3,
                form_fx.ground - 2,
                8 + kf * 6.5,
                2.5 + kf * 1.6,
                if (k < 4) .snow else .sky,
                if (k > 6) 9 else 0,
                0,
            );
            if (k > 1) form_fx.loop(
                canvas,
                x + 3,
                form_fx.ground - 2,
                5 + kf * 4.5,
                1.8 + kf * 1.2,
                .peach,
                7,
                kf,
            );
            if (k > 2 and k < 10) form_fx.loop(
                canvas,
                x + 3,
                y,
                10 + kf * 4,
                9 + kf * 3.5,
                .blue,
                13,
                kf * 0.2,
            );
        },
    }
}

fn strip(comptime level: usize) FormStrip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return level_frames(env, level);
        }
    }.make;
    const name = std.fmt.comptimePrint("punch_{d}", .{level});
    return .{ .name = name, .frames = cannon.frames, .make = make, .w = width };
}

pub const strips = [_]FormStrip{ strip(1), strip(2), strip(3), strip(4), strip(5) };
