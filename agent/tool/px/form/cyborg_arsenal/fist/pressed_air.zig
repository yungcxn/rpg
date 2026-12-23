//! the waves the ram drives out of the far side of a foe, another make a stage

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const bout = @import("bout.zig");

const Color = kit.Color;
const float = kit.float;
const ground = kit.ground;

pub const Wave = struct {
    stage: usize,
    age: usize,
    life: usize,
    // the way it runs, its height, its depth
    far: f64,
    tall: f64,
    thick: f64,
    ramp: []const Color,
    seed: usize,
    // of a hit before the last: gone while it still is a wave
    small: bool = false,
};

/// what one hit sends out: a breath of air at a tap, one wave at a hit, one a stage at the last
pub fn hit(scene: bout.Scene, c: Canvas, blow: bout.Blow, i: usize, age: usize) !void {
    const layer = try kit.fresh(scene.cast);
    const when = blow.hits[i];
    const is_last = i + 1 == blow.hits.len;
    const from = scene.fist(when);
    const grade = float(blow.stage);
    if (blow.stage == 0) {
        bow(layer, .{ from[0] + 15, from[1] }, .{
            .stage = 0,
            .age = age,
            .life = if (is_last) 9 else 7,
            .far = 14,
            .tall = if (is_last) 15 else 11,
            .thick = 3,
            .ramp = blow.ramp(),
            .seed = when,
            .small = true,
        });
        return kit.lay(c, layer, .wine, ground + 3);
    }
    for (0..if (is_last) blow.stage else 1) |k| {
        if (age < k) continue;
        const small = 1 - 0.13 * float(k);
        const brass: f64 = if (is_last) 4 else 2.6;
        const other = if (is_last and k == 0) 5 + grade * 0.5 else 5;
        const thick = if (blow.stage == 1) brass else other;
        const at = [2]f64{
            from[0] + (if (is_last) @as(f64, 25) else 19) - 3 * float(k),
            if (is_last) ground - 8 - grade else from[1] - 1,
        };
        const how: Wave = .{
            .stage = blow.stage,
            .age = age - k,
            .life = if (is_last) 14 - k else 10,
            // a small one leaves the second foe behind before it thins out
            .far = if (is_last) (36 + grade * 6.5) * small else 48,
            .tall = if (is_last) (17 + grade * 6.5) * small else 11 + grade * 2 + float(i) * 1.5,
            .thick = thick,
            .ramp = bout.air(blow.stage),
            .seed = when + k,
            .small = !is_last,
        };
        bow(layer, at, how);
        kit.lay(c, layer, .ink, ground + 3);
    }
}

fn bent(x: f64, deep: f64, v: f64) f64 {
    return x + deep * (@sqrt(@max(0, 1 - v * v)) - 1);
}

/// a thin open wave: runs, thins, breaks up
fn bow(c: Canvas, from: [2]f64, how: Wave) void {
    if (how.age >= how.life) return;
    const u = float(how.age) / float(how.life);
    // no wave ends as a dot
    const ends: f64 = ([_]f64{ 0.55, 0.55, 0.72, 0.72, 0.62, 0.72 })[how.stage];
    if (u > ends and (how.small or (how.stage == 1 and u > 0.72))) return;
    const x = from[0] + how.far * ease.out(.cubic, u);
    const born: f64 = if (how.stage <= 1) 0.9 else 0.6;
    const half = how.tall / 2 * @min(1.1, born + 1.5 * u);
    // brass is the plain one: a bow that is open from its first frame
    const hollow: f64 = if (how.stage <= 1) 1 else 0.62;
    const thick = how.thick * (1 - u) + 0.6;
    var dy = -@round(half);
    while (dy <= half) : (dy += 1) {
        const v = @abs(dy) / half;
        const row: usize = @intFromFloat(dy + 50);
        // brass tears into pieces, the others wear off from their ends
        if (how.stage == 1) {
            if (kit.noise(row / 5, how.seed) < (u - 0.5) * 2.2) continue;
        } else if (u > 0.55 and v > 1.6 * (1 - u) + 0.25 * kit.noise(row / 2, how.seed)) continue;
        // violet: the wave is split, its halves drift apart
        const split = if (how.stage == 4) 1 + 4 * u else 0;
        if (@abs(dy) < split) continue;
        const front = bent(x, half * hollow, v) + jag(how, row, v);
        const inner = if (dy < 0) row + 1 else row - 1;
        const next = bent(x, half * hollow, @max(0, v - 1 / half)) + jag(how, inner, v);
        const deep = @max(next - front + 1, thick * (1 - v * v * 0.8)) + licks(how, row, v);
        var d: f64 = 0;
        while (d < deep) : (d += 1) {
            c.put(front - d, from[1] + dy, bout.tone_at(how.ramp, d / deep, 0.25, 0.65));
        }
    }
    if (how.stage == 5) for ([_]f64{ -0.42, 0, 0.42 }) |v| {
        // red: barbs stand out of its front
        const at = [2]f64{ bent(x, half * hollow, @abs(v)) - 0.5, from[1] + v * half };
        bout.tongue(c, at, v * 40, .{
            .long = 7 * (1 - u) + 1,
            .wide = 4 * (1 - u) + 1,
            .root = 0.2,
            .ramp = how.ramp,
            .white = 0.3,
        });
    };
}

// blue: the wave is a bolt, bent every sixth row
fn jag(how: Wave, row: usize, v: f64) f64 {
    if (how.stage != 2) return 0;
    // a small one points ahead, a tall one is an uneven fork
    const step = (row + @as(usize, if (how.tall > 25) 1 else 4)) % 12;
    const out = float(if (step < 6) step else 12 - step);
    return (out - 3) * 1.3 * (1 - 0.3 * v);
}

// orange: flames drawn out behind it; brass: a few hairs of air
fn licks(how: Wave, row: usize, v: f64) f64 {
    if (how.stage != 3 and (how.stage != 1 or how.small)) return 0;
    const long: f64 = if (how.stage == 3) 7 else 3;
    return long * kit.noise(row / 2, how.seed + how.age / 2) * (1 - v * 0.6) *
        (1 - float(how.age) / float(how.life));
}

/// the grass pressed flat under the way of the air
pub fn furrow(c: Canvas, blow: bout.Blow, x: f64, age: usize) void {
    const life = 12 + blow.stage * 4;
    if (age > life or blow.stage < 2) return;
    const grade = float(blow.stage);
    const long = (14 + grade * 9) * ease.out(.cubic, bout.part(age, 0, 8));
    const worn = @max(0, float(age) / float(life) - 0.45) * 1.9;
    var d: f64 = 0;
    while (d < long) : (d += 1) {
        const column: usize = @intFromFloat(d);
        const wide = 1 + (d / long) * (1.2 + grade * 0.6);
        for ([_]f64{ -1, 1 }) |side| {
            if (kit.noise(column / 3, 7) < worn) continue;
            const y = ground + 1 + side * wide;
            c.put(x + d, y, if (column % 7 < 4) .rust else .wine);
            if (column % 5 == 0) c.put(x + d + 1, y + side, .lime);
        }
        if (kit.noise(column / 4, 5) > 0.35 + worn) c.put(x + d, ground + 1, .lime);
    }
}
