//! a rocket: its hull at any heading, cold or lit, its flame, the cough that kicks it off his back

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

pub const Look = struct {
    long: f64,
    half: f64,
    // the length of the nose's taper
    nose: f64,
    fin: f64,
    hull: [2]Color = .{ .pink, .purple },
    tip: Color = .sand,
    band: ?Color = null,
    vane: Color = .purple,

    /// its nozzle from its middle
    pub fn tail(look: Look) f64 {
        return look.long / 2 + 1;
    }

    /// cold it is a folded dart, the vanes snap open as it lights
    pub fn folded(look: Look) Look {
        var out = look;
        out.fin = 0.4;
        return out;
    }
};

/// by level
pub const looks = [3]Look{
    .{ .long = 7, .half = 1, .nose = 2.4, .fin = 1.6 },
    .{ .long = 8, .half = 1.2, .nose = 3, .fin = 2, .band = .sand },
    .{ .long = 9, .half = 1.5, .nose = 3.4, .fin = 2.4, .band = .sand, .vane = .wine },
};

/// the ramps of the bursts and flames, by level, hot first
pub const fires = [3][]const Color{
    &.{ .sand, .orange, .red, .rust, .wine },
    &.{ .sand, .orange, .red, .rust, .wine },
    &.{ .sand, .orange, .red, .purple, .wine },
};

const step_deg = 22.5;
// how far the vanes sweep back past the tail
const sweep = 1;

const Heading = struct {
    cos: f64,
    sin: f64,

    fn of(a: f64) Heading {
        return .{ .cos = trig.cos(a), .sin = trig.sin(a) };
    }

    // one of 16
    fn stepped(deg: f64) Heading {
        return .of(std.math.degreesToRadians(@round(deg / step_deg) * step_deg));
    }
};

/// the body at one of 16 headings, inked round
pub fn rocket(pen: anytype, look: Look, at: [2]f64, deg: f64) void {
    inked(pen, look, at, .stepped(deg));
}

/// a fin of the back: a small rocket still in its rail, at any angle
pub fn shape(pen: anytype, look: Look, at: [2]f64, a: f64) void {
    inked(pen, look, at, .of(a));
}

const box = 10;
// the px drawn and one more all round
const cells = 2 * (box + 1) + 1;

fn inked(pen: anytype, look: Look, at: [2]f64, way: Heading) void {
    const cx = @round(at[0]);
    const cy = @round(at[1]);
    // how far its ends and its vanes come across and down, its rim a px more
    const along = look.long / 2 + sweep + 0.4;
    const beside = look.half + @max(0, look.fin) + 0.1;
    const wide = @min(box, @ceil(@abs(way.cos) * along + @abs(way.sin) * beside) + 1);
    const high = @min(box, @ceil(@abs(way.sin) * along + @abs(way.cos) * beside) + 1);
    const from: usize = @intFromFloat(box + 1 - wide);
    const top: usize = @intFromFloat(box + 1 - high);
    var px: [cells][cells]Color = undefined;
    for (px[top - 1 .. cells - top + 1], top - 1..) |*row, j| {
        for (row[from - 1 .. cells - from + 1], from - 1..) |*own, i| {
            own.* = body_px(look, way, float(i) - box - 1, float(j) - box - 1) orelse .clear;
        }
    }
    for (top..cells - top) |j| for (from..cells - from) |i| {
        const own = px[j][i];
        const rim = own == .clear and (px[j][i + 1] != .clear or px[j][i - 1] != .clear or
            px[j + 1][i] != .clear or px[j - 1][i] != .clear);
        if (own == .clear and !rim) continue;
        pen.put(cx + float(i) - box - 1, cy + float(j) - box - 1, if (rim) .ink else own);
    };
}

fn body_px(look: Look, way: Heading, x: f64, y: f64) ?Color {
    const u = x * way.cos + y * way.sin + look.long / 2;
    const v = -x * way.sin + y * way.cos;
    if (u > -0.3 and u < look.long) {
        const taper = @min(1, (look.long - u) / look.nose);
        if (@abs(v) <= look.half * @sqrt(@max(0, taper)) + 0.05) {
            if (look.long - u < look.nose * 0.8) return look.tip;
            if (look.band) |band| {
                const near = look.long * 0.55;
                if (u >= near - 0.9 and u < near + 0.5) return band;
            }
            // the light comes from above, whichever way it flies
            const steep = @abs(way.cos) < 0.3;
            const upright = if (way.cos > 0) v else -v;
            const above = if (steep) x else upright;
            return if (above < 0.4) look.hull[0] else look.hull[1];
        }
    }
    if (look.fin <= 0) return null;
    const back = look.fin * 1.1 + sweep;
    if (u > -sweep - 0.4 and u < back - sweep) {
        const wide = look.half + look.fin * (1 - (u + sweep) / back);
        if (@abs(v) <= wide and @abs(v) > look.half - 0.5) return look.vane;
    }
    return null;
}

/// how big its flame is `age` frames after it lit, `px` flown in the last one
pub fn flame_size(level: usize, age: usize, px: f64) f64 {
    const first: f64 = if (age < 3) 1.7 else 1;
    const fast = std.math.clamp(px / 9, 0.8, 1.5);
    return (0.85 + 0.12 * float(level)) * @max(first, fast);
}

/// wide and white, thin and coloured, never a smooth change
pub fn flame(
    pen: anytype,
    look: Look,
    at: [2]f64,
    deg: f64,
    k: usize,
    big: f64,
    ramp: []const Color,
) void {
    const beats = [4][2]f64{ .{ 1.5, 0.75 }, .{ 0.8, 1.1 }, .{ 1.6, 1.4 }, .{ 1.0, 0.9 } };
    const beat = beats[k % 4];
    const way: Heading = .stepped(deg);
    const wide = beat[0] * (0.5 + big * 0.5);
    const long = beat[1] * 6 * big;
    const cooler: f64 = if (k % 2 == 0) 0 else 0.6;
    const reach = @min(24, @ceil(long + look.long / 2 + wide) + 1);
    var y = -reach;
    while (y <= reach) : (y += 1) {
        var x = -reach;
        while (x <= reach) : (x += 1) {
            const u = -(x * way.cos + y * way.sin) - look.long / 2;
            const v = -x * way.sin + y * way.cos;
            if (u < 0 or u > long) continue;
            const part = u / long;
            const row: usize = @intFromFloat(@round(@abs(v) + 40 * @as(f64, if (v < 0) 1 else 0)));
            const torn = noise(row, k) * 0.45;
            if (part > 1 - torn * @min(1, @abs(v) + 0.3)) continue;
            const half = wide * @sqrt(1 - part) + 0.35;
            if (@abs(v) > half) continue;
            const hot = part * 2.2 + @abs(v) / half * 0.8 + cooler;
            const pick: usize = @intFromFloat(@min(float(ramp.len - 1), @max(0, hot)));
            pen.put(@round(at[0]) + x, @round(at[1]) + y, ramp[pick]);
        }
    }
}

const shade_px = 3;

/// its small shadow on the grass under it
pub fn shade(on: anytype, x: f64, ground: f64) void {
    const pen = cyborg_ink.in_light(on, &.{});
    var dx: f64 = -shade_px;
    while (dx <= shade_px) : (dx += 1) {
        const at = @round(x) + dx;
        if (pen.kept(at, ground, 0.6)) pen.put(at, ground, .navy);
        const inner = @abs(dx) < shade_px - 2;
        if (inner and pen.kept(at, ground + 1, 0.3)) pen.put(at, ground + 1, .navy);
    }
}

pub const cough_frames = 9;

/// the kick off his back: a dark cough of torn smoke
pub fn cough(on: anytype, at: [2]f64, deg: f64, age: usize, big: f64, seed: usize) void {
    if (age > cough_frames) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const tones = [4]Color{ .snow, .sky, .blue, .navy };
    const a = std.math.degreesToRadians(deg);
    const k = float(age);
    for (0..5) |i| {
        const spread = (float(i) - 2) * 0.45;
        const far = (2 + k * 1.5 - k * k * 0.07) * big * (0.7 + 0.6 * noise(i, seed));
        const x = at[0] + trig.cos(a + spread) * far;
        const y = at[1] + trig.sin(a + spread) * far - k * 0.15;
        const r = (1.8 - k * 0.17) * big;
        if (r < 0.5) continue;
        cyborg_ink.disc(pen, x, y, r + 0.9, tones[3], 1);
        cyborg_ink.disc(pen, x, y, r, if (age < 5) tones[1] else tones[2], 1);
        if (age < 6) cyborg_ink.disc(pen, x - 0.4, y - 0.5, r * 0.55, tones[0], 1);
    }
}
