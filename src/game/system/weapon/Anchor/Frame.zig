//! his own ground: px ahead of his feet and to the side, as he looks, against px of the field

const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const Player = @import("../../../Player.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Turn = @import("../../../art/form/pirate/anchor/forged/Turn.zig");

const Frame = @This();

/// px down the field a plane px of it is, and back
pub const flat: f32 = Turn.flat;
pub const deep: f32 = 1 / flat;

feet: [2]f32,
dir: SheetStrip.Dir,

pub fn of(player: *const Player) Frame {
    return .{ .feet = fixed.px_float(player.feet_middle()), .dir = player.dir };
}

/// from a place on the field to another in plane px, as long on it as down the screen
pub fn plane(from: [2]f32, to: [2]f32) [2]f32 {
    return .{ to[0] - from[0], (to[1] - from[1]) * deep };
}

/// how long such a way is
pub fn long(off: [2]f32) f32 {
    return @floatCast(trig.hypot(off[0], off[1]));
}

pub fn upright(frame: Frame) bool {
    return frame.dir == .up or frame.dir == .down;
}

pub fn field(frame: Frame, ahead: f32, side: f32) [2]f32 {
    const off = frame.way(ahead, side);
    return .{ frame.feet[0] + off[0], frame.feet[1] + off[1] };
}

/// px on the field so many of his own make
pub fn way(frame: Frame, ahead: f32, side: f32) [2]f32 {
    return switch (frame.dir) {
        .right => .{ ahead, side * flat },
        .left => .{ -ahead, side * flat },
        .down => .{ -side, ahead * flat },
        .up => .{ side, -ahead * flat },
    };
}

/// ahead and to the side of him
pub fn own(frame: Frame, at: [2]f32) [2]f32 {
    const x, const y = plane(frame.feet, at);
    return switch (frame.dir) {
        .right => .{ x, y },
        .left => .{ -x, y },
        .down => .{ y, -x },
        .up => .{ -y, x },
    };
}

/// degrees on the field, 0 right and 90 towards the view, of `yaw` off his look
pub fn world_yaw(frame: Frame, yaw: f32) f32 {
    return switch (frame.dir) {
        .right => yaw,
        .left => 180 - yaw,
        .down => yaw + 90,
        .up => yaw - 90,
    };
}

pub fn own_yaw(frame: Frame, yaw: f32) f32 {
    return switch (frame.dir) {
        .right => yaw,
        .left => 180 - yaw,
        .down => yaw - 90,
        .up => yaw + 90,
    };
}

test "frame: a place of his own is the same back from the field, whatever he looks at" {
    const t = @import("std").testing;
    for (@import("std").enums.values(SheetStrip.Dir)) |dir| {
        const frame: Frame = .{ .feet = .{ 100, 50 }, .dir = dir };
        const back = frame.own(frame.field(30, -12));
        try t.expectApproxEqAbs(30, back[0], 0.001);
        try t.expectApproxEqAbs(-12, back[1], 0.001);
        try t.expectApproxEqAbs(17, frame.own_yaw(frame.world_yaw(17)), 0.001);
        const ahead = frame.field(20, 0);
        const look = dir.ahead();
        try t.expect((ahead[0] - 100) * look[0] + (ahead[1] - 50) * look[1] > 10);
    }
}
