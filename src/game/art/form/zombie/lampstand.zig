//! the zombie's standing candelabra in space: how it leans over its claws, where its wicks are

// the rule: Lamp.p3 and spots of agent/workfiles/art/zombie/candlelights.py; its cases:
// test_lampstand.txt
const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");

const levels = zombie_pack.levels;
const deg = std.math.pi / 180.0;

/// px: how high it stands, from the shaft to a claw
pub const high = [levels]f64{ 33, 40, 46 };
pub const claw = [levels]f64{ 7, 9, 10 };
/// px of wax a whole candle has, and what a burnt one keeps
const wax = 8;
const stump = 1.5;
/// degrees it leans when it lies: the wheel of the last one keeps it off the ground
pub const lies = [levels]f64{ 100, 101, 77 };

pub const candles_most = 8;
// where a candle is set, px round its foot: ahead of the shaft, aside of it, up it
const first = [_][3]f64{ .{ -11, 0, 21 }, .{ 1, 0, 31 }, .{ 10, 0, 27 } };
const second = [_][3]f64{
    .{ -16, 0, 25 }, .{ -8, 0, 32 }, .{ 0, 0, 38 }, .{ 9, 0, 30 }, .{ 15, 0, 24 },
};
/// up the trunk its wheel is, px from its middle to its rim
pub const wheel_up = 34;
pub const wheel_px = 18;
const third = blk: {
    var out: [candles_most][3]f64 = undefined;
    for (&out, 0..) |*spot, nth| {
        const angle = @as(f64, @floatFromInt(nth)) * std.math.tau / candles_most + 0.2;
        spot.* = .{ wheel_px * @cos(angle), -wheel_px * @sin(angle), wheel_up };
    }
    break :blk out;
};

/// where its candles are set
pub fn spots(level: u2) []const [3]f64 {
    return switch (level) {
        0, 1 => &first,
        2 => &second,
        3 => &third,
    };
}

/// how it stands on this tick
pub const Stands = struct {
    level: u2 = 1,
    /// 1 or -1: the way its arms are set
    faces: f64 = 1,
    /// degrees it leans over the claw on that side, the way it leans: 0 right, 90 toward us
    tilt: f64 = 0,
    way: f64 = 0,
    /// degrees it is turned on its foot
    yaw: f64 = 0,
    /// 0 to 1: what is left of its candles
    left: f64 = 1,

    /// px of wax the candles stand on their arms
    pub fn wax_px(own: *const Stands) f64 {
        return wax * own.left + stump;
    }

    /// what is the same for every place on it
    pub fn turned(own: *const Stands) Turned {
        const lean = own.tilt * deg;
        const over = claw[own.level - 1];
        return .{
            .faces = own.faces,
            .yaw = .{ trig.cos(own.yaw * deg), trig.sin(own.yaw * deg) },
            .way = .{ trig.cos(own.way * deg), trig.sin(own.way * deg) },
            .lean = .{ trig.cos(lean), trig.sin(lean) },
            .over = if (own.tilt >= 0) over else -over,
        };
    }

    /// the top of its shaft
    pub fn top(own: *const Stands) [3]f64 {
        return own.turned().at(.{ 0, 0, high[own.level - 1] });
    }

    /// the wick of its `nth` candle
    pub fn wick(own: *const Stands, turn: *const Turned, nth: usize) [3]f64 {
        const spot = spots(own.level)[nth];
        return turn.at(.{ spot[0], spot[1], spot[2] + own.wax_px() });
    }
};

pub const Turned = struct {
    faces: f64,
    // cosine and sine of each
    yaw: [2]f64,
    way: [2]f64,
    lean: [2]f64,
    /// px from the shaft to the claw it leans over
    over: f64,

    /// px round its foot as seen, x and y, and how far toward us on the ground
    pub fn at(own: *const Turned, spot: [3]f64) [3]f64 {
        const ahead = spot[0] * own.faces;
        const x = ahead * own.yaw[0] - spot[1] * own.yaw[1];
        const y = ahead * own.yaw[1] + spot[1] * own.yaw[0];
        const along = x * own.way[0] + y * own.way[1] - own.over;
        const across = y * own.way[0] - x * own.way[1];
        const out = own.over + along * own.lean[0] + spot[2] * own.lean[1];
        const up = spot[2] * own.lean[0] - along * own.lean[1];
        const ground = out * own.way[1] + across * own.way[0];
        // upright its rings are seen flatter than what lies
        const slant = number.mix(1.0 / 3.0, 0.5, @min(1, @abs(own.lean[1])));
        return .{ out * own.way[0] - across * own.way[1], ground * slant - up, ground };
    }
};

test "lampstand: upright its wicks stand over its foot, felled its head lies ahead" {
    const t = std.testing;
    for (1..levels + 1) |level| {
        var own: Stands = .{ .level = @intCast(level) };
        try t.expectApproxEqAbs(0, own.top()[0], 1e-9);
        try t.expectApproxEqAbs(-high[level - 1], own.top()[1], 1e-9);
        own.tilt = lies[level - 1];
        for ([_]f64{ 0, 90, 180, 270 }) |way| {
            own.way = way;
            const head = own.top();
            const ahead = head[0] * trig.cos(way * deg) + head[2] * trig.sin(way * deg);
            try t.expect(ahead > high[level - 1] * 0.9);
        }
    }
}

test {
    _ = @import("test_lampstand.zig");
}
