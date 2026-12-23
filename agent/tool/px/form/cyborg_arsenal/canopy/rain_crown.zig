//! what the cloth holds goes out at once: round drops off its rim, all outward, into a wide ring

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cane = @import("cane.zig");

const float = kit.float;
const ground = kit.ground;
const flight = 9;
const splash_for = 6;
const rim = 13;
// how flat the ring lies, seen from above at a slant
const slant = 0.2;

/// frames after the snap in which the drops at its two sides come down on a shell
pub const lands = 7;

pub const Crown = struct {
    count: usize,
    reach: f64,
    // how high they climb before they fall
    high: f64 = 9,
    level: usize,
    // the drops that end in a foe: 0 goes to the right, half the count to the left
    struck: []const usize = &.{},
};

const Spot = struct { at: [2]f64, front: bool };

fn spot(x: f64, top: f64, how: Crown, k: usize, age: f64) Spot {
    const a = float(k) * std.math.tau / float(how.count);
    const u = @min(1, age / flight);
    const far = rim + (how.reach - rim) * (u + ease.out(.cubic, u)) / 2;
    const lift = (ground - top) * (1 - u * u) + how.high * @sin(u * std.math.pi);
    const deep = @sin(a) * far * slant;
    return .{ .at = .{ x + @cos(a) * far, ground + deep - lift }, .front = @sin(a) > 0.01 };
}

/// one half of the ring, the one before him or the one behind; `top` is the row of the rim
pub fn draw(c: Canvas, layer: Canvas, x: f64, top: f64, age: usize, how: Crown, front: bool) void {
    for (0..how.count) |k| {
        const ends = std.mem.indexOfScalar(usize, how.struck, k) != null;
        const now = spot(x, top, how, k, float(age + 1));
        if (now.front != front) continue;
        const flies: usize = if (ends) lands else flight;
        if (age < flies) {
            const was = spot(x, top, how, k, float(age));
            pearl(c, layer, now.at, was.at, how.level);
        } else if (!ends) splash(c, .{ now.at[0], now.at[1] }, age - flight, k, how.level);
    }
}

/// a round drop, its short tail where it came from
pub fn pearl(c: Canvas, layer: Canvas, at: [2]f64, was: [2]f64, level: usize) void {
    const aim = std.math.radiansToDegrees(std.math.atan2(was[1] - at[1], was[0] - at[0]));
    const far = @min(4.5, std.math.hypot(was[0] - at[0], was[1] - at[1]));
    if (level > 1) {
        const end = kit.polar(at, aim, far + 3.5);
        kit.bar(layer, end, at, 0.6, 3.4, &.{cane.accents[level][1]});
    }
    kit.bar(layer, kit.polar(at, aim, far + 1), at, 0.6, 4.6, &.{ .sky, .blue });
    layer.disc(at[0], at[1], 2.8, .blue, 1);
    layer.disc(at[0], at[1], 2.2, .sky, 1);
    layer.disc(at[0] - 0.7, at[1] - 0.8, 1.2, .snow, 1);
    kit.lay(c, layer, .navy, 63);
}

const splashes = [3][5]*const [11]u8{
    .{ "...........", "....w.w....", "...swwws...", "..bswwwsb..", "...bbbbb..." },
    .{ ".w.......w.", "..s..w..s..", "..ss.w.ss..", "...bs.sb...", "....bbb...." },
    .{ "s.........s", ".b.......b.", "...........", "..b.....b..", "...bb.bb..." },
};

// it breaks in the grass: a small crown of its own
fn splash(c: Canvas, at: [2]f64, age: usize, seed: usize, level: usize) void {
    if (age >= splash_for) return;
    const lit = cane.accents[level];
    for (splashes[age / 2], 0..) |row, j| for (row, 0..) |cell, i| {
        const tone: kit.Color = switch (cell) {
            'w' => .snow,
            's' => if (level > 1 and seed % 2 == 0) lit[1] else .sky,
            'b' => .blue,
            else => continue,
        };
        c.put(@round(at[0]) + float(i) - 5, @round(at[1]) + float(j) - 4, tone);
    };
}

/// before they go the drops run round the rim of the whirling cloth
pub fn ride(c: Canvas, layer: Canvas, x: f64, top: f64, age: usize, how: Crown, front: bool) void {
    const swell = ease.out(.cubic, @min(1, float(age + 1) / 6));
    const seen = @min(how.count, 4);
    for (0..seen) |k| {
        const base = float(k) * std.math.tau / float(seen);
        const a = base + float(age) * 0.42;
        if ((@sin(a) > 0) != front) continue;
        const b = a - 0.42;
        const far = rim * (0.6 + 0.5 * swell);
        const at = [2]f64{ x + @cos(a) * far, top + 1 + @sin(a) * far * slant };
        const was = [2]f64{ x + @cos(b) * far, top + 1 + @sin(b) * far * slant };
        pearl(c, layer, at, was, how.level);
    }
}
