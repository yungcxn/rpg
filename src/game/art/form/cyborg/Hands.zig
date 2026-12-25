//! where an arm's hands are in its bodies: px from his feet, a row a facing, a point a cell

const SheetStrip = @import("engine:sheet/Strip.zig");
const arm_band = @import("arm_band.zig");

// the machine arm's fist and wrist, the other hand; where the arm hangs on a body drawn without
// it, empty for the others; facings as arm_band.Facing
fist: [arm_band.facings][]const [2]i8 = @splat(&.{}),
wrist: [arm_band.facings][]const [2]i8 = @splat(&.{}),
other: [arm_band.facings][]const [2]i8 = @splat(&.{}),
shoulder: [arm_band.facings][]const [2]i8 = @splat(&.{}),
// his neck, and the degrees he leans ahead there: what stands on his back goes with it
neck: [arm_band.facings][]const [2]i8 = @splat(&.{}),
lean: []const i16 = &.{},

const Hands = @This();

pub const Which = enum { fist, wrist, other, shoulder, neck };

/// a hand from his feet (x right, y down) as the body's cell `spot` stands drawn facing `dir`
pub fn at(hands: *const Hands, which: Which, dir: SheetStrip.Dir, spot: usize) [2]f64 {
    const facing: arm_band.Facing = switch (dir) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
    const rows = switch (which) {
        .fist => &hands.fist,
        .wrist => &hands.wrist,
        .other => &hands.other,
        .shoulder => &hands.shoulder,
        .neck => &hands.neck,
    };
    const point = rows[@backingInt(facing)][spot];
    // a cell mirrors about the line left of its middle px
    const x: f64 = @floatFromInt(if (dir == .left) -1 - @as(i32, point[0]) else point[0]);
    return .{ x, @floatFromInt(point[1]) };
}

test "hands: left is right turned over" {
    const t = @import("std").testing;
    const hands: Hands = .{ .fist = .{ &.{ .{ 0, 0 }, .{ 9, -20 } }, &.{}, &.{} } };
    try t.expectEqual([2]f64{ 9, -20 }, hands.at(.fist, .right, 1));
    try t.expectEqual([2]f64{ -10, -20 }, hands.at(.fist, .left, 1));
}
