//! the fluke that stands out of the black water: black, one edge of it lit

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Weave = @import("../../flag/Cloth/Weave.zig");
const Turn = @import("../forged/Turn.zig");
const Color = palette.Color;

const Fluke = struct {
    /// the way it cuts, a unit vector on the field
    way: [2]f64,
    long: f64,
    /// how high over the grass it begins
    up: f64,
};

const side = 40;
const over = 30;
// across its blade, .8 px apart
const lanes = 13;

pub fn draw(pen: anytype, weave: *Weave, place: [2]f64, fluke: Fluke) void {
    weave.begin(
        .{ place[0] - side / 2, place[1] - over },
        .{ place[0] + side / 2 - 1, place[1] + side - over - 1 },
    );
    // the line of the field each px drawn lies at: the nearest shows
    var nearest: [side][side]f64 = undefined;
    for (&nearest) |*row| for (row) |*depth| {
        depth.* = -std.math.inf(f64);
    };
    const way = fluke.way;
    const steps = number.count_of(fluke.long * 2);
    const per_step = 1 / (fluke.long * 2);
    const looks: f64 = if (way[0] >= 0) 1 else -1;
    const slim = @abs(way[0]) < 0.5;
    for (0..steps + 1) |i| {
        const k = @min(1, cyborg_ink.float(i) * per_step);
        const wide = 5.4 * number.power(0.75, 1 - k) + 0.3;
        const swell = trig.sin(@min(1, 0.34 + 0.68 * k) * std.math.pi);
        const thick = 5 * number.power(0.8, swell);
        const z = fluke.up + fluke.long * k;
        const bent = 5 - 13 * number.power(1.9, k);
        const per_wide = 1 / @max(0.8, wide);
        const half: i32 = @intFromFloat(number.half_even(wide * 2));
        var j = -half;
        while (j <= half) : (j += 1) {
            const off = cyborg_ink.float(j) * 0.5;
            const edge = (wide - off) * per_wide;
            const a = bent + off;
            for (0..lanes) |lane| {
                const q = (cyborg_ink.float(lane) - 6) * 0.8;
                if (@abs(q) > thick) continue;
                const x = a * way[0] - q * way[1];
                const y = (a * way[1] + q * way[0]) * Turn.flat;
                const column = Weave.px_of(x) + side / 2;
                const row = Weave.px_of(y - z) + over;
                if (column < 0 or row < 0 or column >= side or row >= side) continue;
                // of two on one line the right one, then the higher
                const depth = y + x * 1e-5 + z * 1e-9;
                const seen = &nearest[@intCast(row)][@intCast(column)];
                if (depth < seen.*) continue;
                seen.* = depth;
                weave.px[@intCast(row + 1)][@intCast(column + 1)] =
                    @backingInt(tone(edge, q * looks, slim));
            }
        }
    }
    weave.lay(pen, pen, .ink, Weave.no_floor);
}

// `edge` 0 where it cuts to 2 at its back, `q` px across it towards the view
fn tone(edge: f64, q: f64, slim: bool) Color {
    if (edge < 0.3) {
        if (q > 2.6) return .snow;
        return if (q > -1.5) .navy else .ink;
    }
    if (edge < 0.6 or (q > 4.4 and slim)) return .blue;
    return if (edge < 1) .navy else .ink;
}
