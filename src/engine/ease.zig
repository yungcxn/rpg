//! scalar curves over a share 0..1: the straight blend, the smooth rise, the ease outs

const std = @import("std");

/// a + (b - a) * t, never std.math.lerp's fused multiply add: it rounds apart, the sims pin bits
pub fn lerp(a: f32, b: f32, t: f32) f32 {
    return a + (b - a) * t;
}

/// a rise with no corner at either end, 0 before 0 and 1 past 1
pub fn smoothstep(x: f32) f32 {
    const clamped = @max(0.0, @min(x, 1.0));
    return clamped * clamped * (3 - 2 * clamped);
}

/// fast first, slower after, at 1 the whole way
pub const Curve = enum(u8) { cubic, quart, expo };

/// the game's f32 and the art tools' f64 alike
pub fn out(curve: Curve, progress: anytype) @TypeOf(progress) {
    const Float = @TypeOf(progress);
    const clamped = std.math.clamp(progress, 0, 1);
    return switch (curve) {
        // FIXME perf: std.math.pow is a generic software pow (frexp, ldexp, a loop; 394 asm lines)
        //   for an integer power: combat.zig lance_step twice per lance tick (6 release sites),
        //   entity/Mobs.zig pow(push_fade, left) per pulled mob per tick
        //   fix: `const r = 1 - clamped;` cubic `1 - r * (r * r)`, quart `s = r * r; 1 - s * s`,
        //   expo `1 - @exp2(-10 * clamped)`; bit identical for cubic and quart over every f32 in
        //   [0, 1] (exhaustive, probe/micro-fight/fight/ease.zig); expo needs a golden check
        //   gain: 6.0 -> 1.9 ns (cubic), 11.8 -> 1.9 ns (expo) a call release, 33 -> 3 ns debug;
        //   simpler
        .cubic => 1 - std.math.pow(Float, 1 - clamped, 3),
        .quart => 1 - std.math.pow(Float, 1 - clamped, 4),
        .expo => if (clamped >= 1) 1 else 1 - std.math.pow(Float, 2, -10 * clamped),
    };
}

test "smoothstep: flat ends, half at half, clamped outside" {
    try std.testing.expectEqual(@as(f32, 0), smoothstep(-1));
    try std.testing.expectEqual(@as(f32, 0.5), smoothstep(0.5));
    try std.testing.expectEqual(@as(f32, 1), smoothstep(2));
}

test "every ease out runs 0 to 1, ahead of the straight line, the last quarter slow" {
    for (std.enums.values(Curve)) |curve| {
        try std.testing.expectEqual(@as(f32, 0), out(curve, @as(f32, 0)));
        try std.testing.expectEqual(@as(f64, 1), out(curve, @as(f64, 1)));
        try std.testing.expect(out(curve, @as(f32, 0.5)) > lerp(0, 1, 0.5));
        const first = out(curve, @as(f64, 0.25)) - out(curve, @as(f64, 0));
        const last = out(curve, @as(f64, 1)) - out(curve, @as(f64, 0.75));
        try std.testing.expect(first > 3 * last);
    }
}
