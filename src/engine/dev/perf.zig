//! frame cost laps: one clock read per lap, rolling average and window max per part, no alloc

const std = @import("std");

const follow = 1.0 / 16.0;
const window_frames = 120;
const ns_per_ms = 1_000_000.0;

pub fn now() u64 {
    var ts: std.os.linux.timespec = undefined;
    _ = std.os.linux.clock_gettime(.MONOTONIC, &ts);
    return @as(u64, @intCast(ts.sec)) * std.time.ns_per_s + @as(u64, @intCast(ts.nsec));
}

// audio thread time since the last frame: the mix callback adds, the frame takes
var mix_ns: std.atomic.Value(u64) = .init(0);

pub fn add_mix(ns: u64) void {
    _ = mix_ns.fetchAdd(ns, .monotonic);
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
            const t = now();
            self.frame[@backingInt(part)] += t - self.mark;
            self.mark = t;
        }

        // folds the frame's laps into the rolling numbers; audio is the part the mix callback fills
        pub fn end_frame(self: *Self, audio: ?Part) void {
            if (!self.on) return;
            if (audio) |a| self.frame[@backingInt(a)] += mix_ns.swap(0, .monotonic);
            for (&self.frame, &self.avg, &self.window) |*f, *a, *w| {
                const ms: f32 = @as(f32, @floatFromInt(f.*)) / ns_per_ms;
                a.* = if (self.frames == 0) ms else a.* + (ms - a.*) * follow;
                w.* = @max(w.*, ms);
                f.* = 0;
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
            const i = @backingInt(part);
            return .{ .avg = self.avg[i], .max = @max(self.peak[i], self.window[i]) };
        }

        pub fn reset(self: *Self) void {
            self.* = .{ .on = self.on };
        }
    };
}

test "laps fold a frame into average and max, and cost nothing off" {
    const P = enum { a, b };
    var l: Laps(P) = .{};
    l.begin();
    l.lap(.a);
    try std.testing.expectEqual(@as(u64, 0), l.frame[0]);
    l.on = true;
    l.begin();
    const t = now();
    while (now() - t < 2 * std.time.ns_per_ms) {}
    l.lap(.b);
    l.end_frame(null);
    try std.testing.expect(l.row(.b).avg >= 1.5);
    try std.testing.expect(l.row(.b).max >= l.row(.b).avg);
    try std.testing.expectEqual(@as(f32, 0), l.row(.a).avg);
    try std.testing.expectEqual(@as(u64, 0), l.frame[1]);
}
