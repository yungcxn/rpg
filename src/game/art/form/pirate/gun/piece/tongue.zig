//! one tongue of fire: broad low, bent by the wind, its tip torn off

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Scratch = @import("../../../cyborg/Scratch.zig");
const scraps_shape = @import("../../flag/Scraps/shape.zig");

pub const Flame = struct {
    high: f64,
    wide: f64,
    seed: i32,
    // from its heart out
    colors: *const [4]palette.Color,
};

/// up to 28 px high, on the ground at `at`; `time`: any count of strip frames
pub fn draw(pen: anytype, at: [2]f64, how: Flame, time: i32) void {
    var scratch: Scratch = undefined;
    const own: scraps_shape.Spot(@TypeOf(pen)) = .{
        .pen = pen,
        .at = .{ number.half_even(at[0]), number.half_even(at[1]) },
    };
    const apart = own.apart(&scratch, 30);
    const per_px = 1 / @max(1, how.high);
    const sways = cyborg_ink.float(how.seed) - cyborg_ink.float(time) * 0.7;
    for (0..number.count_of(how.high) + 1) |row| {
        const b: i32 = @intCast(row);
        const up = cyborg_ink.float(row) * per_px;
        const ragged = 0.8 + 0.35 * number.soft_noise(how.seed, b - time * 2, 2);
        const half = how.wide * number.power(0.7, 1 - up) * ragged;
        const bend = trig.sin(cyborg_ink.float(row) * 0.45 + sways) * 1.6 * up;
        if (up > 0.72 and number.soft_noise(how.seed + 9, b - time * 3, 4) < 0.3) continue;
        const per_half = 1 / @max(0.3, half);
        const reach = @ceil(half) + 2;
        var x = -reach;
        while (x <= reach) : (x += 1) {
            const off = @abs(x - bend) * per_half;
            if (off > 1.1) continue;
            apart.put(x, -cyborg_ink.float(row), how.colors[lane(off, up)]);
        }
    }
    own.edged(&scratch, .ink);
}

// which of its colors a px has, `off` its middle, `up` its height, both in shares
fn lane(off: f64, up: f64) usize {
    if (off < 0.4 and up < 0.45) return 0;
    if (off < 0.65 and up < 0.7) return 1;
    return if (up < 0.85) 2 else 3;
}
