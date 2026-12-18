//! frame cost laps: one clock read per lap, rolling average and window max per part, no alloc

const std = @import("std");

// FIXME perf: the perf line's avg is an ewma (alpha 1/16): only the last ~31 of a 300 frame run
//   count, so a heavy periodic tick (wind step 0.133 ms vs 0.016 avg) weighs by where the run ends;
//   and the max (peak, window below) covers only the last finished 120 frame window plus the
//   running one: after 300 frames frames 1-120 are never in it (an early spike is invisible)
//   fix: keep the ewma for the F3 rows only; for ctl perf keep a dev only fixed array of per frame
//   ns per part (300 frames x 10 parts x 4 B = 12 KB, comptime max, no alloc; overflow: stop
//   recording, count the rest), and at the reply sort it and print min/p50/mean/p99/max per part
//   gain: the mean alone cuts run to run noise ~3x (ab.log fast cpu moves 8 % with equal code); p99
//   and max cover the whole run (rules.txt: the worst frame and p99 beside the median)
const follow = 1.0 / 16.0;
const window_frames = 120;
const ns_per_ms = 1_000_000.0;

// FIXME perf: std.os.linux.clock_gettime skips the vdso in this build: with link_libc std finds the
//   vdso through elf_aux_maybe, which only zig's own _start sets, so every call is a real syscall;
//   measured (probe/frame/clock.zig, libc linked) 77-80 ns a call, aux null, libc's 10 ns; callers:
//   Renderer.render 3 calls plus waited_since every frame (also in the player release, where nobody
//   reads wait_ns), the laps when on, and the mix thread 2-3 a block (rules.txt: the audio thread
//   calls no kernel)
//   fix: std.posix.system.clock_gettime (libc's, vdso); also take the wait clock reads in
//   Renderer.render only while laps are on (a flag lap.set_on sets), and let lap.end_frame return
//   before take_wait and the gpu blend when off; grep src for other std.os.linux.clock_gettime
//   gain: ~0.4 us a frame in release, ~1.5 us with laps on, no syscall on the audio thread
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
        // FIXME perf: in a window frames are uncapped, so most frames run no tick and the tick
        //   parts add 0: the F3 ewma shows tick cost x 60/fps (1/50 of the truth at 3000 fps), and
        //   the 120 frame max window keeps a spike on screen for only 40-80 ms
        //   fix: skip the ewma and max of a part with spent_ns == 0 this frame; size the max window
        //   by time (1 s on the frame clock), not frames; the audio part shows the worst block
        //   (Audio.zig FIXME) instead of a per frame sum
        //   gain: true F3 numbers in a window; compare F3 with ctl perf offscreen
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
