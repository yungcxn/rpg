//! the balls of the sky and of his ship: hot iron, chain shot

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const iron_px = @import("../gun/piece/iron_px.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const canvas = @import("canvas.zig");
const Color = palette.Color;

const cold = iron_px.of(3);

pub fn ball(pen: anytype, at: [2]f64) void {
    iron_px.ball(pen, at, &cold);
}

/// a glowing one, lit from its upper left, ink round it
pub fn hot(pen: anytype, at: [2]f64, radius: f64) void {
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]);
    const inside = (radius + 0.2) * (radius + 0.2);
    var b = -radius - 1;
    while (b <= radius + 1) : (b += 1) {
        var a = -radius - 1;
        while (a <= radius + 1) : (a += 1) {
            const far = a * a + b * b;
            // a px beside it: one step nearer to its middle it is in it
            const beside = far + 1 - 2 * @max(@abs(a), @abs(b));
            if (far >= inside and beside >= inside) continue;
            pen.put(x + a, y + b, if (far < inside) heat(a, b, radius) else .ink);
        }
    }
}

fn heat(a: f64, b: f64, radius: f64) Color {
    const wide_light = radius > 2 and a + b >= -3 and @max(a, b) == -1;
    if (wide_light or (a == -1 and b == -1)) return .snow;
    if (a + b < -1) return .sand;
    return if (a + b < 2) .orange else .red;
}

/// two small ones on a chain, they whirl
pub fn chain(on: anytype, at: [2]f64, age: u32) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const middle: [2]f64 = .{ number.half_even(at[0]), number.half_even(at[1]) };
    const long = 6;
    const turn = cyborg_ink.float(age) * 0.8;
    const way: [2]f64 = .{ trig.cos(turn), trig.sin(turn) };
    var own: canvas.Of(64, 24) = undefined;
    own.begin_round(.{ 0, 0 });
    const apart = own.pen(.{ 0, 0 });
    for (0..long * 2 + 1) |link| {
        const far = cyborg_ink.float(link) - long;
        const color: Color = if ((link + long) % 2 == 1) .sky else .blue;
        apart.put(way[0] * far, way[1] * far, color);
    }
    for ([2]f64{ -long, long }) |far|
        iron_px.ball(apart, .{ way[0] * far, way[1] * far }, &iron_px.small);
    own.lay(pen, .{ .at = middle, .ink = true });
}

test "shot: the balls keep the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    ball(pen, .{ 20.3, 30.5 });
    for (2..7) |radius| hot(pen, .{ 20.3, 30.5 }, cyborg_ink.float(radius));
    for (0..16) |age| chain(pen, .{ 50, 50 }, @intCast(age));
    try t.expectEqual(@as(u64, 5562201558006030692), sum);
}
