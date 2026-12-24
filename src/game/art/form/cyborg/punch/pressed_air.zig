//! the waves the ram drives out of the far side of a foe, another make a stage

const ease = @import("engine:ease.zig");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const flame = @import("flame.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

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
    // red: barbs stand out of its front
    barbs: bool = true,
};

pub const air = flame.air;

/// px from where it starts to its front
pub fn front_of(how: Wave) f64 {
    return how.far * ease.out(.cubic, float(how.age) / float(how.life));
}

fn bent(x: f64, deep: f64, v: f64) f64 {
    return x + deep * (@sqrt(@max(0, 1 - v * v)) - 1);
}

/// a thin open wave: runs, thins, breaks up
pub fn bow(pen: anytype, from: [2]f64, how: Wave) void {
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
            if (cyborg_ink.noise(row / 5, how.seed) < (u - 0.5) * 2.2) continue;
        } else if (u > 0.55) {
            if (v > 1.6 * (1 - u) + 0.25 * cyborg_ink.noise(row / 2, how.seed)) continue;
        }
        // violet: the wave is split, its halves drift apart
        const split = if (how.stage == 4) 1 + 4 * u else 0;
        if (@abs(dy) < split) continue;
        const front = bent(x, half * hollow, v) + jag(how, row, v);
        const inner = if (dy < 0) row + 1 else row - 1;
        const next = bent(x, half * hollow, @max(0, v - 1 / half)) + jag(how, inner, v);
        const deep = @max(next - front + 1, thick * (1 - v * v * 0.8)) + licks(how, row, v);
        var d: f64 = 0;
        while (d < deep) : (d += 1) {
            pen.put(front - d, from[1] + dy, flame.tone_at(how.ramp, d / deep, 0.25, 0.65));
        }
    }
    if (how.stage == 5 and how.barbs) for ([_]f64{ -0.42, 0, 0.42 }) |v| {
        const at = [2]f64{ bent(x, half * hollow, @abs(v)) - 0.5, from[1] + v * half };
        flame.tongue(pen, at, v * 40, .{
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
    return long * cyborg_ink.noise(row / 2, how.seed + how.age / 2) * (1 - v * 0.6) *
        (1 - float(how.age) / float(how.life));
}

/// the grass pressed flat under the way of the air
pub fn furrow(on: anytype, stage: usize, x: f64, floor: f64, age: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const life = 12 + stage * 4;
    if (age > life or stage < 2) return;
    const grade = float(stage);
    const long = (14 + grade * 9) * ease.out(.cubic, flame.part(age, 0, 8));
    const worn = @max(0, float(age) / float(life) - 0.45) * 1.9;
    var d: f64 = 0;
    while (d < long) : (d += 1) {
        const column: usize = @intFromFloat(d);
        const wide = 1 + (d / long) * (1.2 + grade * 0.6);
        for ([_]f64{ -1, 1 }) |side| {
            if (cyborg_ink.noise(column / 3, 7) < worn) continue;
            const y = floor + 1 + side * wide;
            pen.put(x + d, y, if (column % 7 < 4) .rust else .wine);
            if (column % 5 == 0) pen.put(x + d + 1, y + side, .lime);
        }
        if (cyborg_ink.noise(column / 4, 5) > 0.35 + worn) pen.put(x + d, floor + 1, .lime);
    }
}
