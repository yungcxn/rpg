//! the humming line's spark by the tick: 5 px on one wire, away from the mast, then long dark

const std = @import("std");

/// agent/workfiles/art/world/iron.txt the line, hum: 16 px a frame of 6 ticks, once in 64 frames
const every_px = 64 * 16;
const every_ticks = 64 * 6;
pub const long = 5;
const snow = 2;

/// px of way its foremost one is into the stretch it runs over now
fn front(tick: u32) i32 {
    return @intCast(tick % every_ticks * every_px / every_ticks);
}

pub fn is_snow(behind: i32) bool {
    return behind < snow;
}

pub fn first(from: i32, tick: u32) i32 {
    return from + @mod(front(tick) - from, every_px);
}

test "its front goes 16 px a frame of 6 ticks, by a spot once in 64 frames" {
    try std.testing.expectEqual(0, first(0, 0));
    try std.testing.expectEqual(16, first(0, 6));
    try std.testing.expectEqual(0, first(0, every_ticks));
    const ahead = first(4000, 100);
    try std.testing.expect(ahead >= 4000 and ahead < 4000 + every_px);
}
