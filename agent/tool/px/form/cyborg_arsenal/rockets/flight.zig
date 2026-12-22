//! a rocket on its way: the drawn body, its flame, the smoke it leaves

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");

const Color = palette.Color;
const float = form_fx.float;
const noise = form_fx.noise;
pub const frames = cyborg_ideas.frames;

/// an empty canvas to build a shape on before it is laid over the strip
pub fn blank(arena: std.mem.Allocator, c: Canvas) !Canvas {
    const px = try arena.alloc(u8, c.px.len);
    @memset(px, 0);
    return .{ .w = c.w, .h = c.h, .px = px };
}

pub fn lay(c: Canvas, over: Canvas) void {
    for (c.px, over.px) |*under, index| {
        if (index != 0) under.* = index;
    }
}

pub fn erase(c: Canvas, x: f64, y: f64, r: f64) void {
    for (0..c.h) |row| for (0..c.w) |column| {
        if (std.math.hypot(float(column) - x, float(row) - y) > r) continue;
        c.px[row * c.w + column] = 0;
    };
}

pub const Shot = struct {
    born: usize,
    // cold before, burning from here
    lit: usize,
    hit: usize,
    at: [frames][2]f64 = @splat(.{ 0, 0 }),
    deg: [frames]f64 = @splat(0),
    // the parts of its smoke that run behind the other ropes
    behind: [frames]bool = @splat(false),

    pub fn alive(shot: *const Shot, t: usize) bool {
        return t >= shot.born and t < shot.hit;
    }

    /// its nose along its way from `lit` on
    pub fn head(shot: *Shot) void {
        for (shot.lit..@min(frames, shot.hit + 1)) |t| {
            const from = shot.at[@max(shot.lit, t -| 1)];
            const to = shot.at[if (t == shot.lit) t + 1 else t];
            if (std.math.hypot(to[0] - from[0], to[1] - from[1]) < 0.2) {
                shot.deg[t] = shot.deg[t -| 1];
            } else shot.deg[t] = std.math.radiansToDegrees(
                std.math.atan2(to[1] - from[1], to[0] - from[0]),
            );
        }
    }
};

pub const Look = struct {
    long: f64,
    half: f64,
    // the length of the nose's taper
    nose: f64,
    fin: f64,
    // how far the fins sweep back past the tail
    sweep: f64 = 1,
    hull: [2]Color = .{ .snow, .sky },
    tip: Color = .red,
    band: ?Color = null,
    // stripes round the whole hull instead of one band
    striped: bool = false,
    vane: Color = .purple,
};

const step_deg = 22.5;

/// the body at one of 16 headings, inked round
pub fn rocket(c: Canvas, look: Look, at: [2]f64, deg: f64) void {
    const a = std.math.degreesToRadians(@round(deg / step_deg) * step_deg);
    const cx = @round(at[0]);
    const cy = @round(at[1]);
    var y: f64 = -10;
    while (y <= 10) : (y += 1) {
        var x: f64 = -10;
        while (x <= 10) : (x += 1) {
            if (body_px(look, a, x, y)) |color| {
                c.put(cx + x, cy + y, color);
                continue;
            }
            const rim = for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |d| {
                if (body_px(look, a, x + d[0], y + d[1]) != null) break true;
            } else false;
            if (rim) c.put(cx + x, cy + y, .ink);
        }
    }
}

fn body_px(look: Look, a: f64, x: f64, y: f64) ?Color {
    const u = x * @cos(a) + y * @sin(a) + look.long / 2;
    const v = -x * @sin(a) + y * @cos(a);
    if (u > -0.3 and u < look.long) {
        const taper = @min(1, (look.long - u) / look.nose);
        if (@abs(v) <= look.half * @sqrt(@max(0, taper)) + 0.05) {
            if (look.long - u < look.nose * 0.8) return look.tip;
            const along: usize = @intFromFloat(@max(0, u));
            if (look.striped and along % 3 == 1) return look.band orelse look.tip;
            if (look.band) |band| {
                const near = look.long * 0.55;
                if (!look.striped and u >= near - 0.9 and u < near + 0.5) return band;
            }
            // the light comes from above, whichever way it flies
            const steep = @abs(@cos(a)) < 0.3;
            const above = if (steep) x else v * std.math.sign(@cos(a));
            return if (above < 0.4) look.hull[0] else look.hull[1];
        }
    }
    const back = look.fin * 1.1 + look.sweep;
    if (u > -look.sweep - 0.4 and u < back - look.sweep) {
        const wide = look.half + look.fin * (1 - (u + look.sweep) / back);
        if (@abs(v) <= wide and @abs(v) > look.half - 0.5) return look.vane;
    }
    return null;
}

/// wide and white, thin and coloured, never a smooth change
pub fn flame(
    c: Canvas,
    look: Look,
    at: [2]f64,
    deg: f64,
    k: usize,
    big: f64,
    ramp: []const Color,
) void {
    const beats = [4][2]f64{ .{ 1.5, 0.75 }, .{ 0.8, 1.1 }, .{ 1.6, 1.4 }, .{ 1.0, 0.9 } };
    const beat = beats[k % 4];
    const a = std.math.degreesToRadians(@round(deg / step_deg) * step_deg);
    const wide = beat[0] * (0.5 + big * 0.5);
    const long = beat[1] * 6 * big;
    const white = k % 2 == 0;
    var y: f64 = -24;
    while (y <= 24) : (y += 1) {
        var x: f64 = -24;
        while (x <= 24) : (x += 1) {
            const u = -(x * @cos(a) + y * @sin(a)) - look.long / 2;
            const v = -x * @sin(a) + y * @cos(a);
            if (u < 0 or u > long) continue;
            const part = u / long;
            const row: usize = @intFromFloat(@round(@abs(v) + 40 * @as(f64, if (v < 0) 1 else 0)));
            const torn = noise(row, k) * 0.45;
            if (part > 1 - torn * @min(1, @abs(v) + 0.3)) continue;
            const half = wide * @sqrt(1 - part) + 0.35;
            if (@abs(v) > half) continue;
            const hot = part * 2.2 + @abs(v) / half * 0.8 + @as(f64, if (white) 0 else 0.6);
            const pick: usize = @intFromFloat(@min(float(ramp.len - 1), @max(0, hot)));
            c.put(@round(at[0]) + x, @round(at[1]) + y, ramp[pick]);
        }
    }
}

pub const Smoke = struct {
    thick: f64 = 1.4,
    // how much a puff grows over its life
    swell: f64 = 1.6,
    life: f64 = 30,
    curl: f64 = 4,
    // px of the way a curl takes
    wave: f64 = 20,
    rise: f64 = 0.12,
    // lit side, body, shaded side, edge
    tones: [4]Color = .{ .snow, .sky, .blue, .navy },
    glow: []const Color = &.{ .sand, .orange },
    seed: usize = 1,
};

const Puff = struct { x: f64, y: f64, r: f64, age: f64, seed: usize };
pub const Side = enum { all, front, behind };

/// a rope of puffs along the way flown: it swells, winds into curls, breaks into holes and crumbs
pub fn smoke(
    arena: std.mem.Allocator,
    c: Canvas,
    shot: *const Shot,
    t: usize,
    look: Look,
    how: Smoke,
    side: Side,
) !void {
    if (t <= shot.lit) return;
    const layer = try blank(arena, c);
    var puffs: std.ArrayList(Puff) = .empty;
    var run: f64 = 0;
    // the smoke starts at the nozzle, not under the hull
    const until = @min(t, shot.hit);
    var whole: f64 = if (t < shot.hit) -look.long / 2 - 1 else 0;
    for (shot.lit + 1..until + 1) |f| {
        const from = shot.at[f - 1];
        whole += std.math.hypot(shot.at[f][0] - from[0], shot.at[f][1] - from[1]);
    }
    for (shot.lit + 1..until + 1) |f| {
        const from = shot.at[f - 1];
        const to = shot.at[f];
        const dx = to[0] - from[0];
        const dy = to[1] - from[1];
        const far = std.math.hypot(dx, dy);
        const count: usize = @intFromFloat(@max(1, @ceil(far / 1.3)));
        const behind = shot.behind[f];
        for (0..count) |i| {
            const part = float(i) / float(count);
            run += far / float(count);
            if (run > whole) break;
            if (side != .all and behind != (side == .behind)) continue;
            const age = float(t - f) + 1 - part;
            const seed = f * 17 + i + how.seed * 101;
            const p = age / how.life + noise(seed, 5) * 0.25 - 0.1;
            if (p >= 1) continue;
            const wind = how.curl * @min(1, p * 1.3) * @min(1, p * 1.3);
            const turn = run / how.wave * std.math.tau + float(how.seed);
            const r = how.thick * (0.7 + how.swell * @sqrt(@max(0, p))) *
                (0.75 + 0.5 * noise(seed, 9)) * (if (p > 0.6) 1 - (p - 0.6) * 1.6 else 1);
            try puffs.append(arena, .{
                .x = from[0] + dx * part + @cos(turn) * wind,
                .y = from[1] + dy * part + @sin(turn) * wind * 0.9 - age * how.rise,
                .r = r,
                .age = age,
                .seed = seed,
            });
        }
    }
    const edge = how.tones[3];
    for (puffs.items) |p| layer.disc(p.x, p.y, p.r + 1, edge, 1);
    for (puffs.items) |p| layer.disc(p.x, p.y + 0.3, p.r, how.tones[2], 1);
    for (puffs.items) |p| layer.disc(p.x, p.y - 0.3, p.r * 0.8, how.tones[1], 1);
    for (puffs.items) |p| if (p.r > 0.9) {
        layer.disc(p.x - 0.4, p.y - p.r * 0.35, p.r * 0.5, how.tones[0], 1);
    };
    // the flame lights the smoke it has just left
    for (puffs.items) |p| {
        const pick: usize = @intFromFloat(p.age / 1.3);
        if (pick < how.glow.len) layer.disc(p.x, p.y, p.r * 0.8, how.glow[pick], 1);
    }
    for (puffs.items) |p| {
        const part = p.age / how.life;
        if (part < 0.45 or p.seed % 3 != 0) continue;
        const open = (part - 0.45) * 2.4;
        erase(layer, p.x + 0.6, p.y + 0.5, p.r * open + 0.4);
    }
    lay(c, layer);
}

/// the ignition: a dark cough, a plume longer than the rocket, a torn ring of smoke
pub fn cough(
    c: Canvas,
    at: [2]f64,
    deg: f64,
    age: usize,
    big: f64,
    tones: [4]Color,
    seed: usize,
) void {
    if (age > 9) return;
    const a = std.math.degreesToRadians(deg) + std.math.pi;
    const k = float(age);
    for (0..6) |i| {
        const spread = (float(i) - 2.5) * 0.42;
        const far = (2 + k * 1.5 - k * k * 0.07) * big * (0.7 + 0.6 * noise(i, seed));
        const x = at[0] + @cos(a + spread) * far;
        const y = at[1] + @sin(a + spread) * far - k * 0.15;
        const r = (1.9 - k * 0.17) * big;
        if (r < 0.5) continue;
        c.disc(x, y, r + 0.9, tones[3], 1);
        c.disc(x, y, r, if (age < 5) tones[1] else tones[2], 1);
        if (age < 6) c.disc(x - 0.4, y - 0.5, r * 0.55, tones[0], 1);
    }
}
