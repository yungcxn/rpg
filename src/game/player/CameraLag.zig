//! how far the camera trails the player in subpixels: a tick's move adds, a share fades away

const std = @import("std");
const fixed = @import("engine:fixed.zig");

const CameraLag = @This();

// the share kept a tick: the lag settles at the tick's move times kept / (100 - kept), 167 ms
const kept_hundredths = 90;
// a dash's lag stops here, the player stays well inside the view
const most = fixed.sub(32);

sub: @Vector(2, i32) = .{ 0, 0 },
was: @Vector(2, i32) = .{ 0, 0 },

/// a warp never comes here: Player.place cuts the lag
pub fn follow(self: *CameraLag, moved: @Vector(2, i32)) void {
    const reach: @Vector(2, i32) = @splat(most);
    const lag = fixed.hundredths(self.sub + moved, kept_hundredths);
    self.was = self.sub;
    self.sub = @max(-reach, @min(reach, lag));
}

/// the lag `alpha` of the way into this tick in art px with its fraction: the finished image
/// shifts by the fraction, the art grid stays whole
pub fn drawn(self: CameraLag, alpha: f32) @Vector(2, f32) {
    const was: @Vector(2, f32) = @floatFromInt(self.was);
    const now: @Vector(2, f32) = @floatFromInt(self.sub);
    return (was + (now - was) * @as(@Vector(2, f32), @splat(alpha))) /
        @as(@Vector(2, f32), @splat(fixed.one));
}

test "the lag settles behind a steady walk and catches up after a stop" {
    var lag: CameraLag = .{};
    const walk = @Vector(2, i32){ fixed.one, 0 };
    for (0..120) |_| lag.follow(walk);
    try std.testing.expect(lag.drawn(1)[0] >= 8 and lag.drawn(1)[0] <= 10);
    try std.testing.expect(lag.drawn(0.5)[0] <= lag.drawn(1)[0]);
    for (0..120) |_| lag.follow(.{ 0, 0 });
    try std.testing.expect(@abs(lag.drawn(1)[0]) < 0.5);
}
