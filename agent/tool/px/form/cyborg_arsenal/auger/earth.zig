//! what the drill does to the ground: holes, walls of earth, dust

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");

const float = kit.float;
const ground = kit.ground;

/// a hole seen from above: a crumbled rim, a lit far wall, the dark
pub fn mouth(c: Canvas, x: f64, wide: f64) void {
    if (wide < 1) return;
    form_fx.oval(c, x, ground + 1, wide + 2, wide * 0.28 + 1.6, .wine, 1);
    form_fx.oval(c, x, ground + 0.4, wide + 1, wide * 0.28 + 1, .orange, 1);
    form_fx.oval(c, x, ground + 1, wide, wide * 0.28 + 0.4, .rust, 1);
    form_fx.oval(c, x, ground + 1.6, wide - 0.6, wide * 0.26, .ink, 1);
}

pub const Side = enum { behind, front };

/// loose soil: unequal walls of earth that hang and drop
pub fn soil(c: Canvas, layer: Canvas, x: f64, age: usize, size: f64, side: Side) void {
    if (age < 13) {
        const columns: []const [3]f64 = switch (side) {
            .behind => &.{ .{ -8, -24, 34 }, .{ 7, 16, 40 }, .{ 0, -3, 46 } },
            .front => &.{ .{ -9, -30, 20 }, .{ 9, 32, 23 }, .{ -3, -12, 13 } },
        };
        const now = float(age);
        const rise = ease.out(.quart, (now + 1) / 5);
        const sink = @max(0, now - 5) / 8;
        for (columns, 0..) |column, k| {
            const root = [2]f64{ x + column[0] * size, ground + 1 };
            const long = size * column[2] * rise * (1 - sink * sink);
            const end = kit.polar(root, -90 + column[1], long);
            const wide = 10 * size * (1 - sink * 0.6);
            const tones: []const kit.Color = if (k % 2 == 0) &kit.soil else &.{ .rust, .wine };
            kit.bar(layer, root, end, wide, 0.8, tones);
            for ([3]f64{ 0.45, 0.62, 0.8 }, 0..) |part, n| {
                const way: f64 = if (n % 2 == 0) 1 else -1;
                const from = kit.mix(root, end, part - 0.25);
                const aim = -90 + column[1] + way * 38;
                const point = kit.polar(kit.mix(root, end, part), aim, 6 * size);
                kit.bar(layer, from, point, wide * 0.45, 0.8, tones);
            }
        }
        if (age > 4) kit.tear(layer, float(age - 4) * 0.1, 5);
        kit.lay(c, layer, .ink, ground + 2);
    }
    if (side == .behind) return;
    const count: usize = @intFromFloat(4 + 12 * size);
    kit.clods(c, .{ x, ground - 4 }, age, 50, .{
        .n = count,
        .up = 2.6 + 2.4 * size,
        .out = 2.6 * size,
        .grass = true,
        .rest = 16,
    });
    dust(c, x, age, 3.4 * @sqrt(size));
}

pub fn dust(c: Canvas, x: f64, age: usize, r: f64) void {
    for (0..4) |k| {
        const way: f64 = if (k % 2 == 0) 1 else -1;
        const far = 9 + 13 * ease.out(.cubic, float(age) / 18) + 4 * float(k / 2);
        if (age > 2) kit.puff(c, x + way * far * r / 3.4, ground - 2, r, age - 2 + k, 22, k);
    }
}
