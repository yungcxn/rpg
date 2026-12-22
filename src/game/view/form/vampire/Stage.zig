//! a move drawn from the side in its mockup, laid on the world along the way he faces

// the mockups stand him at the left facing right: `ahead` px in front of his feet, `up` px over the
// ground; `aside` px to the right of his way (down the screen facing right)
feet: [2]f64,
dir: SheetStrip.Dir,

const Stage = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../../Player.zig");

pub fn of(player: *const Player) Stage {
    const feet = fixed.to_float(player.feet_middle());
    return .{ .feet = .{ feet[0], feet[1] }, .dir = player.dir };
}

pub fn at(stage: Stage, ahead: f64, up: f64) [2]f64 {
    return stage.beside(ahead, 0, up);
}

pub fn beside(stage: Stage, ahead: f64, aside: f64, up: f64) [2]f64 {
    const x, const y = stage.feet;
    return switch (stage.dir) {
        .right => .{ x + ahead, y + aside - up },
        .left => .{ x - ahead, y + aside - up },
        .down => .{ x - aside, y + ahead - up },
        .up => .{ x + aside, y - ahead - up },
    };
}

/// the screen's ground line `ahead` px in front of him
pub fn ground(stage: Stage, ahead: f64) f64 {
    return stage.at(ahead, 0)[1];
}

/// behind the body where the move reaches away up the screen
pub fn key(stage: Stage, feet_key: f32, over: f32) f32 {
    return if (stage.dir == .up) feet_key - over else feet_key + over;
}

test "stage: ahead follows the facing, up is always up the screen" {
    const t = std.testing;
    var stage: Stage = .{ .feet = .{ 100, 50 }, .dir = .right };
    try t.expectEqual([2]f64{ 110, 47 }, stage.at(10, 3));
    stage.dir = .left;
    try t.expectEqual([2]f64{ 90, 47 }, stage.at(10, 3));
    stage.dir = .down;
    try t.expectEqual([2]f64{ 100, 57 }, stage.at(10, 3));
    stage.dir = .up;
    try t.expectEqual([2]f64{ 102, 37 }, stage.beside(10, 2, 3));
    try t.expectEqual(@as(f64, 40), stage.ground(10));
}
