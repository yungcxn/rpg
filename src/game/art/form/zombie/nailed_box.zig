//! the zombie's box in space: how big it is, where its arms leave the dark, how they bend

// the rule: SIZE, UPPER, FORE and Limb of agent/workfiles/art/zombie/boxjaw.py; its cases:
// test_nailed_box.txt
const std = @import("std");
const trig = @import("engine:trig.zig");
const zombie_pack = @import("pack.zig");
const pen = @import("hanged/pen.zig");

const levels = zombie_pack.levels;
const deg = std.math.pi / 180.0;

/// px of the ground seen as one: it lies slanted
pub const slant = 0.6;
/// px it is tall, half as wide at its shoulders
pub const tall = [levels]f64{ 23, 29, 34 };
pub const wide = [levels]f64{ 6.8, 9, 11.6 };

/// arms it has, one a foe
pub const arms = [levels]u8{ 2, 3, 4 };
pub const arms_most = 4;
/// px of the bones over and under the elbow
const upper = [levels]f64{ 38, 42, 48 };
const fore = [levels]f64{ 24, 29, 35 };

/// how it stands on this tick
pub const Stands = struct {
    level: u2 = 1,
    /// 1: it opens to the right, -1 to the left
    side: f64 = 1,
    /// seen from behind it turns its back to us
    behind: bool = false,
    /// degrees it leans the way it opens, px it hops
    tilt: f64 = 0,
    jump: f64 = 0,

    /// where the `nth` arm leaves the dark, px round its foot as seen: the first the highest
    pub fn mouth(own: *const Stands, nth: usize) [2]f64 {
        const up = tall[own.level - 1] * ([arms_most]f64{ 0.86, 0.72, 0.58, 0.46 })[nth];
        const ahead: f64 = if (own.behind) 0 else 2.5;
        const nearer: f64 = if (own.behind) 3 else -1;
        return .{
            own.side * ahead + trig.sin(own.tilt * deg) * up * own.side,
            -up - own.jump - nearer,
        };
    }

    /// where its chain is tied, px round its foot
    pub fn ring(own: *const Stands) [2]f64 {
        return .{ own.side * (wide[own.level - 1] - 1), -tall[own.level - 1] * 0.55 };
    }
};

/// to which side its elbow stands out, up: over the arm
pub const Bow = enum { left, up, right };

pub const Reach = struct {
    level: u2,
    nth: u2,
    /// px as seen: where it leaves the dark, its hand
    from: [2]f64,
    tip: [2]f64,
    /// 0 a fist, 1 all its fingers spread
    open: f64,
    bow: Bow = .up,

    /// null: it is out so little that only the forearm is seen
    pub fn elbow(own: *const Reach) ?[2]f64 {
        const low = fore[own.level - 1];
        const far = pen.far_of(own.from, own.tip);
        // the first ones have the most bend: none cross
        const slack: f64 = if (own.level == 1)
            ([2]f64{ 1.3, 1.2 })[own.nth]
        else
            ([arms_most]f64{ 1.22, 1.13, 1.07, 1.03 })[own.nth];
        const long = @min(low + upper[own.level - 1] - 0.5, far * slack + 1);
        if (long <= low + 2) return null;
        const over = @max(1.5, long - low);
        const one = pen.joint(own.from, own.tip, over, low, 1);
        const other = pen.joint(own.from, own.tip, over, low, -1);
        return switch (own.bow) {
            .up => if (other[1] < one[1]) other else one,
            .left => if (other[0] < one[0]) other else one,
            .right => if (other[0] > one[0]) other else one,
        };
    }
};

/// px its hand gets from him at most
pub const reach = [levels]f64{ 58, 72, 88 };

test "nailed box: an arm bends at an elbow between its ends, and reaches as far as it strikes" {
    const t = std.testing;
    for (1..levels + 1) |level| for (0..arms[level - 1]) |nth| {
        const stands: Stands = .{ .level = @intCast(level) };
        const from = stands.mouth(nth);
        const own: Reach = .{
            .level = @intCast(level),
            .nth = @intCast(nth),
            .from = from,
            .tip = .{ from[0] + 40, from[1] },
            .open = 1,
        };
        const at = own.elbow().?;
        try t.expect(at[0] > from[0] and at[0] < from[0] + 40 and at[1] <= from[1]);
        try t.expect(fore[level - 1] + upper[level - 1] < reach[level - 1] + 20);
    };
}

test {
    _ = @import("test_nailed_box.zig");
}
