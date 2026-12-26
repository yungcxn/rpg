//! his spyglass from its three sides, and the gold spot it throws on the ground

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Ray = @import("../gun/piece/Ray.zig");
const soft = @import("../gun/piece/soft.zig");
const canvas = @import("canvas.zig");
const letters = @import("letters.zig");
const pens = @import("pens.zig");
const Color = palette.Color;

/// how it is seen: along his look, its lens at his eye, from behind him
pub const Seen = enum { side, front, back };

/// it looks at us: a brass ring on his eye, sky in it
const eye = [_][]const u8{
    ".kkkkk.", "kksssok", "ksWyyok", "ksyybok", "ksybbok", "koooouk", ".kkkkk.",
};
/// brass, dark rings, the far rim with a glint
const tube = [_][]const u8{ "yWb", "sWs", "www", "swu", "www", "sss", "wkw" };

/// in his other hand, world px; `degrees` turns it only as seen from the side
pub fn draw(on: anytype, hand: [2]f64, degrees: f64, left: bool, seen: Seen) void {
    const at: [2]f64 = .{ number.half_even(hand[0]), number.half_even(hand[1]) };
    const pen = pens.mirrored(on, at[0], left).in_light(&.{});
    if (seen == .front) return letters.stamp(pen, &eye, .{ at[0] - 9, at[1] - 3 });
    var own: canvas.Of(64, 32) = undefined;
    own.begin_round(.{ 0, 0 });
    const apart = own.pen(.{ 0, 0 });
    switch (seen) {
        .side => {
            const aim = std.math.degreesToRadians(if (left) 180 - degrees else degrees);
            var ray: Ray = .init(.{ trig.cos(aim), trig.sin(aim) }, -1, 10, 2.1);
            while (ray.next()) |px| {
                const u = px.along;
                const wide: f64 = if (u < 8) 1.5 else 2.1;
                const half = if (u < 4) 1 else wide;
                if (@abs(px.across) > half) continue;
                const along: i32 = @intFromFloat(@trunc(u));
                const ring = along == 3 or along == 7 or along == 10;
                const brass: Color = if (px.across < 0) .orange else .rust;
                apart.put(px.x, px.y, if (ring) .sand else brass);
            }
        },
        .front => unreachable,
        .back => letters.stamp(apart, &tube, .{ -1, -9 }),
    }
    own.lay(pen, .{ .at = at, .ink = true });
}

/// strip frames the spot stays after he lets go
pub const lingers = 15;

/// px to each side of its middle, by level - 1
fn spot_radius(level: u2) f64 {
    return 12 + 2 * cyborg_ink.float(level);
}

const flat = 0.46;

/// where he looks: light on the ground in torn patches, lit blades for a rim. gold burns; green and
/// lime in it are the ground's own shades
pub fn spot(on: anytype, at: [2]f64, level: u2, age: u32) void {
    const pen = scraps_shape.spot(on, at).in_light(&.{ .snow, .sand });
    const radius = spot_radius(level);
    const seen = radius * @min(1, cyborg_ink.float(age + 2) * (1.0 / 6.0));
    const per_px = 1 / seen;
    const per_high = 1 / (seen * flat);
    const seed = cyborg_ink.float(@as(u32, level) * 9);
    // torn by the ground it lies on: the tears stay as it goes over them
    const ground = number.half_even(at[0]);
    const reach = radius + 6;
    var own: canvas.Of(64, 32) = undefined;
    own.begin_round(.{ 0, 0 });
    var y: f64 = -11;
    while (y <= 11) : (y += 1) {
        const down = y * per_high;
        var ragged: soft.Row = .init(y * 1.5, 5);
        var gaps: soft.Row = .init(y * 1.6, 4);
        var x = -reach;
        while (x <= reach) : (x += 1) {
            const across = x * per_px;
            const far = @sqrt(across * across + down * down) +
                (ragged.at((x + ground) * 0.8 + seed) - 0.5) * 0.7;
            if (far > 1.2) continue;
            const inner: Color = if (far < 0.8) .sand else .snow;
            const gap = gaps.at((x + ground) * 0.7 + 40) < 0.36;
            const lit: Color = if (gap) .lime else inner;
            own.put(@intFromFloat(x), @intFromFloat(y), if (far > 1) .green else lit);
        }
    }
    // the blades of the rim stand up into the light
    const turn = @mod(@as(i32, @intFromFloat(ground)), 5);
    const wide: i32 = @intFromFloat(reach);
    var a = -wide;
    while (a <= wide) : (a += 1) {
        if (@mod(a + turn, 5) != 0) continue;
        var b: i32 = 11;
        while (b >= -11) : (b -= 1) {
            if (own.get(a, b) != .snow) continue;
            const over = own.get(a, b - 1);
            if (over != null and over != .green) continue;
            own.put(a, b - 1, .snow);
            own.put(a, b - 2, .sand);
            // the one just stood up is no rim
            b -= 1;
        }
    }
    own.lay(pen, .{});
}

test "glass: from every side, and its spot, the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for ([_]f64{ -30, -3, 20 }) |degrees| {
        draw(pen, .{ 40, 30 }, degrees, false, .side);
        draw(pen, .{ 40, 30 }, 180 - degrees, true, .side);
    }
    draw(pen, .{ 40, 30 }, 90, false, .front);
    draw(pen, .{ 40, 30 }, -95, false, .back);
    for (1..4) |level| for (0..8) |age|
        spot(pen, .{ 100 + cyborg_ink.float(age) * 3, 60 }, @intCast(level), @intCast(age));
    try t.expectEqual(@as(u64, 5906998330467081268), sum);
}
