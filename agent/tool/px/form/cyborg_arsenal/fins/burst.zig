//! what a rocket leaves where it ends: the star of fire, its smoke, the burnt ground

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const flight = @import("flight.zig");
const ease = @import("engine:ease.zig");

const Color = palette.Color;
const float = form_fx.float;
const noise = form_fx.noise;
const ground = form_fx.ground;

pub const Blast = struct {
    at: [2]f64,
    size: f64,
    // hot first
    ramp: []const Color,
    seed: usize,
    // the way the blast is blown, degrees, and how much of it goes there
    blown: f64 = -90,
    cone: f64 = 0.35,
    tongues: usize = 9,
};

/// torn tongues out of one point, whole at once, then hollowed from the middle until only their
/// tips fly on; a dark edge all round keeps it off the grass and off its foe
pub fn flare(arena: std.mem.Allocator, c: Canvas, b: Blast, age: usize) !void {
    if (age > 9) return;
    const k = float(age);
    const layer = try flight.blank(arena, c);
    const blown = std.math.degreesToRadians(b.blown);
    const open = ([_]f64{ 0.8, 1.12, 1.2, 1.24, 1.26 })[@min(4, age)] + @max(0, k - 4) * 0.03;
    const eaten = if (age < 3) 0 else @min(1.3, (k - 1.8) * 0.17);
    const cool = @max(0, k - 0.6) * 0.42;
    const thin = 1 - @max(0, k - 3) * 0.1;
    const reach = b.size * 3.4;
    var dy = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const down = if (dy > 0) dy * 1.5 else dy;
            const d = std.math.hypot(dx, down);
            const a = std.math.atan2(down, dx);
            var long: f64 = 0.62;
            for (0..b.tongues) |i| {
                const jitter = (noise(i, b.seed + 2) - 0.5) * 0.7;
                const at = blown + float(i) / float(b.tongues) * std.math.tau + jitter;
                const off = @abs(std.math.atan2(@sin(a - at), @cos(a - at)));
                const wide = (0.34 + 0.24 * noise(b.seed + 4, i)) * thin;
                if (off > wide) continue;
                const toward = 1 + b.cone * @cos(at - blown) * 0.9;
                const roll = noise(b.seed, i);
                const far = (0.45 + 1.15 * roll * roll) * toward;
                long = @max(long, 0.62 + far * std.math.pow(f64, 1 - off / wide, 1.5));
            }
            const edge = long * b.size * open;
            if (d > edge) continue;
            const q = d / edge;
            const lane: usize = @intFromFloat(@floor((a + 4) * 3.2));
            const hole = eaten * (0.75 + 0.5 * noise(lane, b.seed + 8));
            if (d / (b.size * 1.5) < hole * 1.15 and age >= 3) continue;
            const heat = cool + q * q * (1.9 + k * 0.12) + @max(0, d / b.size - 1) * 0.5;
            const last = float(b.ramp.len - 1);
            if (heat >= last + 0.4 and age > 3) continue;
            const pick: usize = @intFromFloat(std.math.clamp(heat, 0, last));
            layer.put(@round(b.at[0]) + dx, @round(b.at[1]) + dy, b.ramp[pick]);
        }
    }
    flight.lay_edged(c, layer, .wine);
}

pub fn thorn(c: Canvas, at: [2]f64, a: f64, from: f64, to: f64, fat: f64, color: Color) void {
    var d = from;
    while (d <= to) : (d += 0.5) {
        const part = (d - from) / @max(1, to - from);
        const rise = if (from > 0) @min(1, part * 4) else 1;
        const half = fat * (1 - part) * rise;
        var v = -half;
        while (v <= half) : (v += 0.5) {
            c.put(at[0] + @cos(a) * d - @sin(a) * v, at[1] + @sin(a) * d + @cos(a) * v, color);
        }
    }
}

/// the grass lit round a bright thing
pub fn light(c: Canvas, x: f64, r: f64, near: Color) void {
    if (r < 1) return;
    // a small steady light only dapples the grass
    const most: f64 = if (near == .lime) 0.5 else 1;
    for (0..c.h) |row| for (0..c.w) |column| {
        const px = float(column);
        const py = float(row);
        const d = std.math.hypot(px - x, (py - ground) * 2.4) / r;
        if (d > 1) continue;
        const index = c.px[row * c.w + column];
        const grass = index == @backingInt(Color.green) or index == @backingInt(Color.lime);
        if (!grass) continue;
        if (near != .lime and d < 0.5 and Canvas.keep_at(px, py, 0.7 - d)) {
            c.set(column, row, near);
        } else if (Canvas.keep_at(px, py, @min(most, 1.3 * (1 - d)))) c.set(column, row, .lime);
    };
}

/// burnt grass: a torn flat patch with tongues, eaten from its rim
pub fn scorch(c: Canvas, x: f64, r: f64, age: usize, life: f64, seed: usize) void {
    const k = float(age);
    if (k > life) return;
    const grown = r * @min(1, (k + 1) / 3);
    const kept = @min(1, 2 * (1 - k / life));
    var dy: f64 = -3;
    while (dy <= 4) : (dy += 1) {
        var dx = -r * 1.4;
        while (dx <= r * 1.4) : (dx += 1) {
            const y = ground + 1 + dy;
            const lane: usize = @intFromFloat(@abs(dx) / 2 + if (dx < 0) @as(f64, 40) else 0);
            const torn = 0.75 + 0.5 * noise(lane, seed);
            const d = std.math.hypot(dx / torn, dy * 2.8) / @max(1, grown);
            if (d > 1) continue;
            const px = @round(x) + dx;
            if (!Canvas.keep_at(px, y, kept * (1.5 - d))) continue;
            const cell: usize = @intFromFloat((dx + 60) * 11 + (dy + 5) * 131);
            const ember = k < 16 and noise(cell / 2, seed + age / 4) > 0.88;
            const burnt: Color = if (d < 0.55) .ink else .wine;
            c.put(px, y, if (ember) .orange else burnt);
        }
    }
}

/// dust pushed out flat to both sides: spikes first, then balls, the middle empty
pub fn dust(c: Canvas, x: f64, y: f64, big: f64, age: usize, tones: [3]Color) void {
    const k = float(age);
    if (k > 13) return;
    const far = 5 + 14 * big * ease.out(.cubic, k / 13);
    const seed: usize = @intFromFloat(@abs(x));
    for ([2]f64{ -1, 1 }) |side| {
        if (age < 3) for (0..3) |i| {
            const s = float(i);
            const a: f64 = if (side > 0) -0.2 - s * 0.32 else std.math.pi + 0.2 + s * 0.32;
            const from = [2]f64{ x + side * 3, y };
            const half = (1.5 - s * 0.3) * big;
            thorn(c, from, a, 2, far + 5 - s * 3, half + 0.8, tones[2]);
            thorn(c, from, a, 2, far + 3 - s * 3, half, tones[0]);
        } else for ([3]Color{ tones[2], tones[1], tones[0] }, 0..) |tone, pass| for (0..3) |i| {
            const s = float(i);
            const roll = noise(i, seed + @as(usize, if (side > 0) 7 else 0));
            const r = (2.5 - s * 0.7) * big * (1.1 - k / 13) * (0.7 + 0.6 * roll);
            const px = x + side * (far - s * (2 + 2 * roll) * big);
            const py = y - r * 0.7 - roll * k * 0.22;
            const grown = ([3]f64{ 0.8, 0, -0.35 * r - 0.3 })[pass];
            if (r < 0.6 or r + grown < 0.4) continue;
            const up = float(pass) * 0.25;
            c.disc(px - up, py - up, r + grown, tone, 1);
        };
    }
}
