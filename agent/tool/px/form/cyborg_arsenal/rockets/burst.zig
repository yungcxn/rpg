//! what a rocket leaves where it ends: the blast, what it throws, the burnt ground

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
    // white first, smoke last
    ramp: []const Color,
    seed: usize,
    // the way the blast is blown, degrees, and how much of it goes there
    blown: f64 = -90,
    cone: f64 = 0.35,
    tongues: usize = 9,
    plates: usize = 4,
    clods: usize = 0,
    life: f64 = 26,
    // lit side, body, shaded side, edge
    tones: [4]Color = .{ .peach, .rust, .rust, .wine },
};

pub fn blast(arena: std.mem.Allocator, c: Canvas, b: Blast, age: usize, part: Part) !void {
    const k = float(age);
    switch (part) {
        .cloud => if (k >= 2 and k < b.life) try cloud(arena, c, b, k),
        .fire => {
            if (k < 12) flare(c, b, k);
            if (age >= 2) thrown(c, b, k);
        },
    }
}
pub const Part = enum { cloud, fire };

/// torn tongues out of one point, whole and white at once, then hollowed from the middle until
/// only their tips fly on
fn flare(c: Canvas, b: Blast, k: f64) void {
    const blown = std.math.degreesToRadians(b.blown);
    const open = ([_]f64{ 0.72, 1.1, 1.18, 1.22, 1.26 })[@min(4, @as(usize, @intFromFloat(k)))] +
        @max(0, k - 4) * 0.025;
    const eaten = if (k < 4) 0 else @min(1.2, (k - 2.6) * 0.115);
    const cool = @max(0, k - 1) * 0.42;
    const thin = 1 - @max(0, k - 4) * 0.085;
    const reach = b.size * 3.4;
    var dy = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const down = if (dy > 0) dy * 1.7 else dy;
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
            if (d / (b.size * 1.5) < hole * 1.15 and k >= 4) continue;
            const heat = cool + q * q * (2.1 + k * 0.12) + @max(0, d / b.size - 1) * 0.5;
            const last = float(b.ramp.len - 1);
            if (heat >= last + 0.4 and k > 4) continue;
            const pick: usize = @intFromFloat(std.math.clamp(heat, 0, last));
            c.put(@round(b.at[0]) + dx, @round(b.at[1]) + dy, b.ramp[pick]);
        }
    }
}

const lobe_count = 9;

/// the smoke rolling out from behind the fire: lit from below at first, then torn by its curls
fn cloud(arena: std.mem.Allocator, c: Canvas, b: Blast, k: f64) !void {
    const layer = try flight.blank(arena, c);
    const Lobe = struct { x: f64, y: f64, r: f64 };
    var all: [lobe_count]Lobe = undefined;
    const old = k / b.life;
    const open = ease.out(.cubic, @min(1, (k - 1) / 10));
    const blown = std.math.degreesToRadians(b.blown);
    for (&all, 0..) |*lobe, i| {
        const a = std.math.pi + (float(i) + 0.5) / lobe_count * std.math.pi +
            (noise(i, b.seed) - 0.5) * 0.5;
        const far = b.size * (0.35 + 1.0 * noise(b.seed, i)) * open;
        const grown = b.size * (0.2 + 0.26 * noise(i + 3, b.seed)) * (0.45 + 0.55 * open);
        const gone = @max(0, old - 0.4) * (1.5 + noise(i, 77));
        lobe.* = .{
            .x = b.at[0] + @cos(a) * far * 1.15 + @cos(blown) * b.cone * far * 0.8,
            .y = b.at[1] + @sin(a) * far * 0.8 - k * (0.18 + 0.22 * noise(i, 4)) +
                @sin(blown) * b.cone * far * 0.4,
            .r = @max(0, grown * (1 - gone)),
        };
    }
    for (all) |lobe| if (lobe.r > 0.7) layer.disc(lobe.x, lobe.y, lobe.r + 0.9, b.tones[3], 1);
    for (all) |lobe| if (lobe.r > 0.7) layer.disc(lobe.x, lobe.y, lobe.r, b.tones[2], 1);
    for (all) |lobe| if (lobe.r > 0.7) {
        // a lit rim on top, not a shine in the middle
        layer.disc(lobe.x - 0.4, lobe.y - 0.6, lobe.r * 0.86, b.tones[0], 1);
        layer.disc(lobe.x, lobe.y + 0.4, lobe.r * 0.84, b.tones[1], 1);
        layer.disc(lobe.x + 0.7, lobe.y + lobe.r * 0.4, lobe.r * 0.62, b.tones[2], 1);
        // the fire under it
        if (k < 9) layer.disc(
            lobe.x + (b.at[0] - lobe.x) * 0.25,
            lobe.y + lobe.r * 0.6,
            lobe.r * (0.55 - k * 0.05),
            b.ramp[if (k < 6) 2 else 3],
            1,
        );
    };
    if (old > 0.24) for (all, 0..) |lobe, i| {
        // eaten from below: a cap is left of each, then a hook, then nothing
        const turn = std.math.pi / 2.0 + (noise(i, b.seed + 60) - 0.5) * 2;
        const hole = (old - 0.24) * 1.7 * lobe.r + 0.4;
        const x = lobe.x + @cos(turn) * lobe.r * 0.6;
        flight.erase(layer, x, lobe.y + @sin(turn) * lobe.r * 0.6, hole);
    };
    flight.lay(c, layer);
}

/// earth and cut grass off the ground, turning as they fly
pub fn turf(c: Canvas, x: f64, y: f64, k: f64, seed: usize, way: f64) void {
    if (k > 12) return;
    const step: usize = @intFromFloat(k / 2);
    const far = (2 + 5 * noise(seed, 3)) * way * (1 - @exp(-k / 5));
    const up = (3 + 9 * noise(seed, 8)) * (1 - @exp(-k / 3)) - 0.1 * k * k;
    if (up < -1) return;
    const px = x + far;
    const py = y - up;
    if (seed % 3 == 0) return form_fx.stamp(c, clod_rows[(seed + step) % 3], px, py, 1);
    // a blade of grass, end over end
    const a = noise(seed, 1) * 6 + k * 0.7 * way;
    const ends = [2]f64{ @cos(a) * 1.6, @sin(a) * 1.6 };
    c.line(px - ends[0], py + 1 - ends[1], px + ends[0], py + 1 + ends[1], &.{.navy});
    c.line(px - ends[0], py - ends[1], px + ends[0], py + ends[1], &.{.lime});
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

const plate_rows = [_][]const []const u8{
    Canvas.rows(&.{ "kkk.", "kWyk", ".kbk", "..k." }),
    Canvas.rows(&.{ ".kkk", "kWyk", "kkk." }),
    Canvas.rows(&.{ ".kk.", "kWk.", "kybk", ".kk." }),
    Canvas.rows(&.{ "kk..", "kWkk", "kkyk", "..kk" }),
};
const clod_rows = [_][]const []const u8{
    Canvas.rows(&.{ ".kk.", "klgk", "kuwk", ".kk." }),
    Canvas.rows(&.{ "kkk.", "kluk", ".kwk", "..k." }),
    Canvas.rows(&.{ ".kk", "kuk", "kwk", ".k." }),
};

fn thrown(c: Canvas, b: Blast, k: f64) void {
    if (k > 20) return;
    const count = b.plates + b.clods;
    for (0..count) |i| {
        const earth = i >= b.plates;
        const a = std.math.degreesToRadians(b.blown * b.cone + -90 * (1 - b.cone)) +
            (noise(i, b.seed + 40) - 0.5) * 2.4;
        const speed = (1.4 + 1.5 * noise(b.seed + 40, i)) * (0.6 + b.size * 0.05);
        const p = arc(b, a, speed, k);
        if (p[1] > ground + 2) continue;
        const was = arc(b, a, speed, @max(0, k - 2.2));
        if (!earth and k < 12) {
            const heat: usize = @intFromFloat(@min(float(b.ramp.len - 1), 1 + k / 3.5));
            c.line(was[0], was[1], p[0], p[1], &.{ b.ramp[heat], b.ramp[heat] });
        }
        if (k > 14) {
            // burnt down to a crumb
            c.line(p[0], p[1], p[0] + 1, p[1], &.{ .ink, if (earth) .rust else .sky });
            continue;
        }
        const step: usize = @intFromFloat(k / 2);
        const rows = if (earth) clod_rows[(i + step) % clod_rows.len] else plate_rows[
            (i + step) % plate_rows.len
        ];
        form_fx.stamp(c, rows, p[0], p[1], 1);
    }
}

fn arc(b: Blast, a: f64, speed: f64, k: f64) [2]f64 {
    // most of the way in the first third, then it hangs and drops
    const far = b.size * 0.5 + speed * 9 * (1 - @exp(-k / 6));
    return .{ b.at[0] + @cos(a) * far * 1.5, b.at[1] + @sin(a) * far + 0.07 * k * k };
}

/// a feast rocket's sparks: thrown wide, then they hang and weep down in long tails
pub fn sparks(c: Canvas, b: Blast, k: f64, count: usize, long: f64) void {
    for (0..count) |i| {
        const a = (float(i) + noise(i, b.seed) * 0.7) / float(count) * std.math.tau;
        const speed = b.size * (0.2 + 0.13 * noise(b.seed, i + 9));
        const life = long * (0.7 + 0.5 * noise(i, b.seed + 3));
        if (k > life) continue;
        var s: f64 = 0;
        while (s < 5.5) : (s += 0.35) {
            const then = k - s;
            if (then < 0) break;
            const far = speed * 6 * (1 - @exp(-then / 4.5));
            const x = b.at[0] + @cos(a) * far * 1.25;
            const y = b.at[1] + @sin(a) * far * 0.95 + 0.028 * then * then;
            if (y > ground + 1) continue;
            const heat = k / life * 1.6 + s * 0.45;
            const pick: usize = @intFromFloat(@min(float(b.ramp.len - 2), heat));
            c.put(x, y, b.ramp[pick]);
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
