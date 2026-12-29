//! the zombie's plough in space: how it lies on its share, where its rope is tied to it

// the rule: turn3, Plough.hitch and Plough.draw of agent/workfiles/art/zombie/plough.py; its
// cases: test_ploughshare.txt
const std = @import("std");
const trig = @import("engine:trig.zig");
const zombie_pack = @import("pack.zig");

const levels = zombie_pack.levels;
const deg = std.math.pi / 180.0;

/// px of the ground seen as one: it lies slanted
pub const slant = 0.6;
/// px of rope from him to its share, at every level
pub const rope = 50;
/// where the rope is tied: px ahead of its share, up from it
pub const ties = [levels][2]f64{ .{ 20, 8 }, .{ 23, 7 }, .{ 25, 8 } };
/// degrees its beam is up as it only slides after him
pub const slides = 7;

/// how it lies on this tick
pub const Lies = struct {
    level: u2 = 1,
    /// degrees, where its beam points: 0 right, 90 toward us
    yaw: f64 = 0,
    /// degrees its beam is up
    pitch: f64 = slides,
    /// px off the ground, px of it in the ground
    lift: f64 = 0,
    sunk: f64 = 0,
    /// 0 to 1: level 3's ribs open and lit
    live: f64 = 0,

    pub fn turned(own: *const Lies) Turned {
        return .{
            .yaw = .{ trig.cos(own.yaw * deg), trig.sin(own.yaw * deg) },
            .pitch = .{ trig.cos(own.pitch * deg), trig.sin(own.pitch * deg) },
        };
    }

    /// where its rope is tied, round its share: px right, px down the view, px up
    pub fn tie(own: *const Lies) [3]f64 {
        const spot = ties[own.level - 1];
        const at = own.turned().at(.{ spot[0], 0, spot[1] });
        return .{ at[0], at[1] * slant, at[2] + own.lift };
    }
};

pub const Turned = struct {
    // cosine and sine of each
    yaw: [2]f64,
    pitch: [2]f64,

    /// a place `along` its beam, `across` it and `up`, in space
    pub fn at(own: *const Turned, spot: [3]f64) [3]f64 {
        const along = spot[0] * own.pitch[0] - spot[2] * own.pitch[1];
        const up = spot[0] * own.pitch[1] + spot[2] * own.pitch[0];
        return .{
            along * own.yaw[0] - spot[1] * own.yaw[1],
            along * own.yaw[1] + spot[1] * own.yaw[0],
            up,
        };
    }

    /// the same as it is seen
    pub fn seen(own: *const Turned, spot: [3]f64) [2]f64 {
        return flat(own.at(spot));
    }
};

pub fn flat(at: [3]f64) [2]f64 {
    return .{ at[0], at[1] * slant - at[2] };
}

/// ropes from him to it
pub fn strands(level: u2) usize {
    return if (level == 1) 1 else 2;
}

/// one of them, both ends px right, down the view and up
pub const Strand = struct { from: [3]f64, to: [3]f64, long: f64 };

/// the `nth`, the second a little below the first
pub fn strand(nth: usize, him: [3]f64, tied: [3]f64) Strand {
    const next: f64 = @floatFromInt(nth);
    const from = [3]f64{ him[0], him[1] + 1.5 * next, him[2] - 3 * next };
    const across = trig.hypot(from[0] - tied[0], from[1] - tied[1]);
    return .{
        .from = from,
        .to = .{ tied[0], tied[1] + 2 * next, tied[2] - next },
        .long = trig.hypot(across, from[2] - tied[2]),
    };
}

/// px a rope `long` px from end to end hangs through a frame later
pub fn hangs(level: u2, sag: f64, long: f64) f64 {
    const slack = @max(0, rope - ties[level - 1][0] + 1 - long);
    return sag + (1 + slack * 0.55 - sag) * 0.35;
}

test "ploughshare: its rope is tied ahead of it, whichever way it lies" {
    const t = std.testing;
    for (1..levels + 1) |level| for ([_]f64{ 0, 90, 180, 270 }) |yaw| {
        const own: Lies = .{ .level = @intCast(level), .yaw = yaw, .lift = 3 };
        const at = own.tie();
        const toward = at[1] / slant;
        const ahead = at[0] * trig.cos(yaw * deg) + toward * trig.sin(yaw * deg);
        try t.expect(ahead > ties[level - 1][0] * 0.9);
        try t.expect(at[2] > 3 + ties[level - 1][1]);
    };
}

test {
    _ = @import("test_ploughshare.zig");
}
