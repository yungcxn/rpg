//! a gun of his ship: red fire at its mouth, the ball down into the patch, where it ploughs on

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Ray = @import("../gun/piece/Ray.zig");
const PoleFires = @import("PoleFires.zig");
const canvas = @import("canvas.zig");
const hot_shot = @import("hot_shot.zig");

/// strip frames from the gun's mouth to the patch, and how long the mouth burns
pub const flies = 6;
pub const flame_life = 4;
/// how high over the ground it strikes
const strikes_at = 5;

pub const Ball = struct {
    level: u2,
    /// Ship.mouth as it is fired, world px
    from: [2]f64,
    /// Ship.line then: how fast it runs on down the field comes from it
    line: f64,
    /// where it strikes, on the ground
    to: [2]f64,
    /// strip frames it ploughs on: 5 7 9 by the salvo
    ploughs: u32,
    /// gold was lit on his pole: it burns
    hot: bool = false,

    pub fn life(own: Ball) u32 {
        return flies + own.ploughs + 1;
    }

    /// px a strip frame it ploughs on, for its furrow as for itself
    pub fn speed(own: Ball) [2]f64 {
        return .{
            (own.to[0] - own.from[0]) * (0.8 / @as(f64, flies)),
            @max(3, (own.to[1] - own.line) * (1.0 / @as(f64, flies))) * 0.8,
        };
    }

    fn way(own: Ball) [2]f64 {
        const x = own.to[0] - own.from[0];
        const y = own.to[1] - strikes_at - own.from[1];
        const long = 1 / @max(1, trig.hypot(x, y));
        return .{ x * long, y * long };
    }

    /// where it is, on the ground, and its height over it; in the air: as a line on the screen
    pub fn at(own: Ball, age: u32) struct { ground: [2]f64, up: f64 } {
        if (age <= flies) {
            const share = cyborg_ink.float(age) * (1.0 / @as(f64, flies));
            return .{
                .ground = .{
                    number.mix(own.from[0], own.to[0], share),
                    number.mix(own.line, own.to[1], share),
                },
                .up = number.mix(own.line - own.from[1], strikes_at, share),
            };
        }
        const ran = cyborg_ink.float(age - flies);
        const run = own.speed();
        return .{
            .ground = .{ own.to[0] + run[0] * ran, own.to[1] + run[1] * ran },
            .up = @abs(trig.sin(ran * 0.9)) * 3,
        };
    }
};

/// at the mouth, before her and behind him; `size` .7 + .15 * level
pub fn flame(pen: anytype, own: Ball, size: f64, age: u32) void {
    if (age >= flame_life) return;
    const long = ([flame_life]f64{ 12, 17, 11, 6 })[age] * size;
    const thick = (3.8 - 0.5 * cyborg_ink.float(age)) * @sqrt(size);
    const per_px = 1 / long;
    var fire: canvas.Of(64, 64) = undefined;
    fire.begin_round(.{ 0, 0 });
    const apart = fire.pen(.{ 0, 0 });
    var ray: Ray = .init(own.way(), 0, long, 6);
    while (ray.next()) |px| {
        const far = px.along * per_px;
        const off = @abs(px.across);
        if (off > thick * trig.sin(@min(1, far * 1.6 + 0.25) * 2.2) + 0.4) continue;
        const cool: usize = if (far < 0.85) 1 else 2;
        const warm = if (far < 0.55) 0 else cool;
        const red = PoleFires.colors[@backingInt(PoleFires.Power.ship)][warm];
        apart.put(px.x, px.y, if (off < 1.2 and far < 0.6) .snow else red);
    }
    const from: [2]f64 = .{ number.half_even(own.from[0]), number.half_even(own.from[1]) };
    fire.lay(pen, .{ .at = from, .ink = true });
}

/// the ball and its tail, over all: level 2's is chain shot
pub fn draw(pen: anytype, own: Ball, age: u32) void {
    if (age >= own.life()) return;
    const place = own.at(age);
    const at: [2]f64 = .{
        number.half_even(place.ground[0]),
        number.half_even(place.ground[1] + 1) - number.half_even(place.up),
    };
    const l = own.level - 1;
    const tail = ([3]f64{ 9, 14, 22 })[l] * @as(f64, if (own.hot) 1.3 else 1);
    const thick = 1.6 + 0.5 * cyborg_ink.float(own.level);
    const colors = &PoleFires.colors[@backingInt(if (own.hot) PoleFires.Power.ball else .ship)];
    const per_px = 1 / tail;
    var fire: canvas.Of(64, 64) = undefined;
    fire.begin_round(.{ 0, 0 });
    const apart = fire.pen(.{ 0, 0 });
    var ray: Ray = .init(own.way(), -tail, 1, 4);
    while (ray.next()) |px| {
        const u = -px.along;
        const far = u * per_px;
        const half = thick * number.power(0.7, 1 - @max(0, far));
        const off = @abs(px.across);
        if (off > half) continue;
        const along = @as(i32, @intFromFloat(@trunc(u))) + @as(i32, @intCast(age * 4));
        const across = @as(i32, @intFromFloat(@trunc(px.across))) + 5;
        if (number.soft_noise(along, across, 6) < far * 0.5) continue;
        const cool: usize = if (far < 0.65) 1 else 2;
        apart.put(px.x, px.y, colors[if (off < half * 0.5 and far < 0.4) 0 else cool]);
    }
    fire.lay(pen, .{ .at = at, .ink = true });
    if (own.level == 2) return hot_shot.chain(pen, at, age);
    if (own.level == 3) hot_shot.hot(pen, at, 3) else hot_shot.ball(pen, at);
}

const dirt_life = 22;

/// earth it throws up as it ploughs, up to 22 frames after its last
pub fn earth(pen: anytype, own: Ball, which: crumbs.Which, age: u32, seed: u32) void {
    if (age <= flies) return;
    const last = @min(age, own.life() - 1);
    var born = @max(flies + 1, age -| (dirt_life + 12));
    while (born <= last) : (born += 1) {
        const place = own.at(born);
        crumbs.draw(pen, place.ground, .{
            .kind = .dirt,
            .count = 2,
            .power = 1.6,
            .lift = 1.8,
            .life = 18,
            .rest = 12,
        }, which, age - born + 1, crumbs.part_seed(seed, born));
    }
}

/// earth() is over so many frames after the ball
pub const earth_life = dirt_life + 12;

test "broadside: every level keeps the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for ([_]f64{ 60, 150 }) |x| {
        const own: Ball = .{
            .level = @intCast(level),
            .from = .{ 100, 30 },
            .line = 34,
            .to = .{ x, 84 },
            .ploughs = 9,
            .hot = level == 3 and x == 60,
        };
        for (0..own.life() + earth_life) |n| {
            const age: u32 = @intCast(n);
            flame(pen, own, 1, age);
            draw(pen, own, age);
            earth(pen, own, .flying, age, 3);
        }
    };
    try t.expectEqual(@as(u64, 343134778308223490), sum);
}
