//! a round light flat on the grass: a dither that thins out to its rim, smaller every frame

const std = @import("std");
const palette = @import("palette");
const dither = @import("engine:shader/dither.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");

pub const Glow = struct { at: [2]f64, radius: f64, color: palette.Color, life: u32 };

pub fn draw(pen: anytype, light: Glow, age: u32) void {
    if (age >= light.life) return;
    const gone = cyborg_ink.float(age) / cyborg_ink.float(light.life);
    const reach = light.radius * (1 - gone * 0.5);
    // how far out each rank of the dither still shows, squared
    var shows: [16]f64 = undefined;
    for (&shows, 0..) |*far, rank| {
        const share = std.math.clamp((0.75 - cyborg_ink.float(rank) / 16) / 0.7, 0, 1);
        far.* = share * share * reach * reach;
    }
    const middle: [2]i32 = .{
        @intFromFloat(number.half_even(light.at[0])),
        @intFromFloat(number.half_even(light.at[1])),
    };
    const wide: i32 = @intFromFloat(number.half_even(reach));
    const high: i32 = @intFromFloat(number.half_even(reach * 0.4));
    var b = -high;
    while (b <= high) : (b += 1) {
        const y = middle[1] + b;
        const down = cyborg_ink.float(b) * 2.5;
        var a = -wide;
        while (a <= wide) : (a += 1) {
            const x = middle[0] + a;
            const across = cyborg_ink.float(a);
            const rank = dither.bayer4(@bitCast(x), @bitCast(y));
            if (across * across + down * down >= shows[rank]) continue;
            pen.put(cyborg_ink.float(x), cyborg_ink.float(y), light.color);
        }
    }
}
