//! frame cost laps: one clock read per lap, rolling average and window max per part, no alloc

const std = @import("std");

const follow = 1.0 / 16.0;
const window_frames = 120;
const ns_per_ms = 1_000_000.0;

pub fn now() u64 {
    var time: std.os.linux.timespec = undefined;
    _ = std.os.linux.clock_gettime(.MONOTONIC, &time);
    return @as(u64, @intCast(time.sec)) * std.time.ns_per_s + @as(u64, @intCast(time.nsec));
}

// time the renderer sat waiting (frame pacing, vsync, the gpu's fence), not cost
var wait_ns: std.atomic.Value(u64) = .init(0);

pub fn waited_since(start: u64) void {
    _ = wait_ns.fetchAdd(now() - start, .monotonic);
}

pub fn take_wait() u64 {
    return wait_ns.swap(0, .monotonic);
}

pub fn Laps(comptime Part: type) type {
    return struct {
        const Self = @This();
        pub const count = std.enums.values(Part).len;

        pub const Row = struct { avg: f32, max: f32 };

        // off: lap costs a branch, nothing else
        on: bool = false,
        mark: u64 = 0,
        frame: [count]u64 = @splat(0),
        avg: [count]f32 = @splat(0),
        peak: [count]f32 = @splat(0),
        window: [count]f32 = @splat(0),
        seen: u32 = 0,
        frames: u64 = 0,

        pub fn begin(self: *Self) void {
            if (self.on) self.mark = now();
        }

        pub fn lap(self: *Self, part: Part) void {
            if (!self.on) return;
            const lap_end = now();
            self.frame[@backingInt(part)] += lap_end - self.mark;
            self.mark = lap_end;
        }

        // folds the frame's laps into the rolling numbers; `audio` takes the mix thread's time
        // since the last frame (Audio.take_mixed_ns)
        pub fn end_frame(self: *Self, audio: ?Part, mixed_ns: u64) void {
            if (!self.on) return;
            if (audio) |part| self.frame[@backingInt(part)] += mixed_ns;
            for (&self.frame, &self.avg, &self.window) |*spent_ns, *avg, *window_max| {
                const ms: f32 = @as(f32, @floatFromInt(spent_ns.*)) / ns_per_ms;
                avg.* = if (self.frames == 0) ms else avg.* + (ms - avg.*) * follow;
                window_max.* = @max(window_max.*, ms);
                spent_ns.* = 0;
            }

            self.frames += 1;
            self.seen += 1;
            if (self.seen == window_frames) {
                self.peak = self.window;
                self.window = @splat(0);
                self.seen = 0;
            }
        }

        pub fn row(self: *const Self, part: Part) Row {
            const index = @backingInt(part);
            return .{ .avg = self.avg[index], .max = @max(self.peak[index], self.window[index]) };
        }

        pub fn reset(self: *Self) void {
            self.* = .{ .on = self.on };
        }
    };
}

test "laps fold a frame into average and max, and cost nothing off" {
    const P = enum { a, b };
    var laps: Laps(P) = .{};
    laps.begin();
    laps.lap(.a);
    try std.testing.expectEqual(@as(u64, 0), laps.frame[0]);

    laps.on = true;
    laps.begin();
    const start = now();
    while (now() - start < 2 * std.time.ns_per_ms) {}
    laps.lap(.b);
    laps.end_frame(null, 0);
    try std.testing.expect(laps.row(.b).avg >= 1.5);
    try std.testing.expect(laps.row(.b).max >= laps.row(.b).avg);
    try std.testing.expectEqual(@as(f32, 0), laps.row(.a).avg);
    try std.testing.expectEqual(@as(u64, 0), laps.frame[1]);
}
