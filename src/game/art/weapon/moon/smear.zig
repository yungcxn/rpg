//! the stone's smear: a band of night with a snow limb, eaten from its old end

const std = @import("std");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const Cutout = @import("../Cutout.zig");
const grain = @import("../../base/grain.zig");

/// the stroke it is drawn by: screen degrees, px from the hand to its rim, px its belly is wide
pub const Stroke = struct {
    from: f64,
    to: f64,
    reach: f64,
    wide: f64,
    /// how flat it lies to the eye, how narrow it is seen
    flat: f64 = 1,
    narrow: f64 = 1,
    /// film frames it grows with the stone, holds, is eaten
    grows: f64 = 2,
    holds: f64 = 3,
    ends: f64 = 2,

    pub fn lasts(stroke: Stroke) f64 {
        return stroke.grows + stroke.holds + stroke.ends;
    }

    /// it stands over the ground: no part of it goes into it
    pub fn upright(stroke: Stroke) bool {
        return stroke.flat >= 0.7 and stroke.narrow == 1;
    }
};

/// `frame`: film frames since the stone began to swing; `up`: px his hand is over the ground
pub fn draw(out: *Cutout, stroke: Stroke, level: u2, frame: f64, seed: i32, up: f64) void {
    const grown = @min(1, (frame + 1) / stroke.grows);
    const eaten = @max(0, frame - stroke.grows - stroke.holds + 1) / (stroke.ends + 1);
    const span = @abs(stroke.to - stroke.from);
    const way: f64 = if (stroke.to > stroke.from) 1 else -1;
    const ground: f64 = if (stroke.upright()) 3 + up else std.math.floatMax(f64);
    const across = @ceil(stroke.reach * stroke.narrow) + 1;
    const down = @ceil(stroke.reach * stroke.flat) + 1;
    var y = -down;
    while (y <= @min(down, ground)) : (y += 1) {
        var x = -across;
        while (x <= across) : (x += 1) {
            const far = trig.hypot(x / stroke.narrow, y / stroke.flat);
            const rim = stroke.reach - far;
            if (rim < -0.3 or rim > stroke.wide + 1) continue;
            const angle = std.math.radiansToDegrees(trig.atan2(y / stroke.flat, x / stroke.narrow));
            const turned = (angle - stroke.from) * way;
            const gone = turned - 360 * @floor(turned / 360);
            if (gone > span * grown) continue;
            const share = gone / span;
            const torn = (grain.soft(x, y, seed) - 0.5) * 0.5;
            if (eaten > 0 and share < eaten * 1.15 + torn) continue;
            const head = share / grown;
            const swells = @min(1, quick.pow_wide(head * 1.35, 0.8));
            const belly = stroke.wide * swells * @as(f64, if (head < 0.93) 1 else 0.85);
            if (rim > belly) continue;
            const deep = rim / @max(1, belly);
            const color = tone(level, rim, deep, x, y, seed);
            if (color != .clear) out.set(.{ @intFromFloat(x), @intFromFloat(y) }, color);
        }
    }
    if (frame < stroke.grows + stroke.holds + 1) out.outline();
}

fn tone(level: u2, rim: f64, deep: f64, x: f64, y: f64, seed: i32) Color {
    const mottled = grain.soft(x + @as(f64, @floatFromInt(seed)), y, seed);
    switch (level) {
        // it sheds pale dust
        0 => {
            if (rim < 1.6) return .snow;
            if (deep < 0.3) return .peach;
            if (deep < 0.72) return if (mottled > 0.35) .navy else .blue;
            return if (mottled > 0.45) .rust else .clear;
        },
        1 => {
            if (rim < 2.4) return .snow;
            if (deep < 0.38 + mottled * 0.15) return .sky;
            if (deep < 0.8) return .blue;
            if (mottled > 0.6) return .purple;
            return if (mottled < 0.3) .sky else .blue;
        },
        else => {
            if (rim < 3) return .snow;
            const starry = deep > 0.45 and deep < 0.86;
            if (starry and grain.at(@intFromFloat(x), @intFromFloat(y), seed) > 0.955) return .snow;
            if (deep < 0.3 + mottled * 0.1) return .sky;
            if (deep < 0.45 + mottled * 0.1) return .blue;
            return if (deep < 0.9) .navy else .purple;
        },
    }
}

test "the smear grows with the stone, holds, and is eaten from its old end" {
    const t = std.testing;
    const stroke: Stroke = .{ .from = -24, .to = 168, .reach = 40, .wide = 13, .flat = 0.5 };
    var counts: [3]usize = @splat(0);
    for ([3]f64{ 0, 2, 6 }, &counts) |frame, *drawn| {
        var cutout: Cutout = undefined;
        cutout.begin();
        draw(&cutout, stroke, 2, frame, 5, 6);
        for (cutout.from[0]..cutout.to[0]) |row| for (cutout.from[1]..cutout.to[1]) |column| {
            drawn.* += @intFromBool(cutout.px[row][column] != .clear);
        };
    }
    try t.expect(counts[1] > counts[0] and counts[2] < counts[1] and counts[0] > 100);
}
