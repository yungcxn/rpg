//! the fire that leaps off the pole's points with a blow: a tongue a point

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const fire_glow = @import("../gun/piece/fire_glow.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Ray = @import("../gun/piece/Ray.zig");
const PoleFires = @import("PoleFires.zig");
const canvas = @import("canvas.zig");

pub const life = 6;
pub const embers_life = 18;
pub const glow_life = 3;

pub const Blow = struct {
    level: u2,
    power: PoleFires.Power,
    /// point(pole, 0, 0) as the blow lands
    head: [2]f64,
    /// 0 right, 90 down the screen
    degrees: f64,
    /// how much of the pole's length shows
    long: f64 = 1,
    size: f64 = 1,

    fn way(spit: Blow) [2]f64 {
        const aim = std.math.degreesToRadians(spit.degrees);
        return .{ trig.cos(aim), trig.sin(aim) };
    }
};

// how far to the side of the points a tongue starts, and its share of the length
const sides = [3][]const [2]f64{
    &.{.{ 0, 1 }},
    &.{ .{ -5, 0.8 }, .{ 5, 0.8 }, .{ 0, 1 } },
    &.{ .{ -8, 0.8 }, .{ 8, 0.8 }, .{ 0, 1.1 } },
};

/// over him
pub fn draw(pen: anytype, spit: Blow, age: u32) void {
    if (age >= life) return;
    const l = spit.level - 1;
    const long = ([3]f64{ 11, 17, 25 })[l] * spit.size * spit.long;
    const shown = ([life]f64{ 0.7, 1, 1, 0.95, 0.9, 0.85 })[age];
    const time = cyborg_ink.float(age);
    const left = @max(0, time - 1) * 0.2;
    const way = spit.way();
    var own: canvas.Of(128, 96) = undefined;
    own.begin_round(.{ 0, 0 });
    const apart = own.pen(.{ 0, 0 });
    for (sides[l], 0..) |side, j| {
        const colors = &PoleFires.colors[if (spit.level < 3) @backingInt(spit.power) else j];
        const end = long * side[1] * shown;
        const from = end * left;
        const per_end = 1 / end;
        const per_px = 1.3 / @max(1, end - from);
        const beat = cyborg_ink.float(j) * 2 + time;
        var ray: Ray = .init(way, from, end, 13);
        while (ray.next()) |px| {
            const far = px.along * per_end;
            const bend = trig.sin(px.along * 0.35 + beat) * far * 1.5;
            const off = @abs(px.across - side[0] * (1 - 0.5 * far) - bend);
            const round = trig.sin(@min(1, (px.along - from) * per_px + 0.22) * 2.35);
            const half = (2.2 + 0.3 * cyborg_ink.float(spit.level)) * round;
            if (off > half) continue;
            const heart = off < half * 0.45 and age < 3;
            const cool: usize = if (far < 0.9) 2 else 3;
            const warm: usize = if (age < 4 and far < 0.7) 1 else cool;
            apart.put(px.x, px.y, colors[if (heart) 0 else warm]);
        }
    }
    own.lay(pen, .{
        .at = .{ number.half_even(spit.head[0]), number.half_even(spit.head[1] + 1) },
        .ink = true,
    });
}

/// `up` how high the points are over the field where they strike, `soles` its line
pub fn embers(pen: anytype, spit: Blow, soles: f64, age: u32, seed: u32) void {
    if (age >= embers_life) return;
    crumbs.draw(pen, .{ spit.head[0], soles }, .{
        .kind = .ember,
        .count = 3 + 2 * @as(u32, spit.level),
        .power = 2.6,
        .look = spit.way(),
        .fan = 70,
        .up = soles - spit.head[1],
        .lift = 0.8,
        .life = 14,
    }, .flying, age + 1, seed);
}

/// the ground answers it: a blow along the field, not one up over his head
pub fn glow(pen: anytype, spit: Blow, soles: f64, age: u32) void {
    if (spit.way()[0] * spit.way()[0] < 0.25) return;
    fire_glow.draw(pen, .{
        .at = .{ spit.head[0], soles },
        .radius = 10 + 5 * cyborg_ink.float(spit.level),
        .color = .sand,
        .life = glow_life,
    }, age);
}

test "spit: every level keeps the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for ([_]f64{ 0, 14, -93, 180, 90 }, 0..) |degrees, i| for (0..20) |n| {
        const age: u32 = @intCast(n);
        const spit: Blow = .{
            .level = @intCast(level),
            .power = @fromBackingInt(@as(u2, @intCast(i % 3))),
            .head = .{ 60, 40 },
            .degrees = degrees,
            .long = if (degrees == 90) 0.5 else 1,
        };
        draw(pen, spit, age);
        embers(pen, spit, 52, age, 3);
        glow(pen, spit, 52, age);
    };
    try t.expectEqual(@as(u64, 8337763533631634071), sum);
    try t.expect(@as(f64, embers_life) >= number.half_even(14 * 1.2));
}
