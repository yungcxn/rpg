//! level 3: a thin arm of the deep winds up the bone, creeps, feels about; an eye under the points

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Ray = @import("../../gun/piece/Ray.zig");
const canvas = @import("../canvas.zig");
const pole_metal = @import("pole_metal.zig");
const Color = palette.Color;

/// strip frames from one blink of the eye to the next, shut for 5 of them
pub const blinks = 74;

const turns = 150;
const tip = 9;
const per_degree = std.math.pi / 180.0;

/// the arm's own px, kept so that its ink can lie under the bone and itself over it
pub const Px = struct {
    own: canvas.Of(64, 64),

    /// round the pole whose hand is at the px `at`, up to `ahead` px less 10
    pub fn wind(arm: *Px, at: [2]f64, way: [2]f64, ahead: f64, t: u32) void {
        arm.own.begin_round(at);
        const pen = arm.own.pen(.{ 0, 0 });
        const time = cyborg_ink.float(t);
        for (0..turns) |i| {
            const share = cyborg_ink.float(i) * (1.0 / @as(f64, turns - 1));
            const u = number.mix(ahead - 10, 7, share);
            const turn = u * 0.52 - time * 0.04;
            // behind the bone
            if (trig.cos(turn) < -0.1) continue;
            const out = trig.sin(turn);
            const place = pole_metal.along(way, at, u, 2.6 * out);
            const x = number.half_even(place[0]);
            const y = number.half_even(place[1]);
            for ([4][2]f64{ .{ 0, 0 }, .{ 0, 1 }, .{ 1, 0 }, .{ 1, 1 } }) |cell| {
                const color: Color = if (cell[0] + cell[1] < 1) .pink else .purple;
                pen.put(x + cell[0], y + cell[1], color);
            }
            const cup = @rem(@as(i32, @intFromFloat(u * 2)), 5) == 0 and @abs(out) > 0.75;
            if (cup) pen.put(x, y, .snow);
        }
        arm.feel(at, way, time);
    }

    // its end lets go of the bone and curls
    fn feel(arm: *Px, at: [2]f64, way: [2]f64, time: f64) void {
        var place = pole_metal.along(way, at, 9, 2.5);
        const curl = 12 + 12 * trig.sin(time * 0.08);
        // 100 degrees on from the pole
        const first = [2]f64{ trig.cos(100.0 * per_degree), trig.sin(100.0 * per_degree) };
        for (0..tip) |i| {
            const back = -curl * cyborg_ink.float(i -| 1) * per_degree;
            const own = Ray.turned(Ray.turned(way, first), .{ trig.cos(back), trig.sin(back) });
            place = .{ place[0] + own[0], place[1] + own[1] };
            const x: i32 = @intFromFloat(number.half_even(place[0]));
            const y: i32 = @intFromFloat(number.half_even(place[1]));
            arm.own.put(x, y, if (i % 3 != 0) .pink else .snow);
            arm.own.put_under(x, y + 1, .purple);
        }
    }

    /// all of it with `ink` round it, to lie under the bone, then without, over it; nothing under
    /// the world's line `floor`
    pub fn lay(arm: *const Px, light: anytype, ink: bool, floor: f64) void {
        arm.own.lay(light, .{ .ink = ink, .floor = floor });
    }
};

/// it looks where he points
pub fn eye(pen: anytype, at: [2]f64, open: bool) void {
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]);
    var q: f64 = -2;
    while (q <= 2) : (q += 1) {
        var p: f64 = -2;
        while (p <= 3) : (p += 1) {
            const across = p - 0.5;
            const down = q * 1.2;
            if (across * across + down * down >= 2.9 * 2.9) continue;
            const pupil = (p == 0 or p == 1) and @abs(q) < 2;
            const white: Color = if (p == -1 or p == 2) .red else .orange;
            const awake: Color = if (pupil) .ink else white;
            pen.put(x + p, y + q, if (open) awake else .navy);
        }
    }
}
