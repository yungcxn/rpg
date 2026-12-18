//! frame cost laps: one clock read each; the F3 average and 1 s max, a run's per frame record

const std = @import("std");

const follow = 1.0 / 16.0;
const window_ns = std.time.ns_per_s;
const ns_per_ms = 1_000_000.0;

// libc's, through the vdso: std.os.linux's finds no vdso with libc linked (a 77 ns syscall)
pub fn now() u64 {
    return clock_ns(.MONOTONIC);
}

fn clock_ns(clock: std.posix.system.clockid_t) u64 {
    var time: std.posix.system.timespec = undefined;
    _ = std.posix.system.clock_gettime(clock, &time);
    return @as(u64, @intCast(time.sec)) * std.time.ns_per_s + @as(u64, @intCast(time.nsec));
}

/// what the calling thread cost the kernel and the cpu so far
pub const Usage = struct {
    minflt: u64 = 0,
    nvcsw: u64 = 0,
    nivcsw: u64 = 0,
    cpu_ns: u64 = 0,

    pub fn since(self: Usage, start: Usage) Usage {
        return .{
            .minflt = self.minflt - start.minflt,
            .nvcsw = self.nvcsw - start.nvcsw,
            .nivcsw = self.nivcsw - start.nivcsw,
            .cpu_ns = self.cpu_ns - start.cpu_ns,
        };
    }
};

// two syscalls: a run's start and end only; the cpu time from the thread's clock, as rusage's
// moves in scheduler ticks
pub fn thread_usage() Usage {
    var usage: std.posix.system.rusage = undefined;
    _ = std.posix.system.getrusage(std.posix.system.rusage.THREAD, &usage);
    return .{
        .minflt = @intCast(usage.minflt),
        .nvcsw = @intCast(usage.nvcsw),
        .nivcsw = @intCast(usage.nivcsw),
        .cpu_ns = clock_ns(.THREAD_CPUTIME_ID),
    };
}

/// one part over a run, ms
pub const Spread = struct { min: f64 = 0, p50: f64 = 0, mean: f64 = 0, p99: f64 = 0, max: f64 = 0 };

// sorts `ns` in place; nearest rank percentiles (the smallest value with at least that share of
// the values at or below it)
pub fn spread(ns: []u32) Spread {
    if (ns.len == 0) return .{};
    std.mem.sortUnstable(u32, ns, {}, std.sort.asc(u32));
    var sum: u64 = 0;
    for (ns) |value| sum += value;
    const mean_ns = @as(f64, @floatFromInt(sum)) / @as(f64, @floatFromInt(ns.len));
    return .{
        .min = ms(ns[0]),
        .p50 = ms(ns[(ns.len * 50 + 99) / 100 - 1]),
        .mean = mean_ns / ns_per_ms,
        .p99 = ms(ns[(ns.len * 99 + 99) / 100 - 1]),
        .max = ms(ns[ns.len - 1]),
    };
}

fn ms(ns: u32) f64 {
    return @as(f64, @floatFromInt(ns)) / ns_per_ms;
}

/// `max_frames` frames of a run are kept per part (0: none, the player release); the frames past
/// it are dropped and counted
pub fn Laps(comptime Part: type, comptime max_frames: usize) type {
    return struct {
        const Self = @This();
        pub const count = std.enums.values(Part).len;

        pub const Row = struct { avg: f32, max: f32 };

        // off: lap costs a branch, nothing else
        on: bool = false,
        recording: bool = false,
        mark: u64 = 0,
        frame: [count]u64 = @splat(0),
        avg: [count]f32 = @splat(0),
        peak: [count]f32 = @splat(0),
        window: [count]f32 = @splat(0),
        window_from: u64 = 0,
        recorded: u32 = 0,
        dropped: u32 = 0,
        record: [max_frames][count]u32 = undefined,

        pub fn begin(self: *Self) void {
            if (self.on) self.mark = now();
        }

        pub fn lap(self: *Self, part: Part) void {
            if (!self.on) return;
            const lap_end = now();
            self.frame[@backingInt(part)] += lap_end - self.mark;
            self.mark = lap_end;
        }

        // time another clock measured (the mix thread, the gpu, the renderer's split)
        pub fn add(self: *Self, part: Part, ns: u64) void {
            self.frame[@backingInt(part)] += ns;
        }

        pub fn end_frame(self: *Self) void {
            if (!self.on) return;
            if (max_frames > 0 and self.recording) self.keep();
            self.fold();
            self.frame = @splat(0);
        }

        fn keep(self: *Self) void {
            if (self.recorded == max_frames) {
                self.dropped += 1;
                return;
            }
            for (&self.record[self.recorded], self.frame) |*frame_ns, spent_ns| {
                frame_ns.* = @intCast(@min(spent_ns, std.math.maxInt(u32)));
            }
            self.recorded += 1;
        }

        // a part with no work this frame (no tick due in an uncapped window) keeps its numbers;
        // the max holds the last full second, on the frame clock
        fn fold(self: *Self) void {
            for (self.frame, &self.avg, &self.window) |spent_ns, *avg, *window_max| {
                if (spent_ns == 0) continue;
                const spent_ms: f32 = @as(f32, @floatFromInt(spent_ns)) / ns_per_ms;
                avg.* = if (avg.* == 0) spent_ms else avg.* + (spent_ms - avg.*) * follow;
                window_max.* = @max(window_max.*, spent_ms);
            }
            if (self.mark - self.window_from < window_ns) return;
            self.peak = self.window;
            self.window = @splat(0);
            self.window_from = self.mark;
        }

        pub fn row(self: *const Self, part: Part) Row {
            const index = @backingInt(part);
            return .{ .avg = self.avg[index], .max = @max(self.peak[index], self.window[index]) };
        }

        pub fn kept(self: *const Self) []const [count]u32 {
            return self.record[0..self.recorded];
        }

        // one part's kept frames, copied into `out`
        pub fn column(self: *const Self, part: Part, out: *[max_frames]u32) []u32 {
            const values = out[0..self.recorded];
            for (values, self.kept()) |*value, *frame_ns| value.* = frame_ns[@backingInt(part)];
            return values;
        }

        pub fn reset(self: *Self) void {
            self.* = .{ .on = self.on };
        }

        // the record is written now: a run's first frames would fault its pages in
        pub fn start_recording(self: *Self) void {
            self.* = .{ .on = true, .recording = true };
            @memset(&self.record, @splat(0));
        }
    };
}

test "laps fold a frame into average and max, and cost nothing off" {
    const P = enum { a, b };
    var laps: Laps(P, 0) = .{};
    laps.begin();
    laps.lap(.a);
    try std.testing.expectEqual(@as(u64, 0), laps.frame[0]);

    laps.on = true;
    laps.begin();
    const start = now();
    while (now() - start < 2 * std.time.ns_per_ms) {}
    laps.lap(.b);
    laps.end_frame();
    try std.testing.expect(laps.row(.b).avg >= 1.5);
    try std.testing.expect(laps.row(.b).max >= laps.row(.b).avg);
    try std.testing.expectEqual(@as(f32, 0), laps.row(.a).avg);
    try std.testing.expectEqual(@as(u64, 0), laps.frame[1]);

    const was = laps.row(.b);
    laps.end_frame();
    try std.testing.expectEqual(was, laps.row(.b));
}

test "a run keeps every frame up to its max and counts the rest as dropped" {
    const P = enum { a, b };
    var laps: Laps(P, 3) = .{};
    laps.start_recording();
    for (1..6) |frame| {
        laps.add(.a, frame * 1000);
        laps.end_frame();
    }
    try std.testing.expectEqual(@as(u32, 3), laps.recorded);
    try std.testing.expectEqual(@as(u32, 2), laps.dropped);
    var out: [3]u32 = undefined;
    try std.testing.expectEqualSlices(u32, &.{ 1000, 2000, 3000 }, laps.column(.a, &out));
    try std.testing.expectEqualSlices(u32, &.{ 0, 0, 0 }, laps.column(.b, &out));
}

test "the spread of a run: nearest rank percentiles, exact" {
    var ns: [200]u32 = undefined;
    for (&ns, 0..) |*value, i| value.* = @intCast((200 - i) * 1000);
    const got = spread(&ns);
    try std.testing.expectEqual(Spread{
        .min = 0.001,
        .p50 = 0.1,
        .mean = 0.1005,
        .p99 = 0.198,
        .max = 0.2,
    }, got);
    var none: [0]u32 = .{};
    try std.testing.expectEqual(Spread{}, spread(&none));
    var one = [_]u32{5_000_000};
    const flat: Spread = .{ .min = 5, .p50 = 5, .mean = 5, .p99 = 5, .max = 5 };
    try std.testing.expectEqual(flat, spread(&one));
}

test "the thread's usage grows with its own work" {
    const start = thread_usage();
    const from = now();
    while (now() - from < 2 * std.time.ns_per_ms) {}
    const spent = thread_usage().since(start);
    try std.testing.expect(spent.cpu_ns > 0);
}
