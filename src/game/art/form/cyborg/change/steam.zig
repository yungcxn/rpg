//! the change's air: steam out of a joint, dust driven along the ground

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

const Puffs = struct { n: usize, aim: f64, fan: f64, size: f64, life: f64 };

/// white clouds out of a joint: they shoot out, slow, rise, thin to nothing
pub fn puffs(on: anytype, from: [2]f64, age: usize, seed: usize, how: Puffs) void {
    const pen = cyborg_ink.in_light(on, &.{});
    for (0..how.n) |k| {
        const late = k / 2;
        if (age < late) continue;
        const u = float(age - late) / (how.life * (0.7 + 0.5 * noise(k + seed, 6)));
        if (u >= 1) continue;
        const aim = how.aim + (noise(k * 3 + seed, 2) - 0.5) * 2 * how.fan;
        const far = (5 + 7 * noise(k * 5 + seed, 8)) * ease.out(.cubic, u);
        const p = cyborg_ink.polar(from, aim, far);
        const r = how.size * (0.55 + 0.75 * trig.sin(u * std.math.pi));
        const keep = if (u < 0.55) 1 else 1 - (u - 0.55) * 1.9;
        cyborg_ink.disc(pen, p[0], p[1] - u * u * 7 + 1, r, .sky, keep);
        cyborg_ink.disc(pen, p[0] - 0.5, p[1] - u * u * 7, r * 0.75, .snow, keep);
    }
}

pub const Roll = struct {
    wide: f64,
    tall: f64,
    life: f64,
    seed: usize = 0,
    /// from its foot up
    tones: [3]Color = .{ .rust, .sand, .peach },
};
/// what is driven along where he stands in water
pub const foam = [3]Color{ .blue, .sky, .snow };

/// dust driven along the ground to both sides, one low cloud each: its head tall and lumpy, its
/// tail let go, then torn open; `at` on his feet's line
pub fn roll(on: anytype, at: [2]f64, age: usize, how: Roll) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const u = float(age + 1) / how.life;
    if (u >= 1) return;
    const front = how.wide * ease.out(.cubic, u);
    const tail = front * @max(0, u - 0.15) * 0.9;
    for ([_]f64{ -1, 1 }, 0..) |side, half| {
        var far = tail;
        while (far <= front) : (far += 1) {
            const v = (far - tail) / @max(1, front - tail);
            const head = if (v > 0.8) @sqrt((1 - v) / 0.2) else 1;
            const lump = trig.sin(far * 0.8 + float(how.seed + half * 3)) +
                trig.sin(far * 0.37) * 0.8;
            const high = (how.tall * (0.3 + 0.7 * v) + lump) * head * (1 - 0.4 * u);
            var up: f64 = 0;
            while (up <= high) : (up += 1) {
                const column: usize = @intFromFloat(far / 2);
                const row: usize = @intFromFloat(up / 2);
                const gone = noise(column + how.seed * 7 + half * 40, row) < (u - 0.35) * 1.6;
                if (gone) continue;
                const light = up / @max(1, high);
                const tone = @as(usize, @intFromBool(light > 0.3)) + @intFromBool(light > 0.78);
                pen.put(at[0] + side * far, at[1] + 1 - up, how.tones[tone]);
            }
        }
    }
}
