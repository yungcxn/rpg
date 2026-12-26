//! one brushed arm of an x: ragged ends, a fat middle

const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");

pub const Arm = struct {
    /// 1: from the upper left to the lower right, -1: the other one
    slope: f64,
    /// px from its middle to an end, and how thick it is there
    half: f64,
    thick: f64,
    /// its upper side, its lower side
    tones: [2]palette.Color,
    seed: i32 = 3,
    /// px left open round the middle
    open: f64 = 0,
    /// how flat it lies: 1 upright
    flat: f64 = 1,
};

/// round 0, 0 of `pen`
pub fn stroke(pen: anytype, arm: Arm) void {
    const steps: i32 = @intFromFloat(number.half_even(arm.half * 2));
    const per_px = 1 / arm.half;
    const ends = [2]f64{
        arm.half - 2.5 * number.noise(0, arm.seed, 8),
        arm.half - 2.5 * number.noise(1, arm.seed, 8),
    };
    var i = -steps;
    while (i <= steps) : (i += 1) {
        const u = cyborg_ink.float(i) * 0.5;
        const k = @abs(u) * per_px;
        if (@abs(u) < arm.open) continue;
        const thick = @max(0.6, arm.thick * (1 - 0.45 * k * k));
        const end = ends[@intFromBool(u > 0)];
        const sides: i32 = @intFromFloat(number.half_even(thick * 2));
        var j = -sides;
        while (j <= sides) : (j += 1) {
            const v = cyborg_ink.float(j) * 0.5;
            if (@abs(v) > thick * 0.5 + 0.01 or @abs(u) + @abs(v) * 1.2 > end) continue;
            pen.put(
                u * 0.72 - v * 0.7 * arm.slope,
                (u * 0.72 * arm.slope + v * 0.7) * arm.flat,
                arm.tones[@intFromBool(v >= -thick * 0.1)],
            );
        }
    }
}
