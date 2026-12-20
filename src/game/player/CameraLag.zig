//! how far the camera trails the player in subpixels: a tick's move adds, a share fades away

const std = @import("std");
const fixed = @import("engine:fixed.zig");

const CameraLag = @This();

const Settle = enum { glide, beat, replay, decay };
// shortcut: the motion page's settle options side by side; the pick stays, the rest is cut
pub const settle: Settle = .glide;

// the share kept a tick: the lag settles at the tick's move times kept / (100 - kept), 167 ms
const kept_hundredths = 90;
// a dash's lag stops here, the player stays well inside the view
const most = fixed.sub(32);
// a move this long in one tick is a warp (tp, a door, a rewind): the camera cuts, no glide
const warp = fixed.sub(32);
// beat: a steady move's lag in ticks of it, reached and given back at half a px a tick
const beat_lag_ticks = 9;
const beat_pace = fixed.sub(0.5);
// replay: the camera walks the player's own path this many ticks late
const replay_ticks = 10;

sub: @Vector(2, i32) = .{ 0, 0 },
was: @Vector(2, i32) = .{ 0, 0 },
path: [replay_ticks]@Vector(2, i32) = @splat(.{ 0, 0 }),
path_at: u8 = 0,

pub fn follow(self: *CameraLag, at: @Vector(2, i32), moved: @Vector(2, i32)) void {
    self.was = self.sub;
    if (fixed.squared(moved) > @as(i64, warp) * warp) {
        self.sub = .{ 0, 0 };
        self.was = .{ 0, 0 };
        self.path = @splat(at);
        return;
    }
    const reach: @Vector(2, i32) = @splat(most);
    switch (settle) {
        .glide, .decay => {
            const lag = fixed.hundredths(self.sub + moved, kept_hundredths);
            self.sub = @max(-reach, @min(reach, lag));
        },
        .beat => {
            const ticks: @Vector(2, i32) = @splat(beat_lag_ticks);
            const goal = @max(-reach, @min(reach, moved * ticks));
            const pace: @Vector(2, i32) = @splat(beat_pace);
            self.sub += @max(-pace, @min(pace, goal - self.sub));
        },
        .replay => {
            const then = self.path[self.path_at];
            self.path[self.path_at] = at;
            self.path_at = (self.path_at + 1) % replay_ticks;
            self.sub = fixed.from_px(fixed.px(at) - fixed.px(then));
            self.sub = @max(-reach, @min(reach, self.sub));
        },
    }
}

/// the whole px the camera stands behind the player's own whole px
pub fn px(self: CameraLag) @Vector(2, i32) {
    return fixed.nearest_px(self.sub);
}

/// the lag `alpha` of the way into this tick in art px: a glide keeps its fraction (the
/// finished image shifts by it, the art grid stays whole), the rest whole px
pub fn drawn(self: CameraLag, alpha: f32) @Vector(2, f32) {
    if (settle != .glide) return @floatFromInt(self.px());
    const was: @Vector(2, f32) = @floatFromInt(self.was);
    const now: @Vector(2, f32) = @floatFromInt(self.sub);
    return (was + (now - was) * @as(@Vector(2, f32), @splat(alpha))) /
        @as(@Vector(2, f32), @splat(fixed.one));
}

test "the lag settles behind a steady walk, catches up after a stop and cuts on a warp" {
    var lag: CameraLag = .{};
    var at = @Vector(2, i32){ 0, 0 };
    const walk = @Vector(2, i32){ fixed.one, 0 };
    for (0..120) |_| {
        at += walk;
        lag.follow(at, walk);
    }
    try std.testing.expect(lag.px()[0] >= 8 and lag.px()[0] <= 10);
    for (0..120) |_| lag.follow(at, .{ 0, 0 });
    try std.testing.expectEqual(@Vector(2, i32){ 0, 0 }, lag.px());
    lag.follow(at + @Vector(2, i32){ 0, fixed.sub(200) }, .{ 0, fixed.sub(200) });
    try std.testing.expectEqual(@Vector(2, i32){ 0, 0 }, lag.sub);
}
