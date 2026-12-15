//! the frame clock: real seconds into fixed ticks, and the smoothed frame time the fps shows

const std = @import("std");
const shader_layout = @import("engine:shader/layout.zig");

pub const tick_seconds = 1.0 / @as(f64, shader_layout.ticks_per_second);
// a stall (a breakpoint, a slow frame) runs this many ticks at once at most, the rest is dropped
pub const max_catchup_ticks = 5;
const frame_ms_follow = 0.1;

/// the whole ticks due after `elapsed` more seconds; `pending` keeps the part of a tick left
pub fn due_ticks(pending: *f64, elapsed: f64) u32 {
    pending.* = @min(pending.* + elapsed, max_catchup_ticks * tick_seconds);
    var due: u32 = 0;
    while (pending.* >= tick_seconds) : (pending.* -= tick_seconds) due += 1;
    return due;
}

/// the frame time, smoothed over the last frames; null shows as paused
pub const FrameTime = struct {
    ms: ?f32 = 0,

    pub fn follow(self: *FrameTime, ms: f32) void {
        const was = self.ms orelse 0;
        self.ms = if (was == 0) ms else was + (ms - was) * frame_ms_follow;
    }
};

test "real time runs whole ticks, keeps the rest and caps a stall" {
    const t = std.testing;
    var pending: f64 = 0;
    try t.expectEqual(0, due_ticks(&pending, 0));
    try t.expectEqual(1, due_ticks(&pending, tick_seconds * 1.5));
    try t.expectApproxEqAbs(tick_seconds * 0.5, pending, 1e-12);
    try t.expectEqual(max_catchup_ticks, due_ticks(&pending, 10));
    try t.expectEqual(0, due_ticks(&pending, 0));
}

test "the frame time starts at the first frame, then follows slowly" {
    const t = std.testing;
    var frame_time: FrameTime = .{};
    frame_time.follow(20);
    try t.expectEqual(20, frame_time.ms);
    frame_time.follow(10);
    try t.expectEqual(20 - 10 * frame_ms_follow, frame_time.ms);
}
