//! what a blow leaves by level: clods, splinters of light, flames, the broken ground

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const palm_parts = @import("palm_parts.zig");

const float = palm_parts.float;
const ground = palm_parts.ground;

const Color = palm_parts.Color;
const steel = [4]Color{ .snow, .sand, .orange, .rust };
const violet = [4]Color{ .snow, .peach, .pink, .purple };
const fire = [4]Color{ .snow, .sand, .orange, .red };
pub const ramps = [3]*const [4]Color{ &steel, &violet, &fire };

/// what a level throws off: clods and grass, splinters of light, tongues of flame
pub fn bits(c: Canvas, at: [2]f64, age: usize, seed: usize, level: usize, size: f64) void {
    switch (level) {
        1 => kit.clods(c, at, age, seed, .{ .n = 7, .up = 2 + size, .grass = true }),
        2 => {
            palm_parts.scatter(c, age, at, seed, .{
                .count = 6,
                .spread = 2.8,
                .speed = 2.4 + size,
                .life = 20,
                .ramp = &.{ .ink, .purple, .pink, .peach, .snow },
            });
            steam(c, at, age, seed);
        },
        else => for (0..6) |k| {
            const life = 16 - k;
            if (age >= life) continue;
            const a = -0.35 - 2.4 * float(k) / 5;
            const p = palm_parts.fall(at, a, 1.6 + size * 0.8, 0.2, float(age));
            const long = (5 + 6 * palm_parts.noise(k, age / 2 + seed)) *
                (1 - float(age) / float(life));
            tongue(c, p, palm_parts.up - 0.3, long);
        },
    }
}

pub fn tongue(c: Canvas, root: [2]f64, aim: f64, long: f64) void {
    palm_parts.blade(c, root, aim, long, 5, .red);
    palm_parts.blade(c, root, aim, long * 0.75, 3.4, .orange);
    palm_parts.blade(c, root, aim, long * 0.45, 2, .sand);
}

/// two flat jets out of the ankle
fn steam(c: Canvas, at: [2]f64, age: usize, seed: usize) void {
    if (age > 8) return;
    for ([2]f64{ -1, 1 }) |side| {
        const near = float(age) * 2.4;
        const root = [2]f64{ at[0] + side * (4 + near), at[1] - 3 - palm_parts.noise(seed, 3) * 3 };
        const aim = if (side < 0) palm_parts.left + 0.3 else -0.3;
        palm_parts.blade(c, root, aim, 11 - float(age), 4 - float(age) * 0.4, .peach);
        palm_parts.blade(c, root, aim, 6 - float(age) * 0.6, 2, .snow);
    }
}

/// a weight comes down at `x`: cracks, dust to both sides, the level's own bits
pub fn stamp(c: Canvas, x: f64, age: usize, level: usize) void {
    if (age > 34) return;
    const size = float(level);
    const keep = 1.7 - float(age) / 20;
    palm_parts.cracks(c, x, (12 + 5 * size) * @min(1, float(age + 1) / 3), 5 + level, 3, keep);
    if (level == 3) {
        palm_parts.glow(c, x, 26 * @min(1, 2 - float(age) / 17), .orange, age);
        for (0..7) |k| {
            const long = (4 + 7 * palm_parts.noise(k, age / 3)) * (1 - float(age) / 34);
            tongue(c, .{ x - 12 + 4 * float(k), ground + 1 + float(k % 2) }, palm_parts.up, long);
        }
    }
    if (age < 5) for ([2]f64{ -1, 1 }) |side| for (0..3) |k| {
        const aim = if (side < 0) palm_parts.left + 0.2 * float(k) else -0.2 * float(k);
        const from = palm_parts.polar(.{ x + side * 8, ground }, aim, float(age) * 3);
        const long = (9 + 4 * size - 4 * float(k)) * (1 - float(age) / 7);
        palm_parts.blade(c, from, aim, long, 4, ramps[level - 1][@min(3, 1 + k)]);
        palm_parts.blade(c, from, aim, long * 0.6, 2, .snow);
    };
    palm_parts.puff(c, age, .{ x - 15, ground + 1 }, 5, .{ .push = -2.6, .size = 3 + size * 0.5 });
    palm_parts.puff(c, age, .{ x + 18, ground + 1 }, 8, .{ .push = 2.6, .size = 4 + size * 0.5 });
    bits(c, .{ x, ground - 1 }, age, 17, level, 1.2 + size * 0.4);
}
