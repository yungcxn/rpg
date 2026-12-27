//! how the anchor lies in space, and its three axes there: x right, down the field, up

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");

/// 0 ahead, 90 towards the view, 180 behind
yaw: f64,
/// -90 it hangs, crown down, 90 it stands on its ring
pitch: f64,
/// under 1: tipped towards the view or away, that much of its length shows; `yaw` counts no more
long: f64 = 1,
/// about its shank: 0 its arms stand upright, 90 it lies on its back, an arm to each side
roll: f64 = 0,

const Turn = @This();

/// a px down the field is so much on the screen
pub const flat = 0.55;

/// as the bodies' table has it: 0 right, 90 down the screen, how much of its length shows
pub fn seen(degrees: f64, long: f64) Turn {
    return .{ .yaw = 0, .pitch = -degrees, .long = long };
}

/// from one to the next
pub fn between(from: Turn, to: Turn, share: f64) Turn {
    return .{
        .yaw = number.mix(from.yaw, to.yaw, share),
        .pitch = number.mix(from.pitch, to.pitch, share),
        .long = number.mix(from.long, to.long, share),
        .roll = number.mix(from.roll, to.roll, share),
    };
}

/// in the steps the strips turn it by: it does not swim while it hangs still
pub fn stepped(turn: Turn) Turn {
    var out = turn;
    out.yaw = number.half_even(turn.yaw * (1.0 / 6.0)) * 6;
    // seen shorter its slant is free
    if (turn.long >= 1) out.pitch = five(turn.pitch);
    out.roll = five(turn.roll);
    return out;
}

fn five(degrees: f64) f64 {
    return number.half_even(degrees * (1.0 / 5.0)) * 5;
}

pub const Axes = struct {
    along: [3]f64,
    out: [3]f64,
    across: [3]f64,
    // 0 its arms stand upright, 1 they lie as it hangs or stands
    steep: f64,

    pub fn at(axes: Axes, u: f64, v: f64, w: f64) [3]f64 {
        var place: [3]f64 = undefined;
        for (&place, axes.along, axes.out, axes.across) |*p, d, e, q| p.* = d * u + e * v + q * w;
        return place;
    }

    // about its shank, the face with the skull always up: which way round is by where it points
    fn rolled(axes: Axes, degrees: f64, nearer: bool) Axes {
        const roll = std.math.degreesToRadians(degrees);
        const cr = trig.cos(roll);
        const sr = trig.sin(roll) * @as(f64, if (nearer) 1 else -1);
        const face: f64 = if (nearer) -1 else 1;
        var out = axes;
        for (&out.out, &out.across, axes.out, axes.across) |*arm, *side, upright, level| {
            arm.* = cr * upright + sr * level;
            side.* = (cr * level - sr * upright) * face;
        }
        return out;
    }
};

/// its axes in space
pub fn spread(turn: Turn) Axes {
    const pitch = std.math.degreesToRadians(turn.pitch);
    const cb = trig.cos(pitch);
    const sb = trig.sin(pitch);
    if (turn.long < 1) {
        const k = turn.long;
        const side: f64 = if (sb < 0) 1 else -1;
        const far = @sqrt(1 - k * k) * side;
        return .{
            .along = .{ k * cb, far, far * flat + k * sb },
            .out = .{ sb, 0, -cb },
            .across = .{ 0, k * side, k * flat },
            .steep = @abs(trig.sin(std.math.degreesToRadians(five(turn.pitch)))),
        };
    }
    const yaw = std.math.degreesToRadians(turn.yaw);
    const ca = trig.cos(yaw);
    const sa = trig.sin(yaw);
    const axes: Axes = .{
        .along = .{ ca * cb, sa * cb, sb },
        .out = .{ -ca * sb, -sa * sb, cb },
        .across = .{ -sa, ca, 0 },
        .steep = @abs(sb),
    };
    return if (turn.roll == 0) axes else axes.rolled(turn.roll, sa * cb > 0);
}

test "turn: rolled on its back its arms lie to the sides, its face up, it points as it did" {
    const t = std.testing;
    for ([_]f64{ 90, -90, 60, -120 }) |yaw| {
        const upright = spread(.{ .yaw = yaw, .pitch = -9 });
        const lies = spread(.{ .yaw = yaw, .pitch = -9, .roll = 90 });
        try t.expectEqual(upright.along, lies.along);
        try t.expectApproxEqAbs(0, lies.out[2], 0.01);
        try t.expect(lies.across[2] > 0.95);
        var off: f64 = 0;
        for (lies.along, lies.out) |along, out| off += along * out;
        try t.expectApproxEqAbs(0, off, 0.001);
    }
}
