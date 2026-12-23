//! effect helpers shared by the form strips: noise, dim, ranks and the effect shapes

const std = @import("std");
const Canvas = @import("Canvas.zig");
const Rig = @import("Rig.zig");
const art = @import("art");
const palette = @import("palette");
const cyborg_drawn = @import("cyborg_drawn");

pub const ground: f64 = Canvas.ground_y;

pub const float = cyborg_drawn.ink.float;
pub const noise = cyborg_drawn.ink.noise;
// the grass at night: the ground darkens, the rest stays
pub fn dim(c: Canvas) void {
    const green = @backingInt(palette.Color.green);
    const lime = @backingInt(palette.Color.lime);
    for (c.px) |*index| index.* = switch (index.*) {
        green => @backingInt(palette.Color.navy),
        lime => @backingInt(palette.Color.blue),
        else => index.*,
    };
}

// a body px's brightness step on a tint ramp (the strips' tints were judged on these steps)
pub fn rank(color: palette.Color) usize {
    return switch (color) {
        .ink => 0,
        .wine, .navy, .purple => 1,
        .rust, .red, .blue, .green => 2,
        .pink, .orange, .sky, .lime => 3,
        .clear, .sand, .peach, .snow => 4,
    };
}

pub const Tint = struct {
    ramp: []const palette.Color = &.{ .navy, .blue, .sky, .snow },
    shift: usize = 0,
    x: f64 = 0,
    y: f64 = 0,
    radius: f64 = 999,
    solid: ?palette.Color = null,
};

pub fn body(c: Canvas, rig: Rig, frame: usize, cx: f64, gy: f64, tint: ?Tint) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(gy - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (!solid_px(g)) continue;
        const x = ox + float(i);
        const y = oy + float(j);
        const color: palette.Color = @fromBackingInt(@as(u4, @intCast(g)));
        if (tint) |t| {
            if (color != .ink and std.math.hypot(x - t.x, y - t.y) <= t.radius) {
                c.put(x, y, if (t.solid) |s| s else t.ramp[@min(3, rank(color) -| 1 + t.shift)]);
                continue;
            }
        }
        c.put_raw(x, y, g);
    };
}

// a row px that is neither clear nor the hole
fn solid_px(index: u8) bool {
    return index != @backingInt(palette.Color.clear) and index != art.Grid.hole;
}

pub fn ghost(
    c: Canvas,
    rig: Rig,
    frame: usize,
    cx: f64,
    gy: f64,
    color: palette.Color,
    keep: f64,
) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(gy - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |src, i| {
        if (!solid_px(src)) continue;
        const x = ox + float(i);
        const y = oy + float(j);
        if (keep < 1 and !Canvas.keep_at(x, y, keep)) continue;
        c.put(x, y, color);
    };
}

pub const oval = cyborg_drawn.ink.oval;
pub const loop = cyborg_drawn.ink.loop;
pub const orb = cyborg_drawn.ink.orb;
pub const ragged = cyborg_drawn.ink.ragged;
pub const ray = cyborg_drawn.ink.ray;
pub const star = cyborg_drawn.ink.star;
pub const hoop = cyborg_drawn.ink.hoop;
pub const twinkle = cyborg_drawn.ink.twinkle;
pub fn stamp(c: Canvas, rows: []const []const u8, x: f64, y: f64, keep: f64) void {
    const h = float(rows.len);
    const w = float(rows[0].len);
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (g == @backingInt(palette.Color.clear)) continue;
        const px = @round(x - w / 2) + float(i);
        const py = @round(y - h / 2) + float(j);
        if (keep < 1 and !Canvas.keep_at(px, py, keep)) continue;
        c.put_index(px, py, g);
    };
}

pub const converge = cyborg_drawn.ink.converge;
pub fn shade(c: Canvas, cx: f64, gy: f64, half: f64) void {
    var x = -half;
    while (x <= half) : (x += 1) {
        if (Canvas.keep_at(cx + x, gy, 0.6)) c.put(cx + x, gy, .navy);
        if (@abs(
            x,
        ) < half - 2 and Canvas.keep_at(cx + x, gy + 1, 0.3)) c.put(cx + x, gy + 1, .navy);
    }
}

pub const stamp_solid = cyborg_drawn.ink.stamp_solid;
pub fn aura(
    c: Canvas,
    rig: Rig,
    frame: usize,
    cx: f64,
    gy: f64,
    t: usize,
    colors: []const palette.Color,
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
            return solid_px(r[@intCast(j)][@intCast(i)]);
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
        c.put(x, y, if (near == 1) colors[0] else colors[1]);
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
                if (d > len * 0.6) colors[2] else colors[1],
            );
        }
    }
}
