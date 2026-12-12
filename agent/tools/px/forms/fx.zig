//! effect helpers shared by the form strips: noise, dim, put and ranks

const std = @import("std");
const Canvas = @import("Canvas.zig");
const Rig = @import("Rig.zig");

pub const ground: f64 = Canvas.ground_y;

pub fn float(v: anytype) f64 {
    return @floatFromInt(v);
}

// FIXME: one more murmur style hash (the one hash thread); put below only forwards to c.put;
// rank ranks letters by brightness what grade.zig luma does by colour
pub fn noise(a: usize, b: usize) f64 {
    var h: u32 = @truncate(a *% 2654435761 +% b *% 40503 +% 12345);
    h ^= h >> 13;
    h *%= 0x5bd1e995;
    h ^= h >> 15;
    return float(h & 0xffff) / 65536.0;
}

pub fn put(c: Canvas, x: f64, y: f64, g: u8) void {
    c.put(x, y, g);
}

pub fn dim(c: Canvas) void {
    for (c.cells) |*g| g.* = switch (g.*) {
        'g' => 'n',
        'l' => 'b',
        else => g.*,
    };
}

pub fn rank(g: u8) usize {
    return switch (g) {
        'k' => 0,
        'w', 'n', 'p' => 1,
        'u', 'r', 'b', 'g' => 2,
        'i', 'o', 'y', 'l' => 3,
        else => 4,
    };
}

pub const Tint = struct {
    ramp: []const u8 = "nbyW",
    shift: usize = 0,
    x: f64 = 0,
    y: f64 = 0,
    radius: f64 = 999,
    solid: ?u8 = null,
};

pub fn body(c: Canvas, rig: Rig, frame: usize, cx: f64, gy: f64, tint: ?Tint) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(gy - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (g == '.' or g == '?') continue;
        const x = ox + float(i);
        const y = oy + float(j);
        if (tint) |t| {
            if (g != 'k' and std.math.hypot(x - t.x, y - t.y) <= t.radius) {
                c.put(x, y, if (t.solid) |s| s else t.ramp[@min(3, rank(g) -| 1 + t.shift)]);
                continue;
            }
        }
        c.put_raw(x, y, g);
    };
}

pub fn ghost(c: Canvas, rig: Rig, frame: usize, cx: f64, gy: f64, g: u8, keep: f64) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(gy - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |src, i| {
        if (src == '.' or src == '?') continue;
        const x = ox + float(i);
        const y = oy + float(j);
        if (keep < 1 and !Canvas.keep_at(x, y, keep)) continue;
        c.put(x, y, g);
    };
}

pub fn oval(c: Canvas, cx: f64, cy: f64, rx: f64, ry: f64, g: u8, keep: f64) void {
    if (rx <= 0 or ry <= 0) return;
    var y = @floor(cy - ry - 1);
    while (y <= cy + ry + 1) : (y += 1) {
        var x = @floor(cx - rx - 1);
        while (x <= cx + rx + 1) : (x += 1) {
            const dx = (x - cx) / rx;
            const dy = (y - cy) / ry;
            if (dx * dx + dy * dy <= 1 and (keep >= 1 or Canvas.keep_at(
                x,
                y,
                keep,
            ))) c.put(x, y, g);
        }
    }
}

pub fn loop(c: Canvas, cx: f64, cy: f64, rx: f64, ry: f64, g: u8, gaps: usize, turn: f64) void {
    const steps: usize = @max(16, @as(usize, @intFromFloat(@trunc((rx + ry) * 4))));
    for (0..steps) |s| {
        if (gaps > 0 and (s * gaps * 2 / steps) % 2 == 1) continue;
        const a = float(s) / float(steps) * std.math.tau + turn;
        c.put(cx + @cos(a) * rx, cy + @sin(a) * ry, g);
    }
}

pub fn orb(c: Canvas, x: f64, y: f64, r: f64, ramp: []const u8, lead: f64) void {
    const n = float(ramp.len);
    for (ramp, 0..) |g, i| {
        const t = float(i) / n;
        c.disc(x + lead * t, y, r * (1 - t), g, 1.0);
    }
}

pub fn ragged(c: Canvas, cx: f64, cy: f64, r: f64, amp: f64, g: u8, seed: usize, keep: f64) void {
    var y = @floor(cy - r - amp - 1);
    while (y <= cy + r + amp + 1) : (y += 1) {
        var x = @floor(cx - r - amp - 1);
        while (x <= cx + r + amp + 1) : (x += 1) {
            const a = std.math.atan2(y - cy, x - cx);
            const bucket: usize = @intFromFloat(@trunc((a + std.math.pi) / std.math.tau * 12));
            const wob = (noise(bucket, seed) - 0.5) * 2 * amp;
            if (std.math.hypot(x - cx, y - cy) <= r + wob and
                (keep >= 1 or Canvas.keep_at(x, y, keep))) c.put(x, y, g);
        }
    }
}

pub fn ray(c: Canvas, x: f64, y: f64, a: f64, len: f64, glyphs: []const u8) void {
    var d: f64 = 0;
    while (d <= len) : (d += 0.5) {
        const i: usize = @min(
            glyphs.len - 1,
            @as(usize, @intFromFloat(@trunc(d / (len + 0.01) * float(glyphs.len)))),
        );
        c.put(x + @cos(a) * d, y + @sin(a) * d, glyphs[i]);
    }
}

pub fn star(c: Canvas, x: f64, y: f64, w: f64, h: f64, glyphs: []const u8) void {
    ray(c, x, y, 0, w, glyphs);
    ray(c, x, y, std.math.pi, w, glyphs);
    ray(c, x, y, std.math.pi / 2.0, h, glyphs);
    ray(c, x, y, -std.math.pi / 2.0, h, glyphs);
}

pub fn hoop(c: Canvas, x: f64, y: f64, g: u8) void {
    c.put(x - 1, y, g);
    c.put(x + 1, y, g);
    c.put(x, y - 1, g);
    c.put(x, y + 1, g);
}

pub fn twinkle(c: Canvas, x: f64, y: f64, g: u8) void {
    hoop(c, x, y, g);
    c.put(x, y, 'W');
}

pub fn stamp(c: Canvas, rows: []const []const u8, x: f64, y: f64, keep: f64) void {
    const h = float(rows.len);
    const w = float(rows[0].len);
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (g == '.') continue;
        const px = @round(x - w / 2) + float(i);
        const py = @round(y - h / 2) + float(j);
        if (keep < 1 and !Canvas.keep_at(px, py, keep)) continue;
        c.put(px, py, g);
    };
}

pub fn converge(
    c: Canvas,
    t: usize,
    n: usize,
    life: usize,
    r0: f64,
    x: f64,
    y: f64,
    shape: u8,
    glyphs: []const u8,
    seed: usize,
) void {
    for (0..n) |p| {
        const shifted = t + p * life / n;
        const age = shifted % life;
        const round = shifted / life;
        const a = noise(p + seed * 31, round) * std.math.tau;
        const r = r0 * (1 - float(age) / float(life)) + 1;
        const px = x + @cos(a) * r;
        const py = y + @sin(a) * r * 0.8;
        const g = glyphs[(p + round) % glyphs.len];
        switch (shape) {
            0 => c.put(px, py, g),
            1 => if (age + 2 >= life) c.put(px, py, g) else hoop(c, px, py, g),
            3 => {
                c.put(px, py, g);
                c.put(px + @cos(a) * 1.3, py + @sin(a) * 1.0, 'b');
                if (age < life / 2) c.put(px + @cos(a) * 2.6, py + @sin(a) * 2.0, 'b');
            },
            else => twinkle(c, px, py, g),
        }
    }
}

pub fn shade(c: Canvas, cx: f64, gy: f64, half: f64) void {
    var x = -half;
    while (x <= half) : (x += 1) {
        if (Canvas.keep_at(cx + x, gy, 0.6)) c.put(cx + x, gy, 'n');
        if (@abs(x) < half - 2 and Canvas.keep_at(cx + x, gy + 1, 0.3)) c.put(cx + x, gy + 1, 'n');
    }
}

pub fn stamp_solid(c: Canvas, rows: []const []const u8, x: f64, y: f64, g: u8) void {
    const h = float(rows.len);
    const w = float(rows[0].len);
    for (rows, 0..) |row, j| for (row, 0..) |src, i| {
        if (src == '.') continue;
        c.put(
            @round(x - w / 2) + float(i),
            @round(y - h / 2) + float(j),
            if (src == 'k') 'k' else g,
        );
    };
}

pub fn aura(
    c: Canvas,
    rig: Rig,
    frame: usize,
    cx: f64,
    gy: f64,
    t: usize,
    glyphs: []const u8,
    rings: usize,
    flame: f64,
    keep: f64,
) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(gy - rig.spec.ground);
    const h = rows.len;
    const w = rows[0].len;
    const solid = struct {
        fn at(r: []const []const u8, i: i64, j: i64) bool {
            if (i < 0 or j < 0 or j >= r.len or i >= r[0].len) return false;
            const g = r[@intCast(j)][@intCast(i)];
            return g != '.' and g != '?';
        }
    }.at;
    for (0..h + 4) |jj| for (0..w + 4) |ii| {
        const i: i64 = @as(i64, @intCast(ii)) - 2;
        const j: i64 = @as(i64, @intCast(jj)) - 2;
        if (solid(rows, i, j)) continue;
        var near: usize = 9;
        var dj: i64 = -2;
        while (dj <= 2) : (dj += 1) {
            var di: i64 = -2;
            while (di <= 2) : (di += 1) {
                if (!solid(rows, i + di, j + dj)) continue;
                const d: usize = @intCast(@max(@abs(di), @abs(dj)));
                if (@abs(di) + @abs(dj) <= 2 or d == 1) near = @min(near, d);
            }
        }
        if (near > rings) continue;
        const x = ox + float(i);
        const y = oy + float(j);
        if (y > gy) continue;
        const flick = noise(@intCast(ii * 7 + jj), t / 2) < keep;
        if (!flick) continue;
        c.put(x, y, if (near == 1) glyphs[0] else glyphs[1]);
    };
    for (0..w) |ii| {
        if ((ii + t) % 2 == 1) continue;
        var top: ?usize = null;
        for (0..h) |j| if (solid(rows, @intCast(ii), @intCast(j))) {
            top = j;
            break;
        };
        const tj = top orelse continue;
        const len = @round(flame * (0.35 + 0.65 * noise(ii + 3, t / 2 + ii)));
        var d: f64 = 1;
        while (d <= len) : (d += 1) {
            const sway = @round(@sin(float(t) * 0.7 + float(ii) + d * 0.5) * d * 0.15);
            c.put(
                ox + float(ii) + sway,
                oy + float(tj) - d - 1,
                if (d > len * 0.6) glyphs[2] else glyphs[1],
            );
        }
    }
}
