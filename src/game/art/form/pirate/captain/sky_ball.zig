//! a ball out of the sky: its shadow on the spot from the first frame, then it comes down aslant

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Ray = @import("../gun/piece/Ray.zig");
const PoleFires = @import("PoleFires.zig");
const canvas = @import("canvas.zig");
const letters = @import("letters.zig");
const pens = @import("pens.zig");
const hot_shot = @import("hot_shot.zig");
const Color = palette.Color;

// px over the spot it comes from, and px to its side
const height = 105;
const slant = 22;

pub const Ball = struct {
    level: u2,
    /// the spot on the ground
    at: [2]f64,
    /// strip frames it falls: it lands on frame `frames`, the last it is drawn
    frames: u32,
    size: f64 = 1,
    /// it comes from behind him, over his right shoulder where he looks left
    left: bool = false,

    // how far down it is, 0 to 1
    fn fallen(fall: Ball, age: u32) f64 {
        const share = cyborg_ink.float(age) / cyborg_ink.float(fall.frames);
        return number.power(1.5, share);
    }
};

/// where it will strike: the foes' warning, flat on the ground
pub fn warning(on: anytype, fall: Ball, age: u32) void {
    if (age > fall.frames) return;
    const near = fall.fallen(age);
    const pen = scraps_shape.spot(on, fall.at).in_light(&.{});
    const wide = 4 + (4 + 2 * cyborg_ink.float(fall.level)) * near;
    const per_px = 1 / wide;
    const color: Color = if (near > 0.45) .navy else .green;
    var b: f64 = -6;
    while (b <= 6) : (b += 1) {
        const down = b * per_px * (1.0 / 0.42);
        var a = -number.half_even(wide);
        while (a <= wide) : (a += 1) {
            const across = a * per_px;
            if (across * across + down * down <= 1) pen.put(a, b, color);
        }
    }
}

/// over all: the ball, its tail of gold, a skull on the trident's
pub fn draw(on: anytype, fall: Ball, age: u32) void {
    if (age > fall.frames) return;
    const l = fall.level - 1;
    const pen = pens.mirrored(on, number.half_even(fall.at[0]), fall.left);
    const radius = ([3]f64{ 3, 4, 5 })[l] * @sqrt(fall.size);
    const tail = ([3]f64{ 15, 24, 38 })[l] * fall.size;
    const left = 1 - fall.fallen(age);
    const at: [2]f64 = .{
        number.half_even(fall.at[0] - slant * left),
        number.half_even(fall.at[1] + 2) - number.half_even(height * left + radius),
    };
    var own: canvas.Of(64, 72) = undefined;
    own.begin(.{ -32, -58 });
    const apart = own.pen(.{ 0, 0 });
    var ray: Ray = .init(falling, -tail, 1, radius + 3);
    const per_px = 1 / tail;
    const time = cyborg_ink.float(age);
    const run: i32 = @intCast(age * 5);
    while (ray.next()) |px| {
        const far = -px.along * per_px;
        const half = (radius + 0.8) * number.power(0.8, 1 - far);
        const bend = trig.sin(-px.along * 0.3 - time) * far * 1.6;
        const off = @abs(px.across + bend) / @max(0.4, half);
        if (off > 1) continue;
        const along: i32 = @intFromFloat(@trunc(@as(f64, @floatFromInt(run)) - px.along));
        const across = @as(i32, @intFromFloat(px.across * 2)) + 9;
        if (number.soft_noise(along, across, 3) < far * 0.55) continue;
        apart.put(px.x, px.y, tone(off, far));
    }
    own.lay(pen, .{ .at = at, .ink = true });
    const burns = fall.level > 1;
    if (burns) hot_shot.hot(pen, at, number.half_even(radius)) else hot_shot.ball(pen, at);
    if (fall.level == 3) letters.stamp(pen, letters.skull[0..6], .{ at[0] - 3, at[1] - 3 });
}

const falling = [2]f64{ slant * per_way, height * per_way };
const per_way = 1 / @sqrt(@as(f64, slant * slant + height * height));

fn tone(off: f64, far: f64) Color {
    const gold = &PoleFires.colors[@backingInt(PoleFires.Power.ball)];
    if (off < 0.4 and far < 0.45) return gold[0];
    if (far < 0.6) return gold[1];
    return if (far < 0.85) gold[2] else .red;
}

test "fall: every level keeps the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for ([_]f64{ 0.5, 1.05, 1.25 }) |size| for (0..13) |age| {
        const fall: Ball = .{
            .level = @intCast(level),
            .at = .{ 80, 160 },
            .frames = 11,
            .size = size,
            .left = size == 1.25,
        };
        warning(pen, fall, @intCast(age));
        draw(pen, fall, @intCast(age));
    };
    try t.expectEqual(@as(u64, 6203266982445164727), sum);
}
