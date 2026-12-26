//! a ball of powder smoke: lit from the upper left, it drifts, slows, is torn open on its thin side

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const number = @import("../../../../base/number.zig");
const scraps_shape = @import("../../flag/Scraps/shape.zig");
const Puff = @This();

at: [2]f64,
up: f64,
radius: f64,
// from its lit side to its dark one
ramp: []const palette.Color,
life: u8,
// px a frame as it sets out, on the field and up
drift: [2]f64,
rise: f64,
// how much wider it is at its end
grows: f64,
// frames before it shows
waits: u8 = 0,

/// px a thing went in `frames`, setting out at 1 px a frame and keeping `share` of its speed
pub fn coasted(comptime share: f64, frames: u32) f64 {
    const most = 32;
    const table = comptime table: {
        var out: [most + 1]f64 = undefined;
        var far: f64 = 0;
        var speed: f64 = 1;
        for (&out) |*value| {
            value.* = far;
            far += speed;
            speed *= share;
        }
        break :table out;
    };
    return table[@min(frames, most)];
}

pub fn draw(puff: *const Puff, on: anytype, age: u32, seed: u32) void {
    if (age < puff.waits or age - puff.waits >= puff.life) return;
    const own = age - puff.waits;
    var rolls: number.Rolls = .init(seed);
    const torn = rolls.whole(0, 998);
    const slowed = coasted(0.9, own);
    const place = [2]f64{
        puff.at[0] + puff.drift[0] * slowed,
        puff.at[1] + puff.drift[1] * slowed,
    };
    const up = puff.up + puff.rise * coasted(0.95, own);
    const pen: scraps_shape.Spot(@TypeOf(on)) = .{ .pen = on, .at = .{
        number.half_even(place[0]),
        number.half_even(place[1]) - number.half_even(up),
    } };

    const gone = cyborg_ink.float(own) / cyborg_ink.float(puff.life);
    const opened = 0.45 + 0.55 * @min(1, cyborg_ink.float(own) * (1.0 / 3.0));
    const radius = puff.radius * opened * (1 + (puff.grows - 1) * gone);
    const thinner = 1 / radius;
    const shades = cyborg_ink.float(puff.ramp.len);
    const seeps: i32 = @intCast(own / 3);
    const box: i32 = @intFromFloat(@ceil(radius) + 1);
    var row = -box;
    while (row <= box) : (row += 1) {
        var column = -box;
        while (column <= box) : (column += 1) {
            const x = cyborg_ink.float(column);
            const y = cyborg_ink.float(row);
            const plain = trig.hypot(x, y * 1.15) * thinner;
            // the noise takes off so much at most
            if (plain > 1.275) continue;
            const lump = number.soft_noise(column + torn, row + torn * 3, @intCast(torn));
            const far = plain + (lump - 0.5) * 0.55;
            if (far > 1) continue;
            const hole = number.soft_noise(column + 40 + torn, row - seeps, 5);
            if (hole < (gone - 0.35) * 1.55) continue;
            const dark = (x * 0.5 + y * 0.85) * thinner + far * 0.35 + gone * 0.8 - 0.1;
            const shade: usize = @intFromFloat(number.power(1.45, (dark + 0.8) / 1.9) * shades);
            pen.put(x, y, puff.ramp[@min(puff.ramp.len - 1, shade)]);
        }
    }
}

test "puff: it shows for its life after its wait, then it is gone" {
    const t = std.testing;
    const Count = struct {
        px: *usize,
        pub fn put(count: @This(), _: f64, _: f64, _: palette.Color) void {
            count.px.* += 1;
        }
    };
    const puff: Puff = .{
        .at = .{ 20, 30 },
        .up = 8,
        .radius = 4,
        .ramp = &.{ .sky, .blue },
        .life = 14,
        .drift = .{ 1, 0 },
        .rise = 0.2,
        .grows = 1.3,
        .waits = 2,
    };
    for ([_]u32{ 0, 1, 2, 6, 15, 16 }) |age| {
        var px: usize = 0;
        for (0..8) |seed| puff.draw(Count{ .px = &px }, age, @intCast(seed));
        try t.expectEqual(age >= 2 and age < 16, px > 0);
    }
    try t.expectApproxEqAbs(1 + 0.9 + 0.81, coasted(0.9, 3), 1e-12);
}
