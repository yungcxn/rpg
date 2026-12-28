//! frame cost laps: one clock read each; the F3 average and 1 s max, a run's per frame record

const std = @import("std");
const builtin = @import("builtin");
const linux = std.os.linux;

const follow = 1.0 / 16.0;
const window_ns = std.time.ns_per_s;
const ns_per_ms = 1_000_000.0;
pub const per_ms = ns_per_ms;
pub const per_kilo = 1000.0;

// libc's, through the vdso: std.os.linux's finds no vdso with libc linked (a 77 ns syscall)
pub fn now() u64 {
    if (builtin.os.tag == .windows) return counter_ns();
    return clock_ns(.MONOTONIC);
}

const windows = std.os.windows;

fn counter_ns() u64 {
    var count: windows.LARGE_INTEGER = 0;
    var frequency: windows.LARGE_INTEGER = 0;
    _ = windows.ntdll.RtlQueryPerformanceCounter(&count);
    _ = windows.ntdll.RtlQueryPerformanceFrequency(&frequency);
    const ns = @as(u128, @intCast(count)) * std.time.ns_per_s;
    return @intCast(ns / @as(u128, @intCast(frequency)));
}

extern "kernel32" fn GetCurrentThread() callconv(.winapi) windows.HANDLE;
// the times in 100 ns ticks
extern "kernel32" fn GetThreadTimes(
    thread: windows.HANDLE,
    created: *u64,
    exited: *u64,
    kernel: *u64,
    user: *u64,
) callconv(.winapi) c_int;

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
    if (builtin.os.tag == .windows) {
        var times: [4]u64 = @splat(0);
        const thread = GetCurrentThread();
        _ = GetThreadTimes(thread, &times[0], &times[1], &times[2], &times[3]);
        // windows counts no faults or switches a thread
        return .{ .cpu_ns = (times[2] + times[3]) * 100 };
    }
    var usage: std.posix.system.rusage = undefined;
    _ = std.posix.system.getrusage(std.posix.system.rusage.THREAD, &usage);
    return .{
        .minflt = @intCast(usage.minflt),
        .nvcsw = @intCast(usage.nvcsw),
        .nivcsw = @intCast(usage.nivcsw),
        .cpu_ns = clock_ns(.THREAD_CPUTIME_ID),
    };
}

// the calling thread's user mode instructions, read without a syscall (rdpmc through each
// event's mapped page): they barely move with clock and heat; null where the kernel refuses
// (perf_event_paranoid above 2, no counter); a hybrid cpu counts on each core type's own
// counters, so one event a type, summed: the thread counts on whichever core it runs
const Instructions = struct {
    events: [hybrid_types.len]Event = undefined,
    len: usize = 0,

    pub fn init() ?Instructions {
        if (builtin.cpu.arch != .x86_64 or builtin.os.tag != .linux) return null;
        var counter: Instructions = .{};
        inline for (hybrid_types) |name| if (pmu_type(name)) |pmu| {
            counter.events[counter.len] = Event.init(pmu) orelse {
                counter.deinit();
                return null;
            };
            counter.len += 1;
        };
        if (counter.len > 0) return counter;
        counter.events[0] = Event.init(0) orelse return null;
        counter.len = 1;
        return counter;
    }

    pub fn deinit(self: Instructions) void {
        for (self.events[0..self.len]) |event| event.deinit();
    }

    pub fn read(self: Instructions) u64 {
        var sum: u64 = 0;
        for (self.events[0..self.len]) |event| sum +%= event.read();
        return sum;
    }
};

const hybrid_types = [_][]const u8{ "cpu_core", "cpu_atom" };

const Event = struct {
    fd: i32,
    page: *const volatile linux.perf_event_mmap_page,

    // pmu 0: the one counter set of a cpu that is not hybrid
    fn init(pmu: u64) ?Event {
        var attr: linux.perf_event_attr = .{
            .type = .HARDWARE,
            .config = pmu << 32 | @backingInt(linux.PERF.COUNT.HW.INSTRUCTIONS),
            .flags = .{ .exclude_kernel = true, .exclude_hv = true },
        };
        const opened = linux.perf_event_open(&attr, 0, -1, -1, linux.PERF.FLAG.FD_CLOEXEC);
        if (linux.errno(opened) != .SUCCESS) return null;
        const fd: i32 = @intCast(opened);
        const page_len = std.heap.pageSize();
        const mapped = linux.mmap(null, page_len, .{ .READ = true }, .{ .TYPE = .SHARED }, fd, 0);
        if (linux.errno(mapped) != .SUCCESS) {
            _ = linux.close(fd);
            return null;
        }
        const event: Event = .{ .fd = fd, .page = @ptrFromInt(mapped) };
        if (!event.page.capabilities.user_rdpmc) {
            event.deinit();
            return null;
        }
        return event;
    }

    fn deinit(self: Event) void {
        _ = linux.munmap(@ptrCast(@volatileCast(self.page)), std.heap.pageSize());
        _ = linux.close(self.fd);
    }

    // the kernel's seqlock: its saved count plus the live counter while the event runs on this
    // core (index 0: it does not), again if the kernel moved it meanwhile
    fn read(self: Event) u64 {
        while (true) {
            const seq = self.page.lock;
            compiler_fence();
            const index = self.page.index;
            var count: i64 = self.page.offset;
            if (index != 0) {
                const shift: u6 = @intCast(64 - @as(u32, self.page.pcm_width));
                const raw: i64 = @bitCast(rdpmc(index - 1) << shift);
                count +%= raw >> shift;
            }
            compiler_fence();
            if (self.page.lock == seq) return @bitCast(count);
        }
    }
};

// a hybrid core type's counter set (its pmu type), null on a cpu without it
fn pmu_type(comptime name: []const u8) ?u64 {
    const path = "/sys/bus/event_source/devices/" ++ name ++ "/type";
    const opened = linux.open(path, .{ .CLOEXEC = true }, 0);
    if (linux.errno(opened) != .SUCCESS) return null;
    const fd: i32 = @intCast(opened);
    defer _ = linux.close(fd);
    var buf: [16]u8 = undefined;
    const got = linux.read(fd, &buf, buf.len);
    if (linux.errno(got) != .SUCCESS) return null;
    return std.fmt.parseInt(u64, std.mem.trimEnd(u8, buf[0..got], "\n"), 10) catch null;
}

fn rdpmc(counter: u32) u64 {
    var low: u32 = undefined;
    var high: u32 = undefined;
    asm volatile ("rdpmc"
        : [low] "={eax}" (low),
          [high] "={edx}" (high),
        : [counter] "{ecx}" (counter),
    );
    return @as(u64, high) << 32 | low;
}

fn compiler_fence() void {
    asm volatile ("" ::: .{ .memory = true });
}

/// one part over a run, ms
pub const Spread = struct { min: f64 = 0, p50: f64 = 0, mean: f64 = 0, p99: f64 = 0, max: f64 = 0 };

// sorts `values` in place, each over `per` (ns per ms, instructions per thousand); nearest rank
// percentiles (the smallest value with at least that share of the values at or below it)
pub fn spread(values: []u32, per: f64) Spread {
    if (values.len == 0) return .{};
    std.mem.sortUnstable(u32, values, {}, std.sort.asc(u32));
    var sum: u64 = 0;
    for (values) |value| sum += value;
    const mean = @as(f64, @floatFromInt(sum)) / @as(f64, @floatFromInt(values.len));
    return .{
        .min = scaled(values[0], per),
        .p50 = scaled(values[(values.len * 50 + 99) / 100 - 1], per),
        .mean = mean / per,
        .p99 = scaled(values[(values.len * 99 + 99) / 100 - 1], per),
        .max = scaled(values[values.len - 1], per),
    };
}

fn scaled(value: u32, per: f64) f64 {
    return @as(f64, @floatFromInt(value)) / per;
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
        // a recording's instructions per lapped part beside the times, while the kernel counts
        instructions: ?Instructions = null,
        counted: bool = false,
        instructions_mark: u64 = 0,
        frame_instructions: [count]u64 = @splat(0),
        record_instructions: [max_frames][count]u32 = undefined,

        pub const Column = enum { ns, instructions };

        pub fn begin(self: *Self) void {
            if (!self.on) return;
            self.mark = now();
            if (self.instructions) |counter| self.instructions_mark = counter.read();
        }

        pub fn lap(self: *Self, part: Part) void {
            if (!self.on) return;
            const lap_end = now();
            self.frame[@backingInt(part)] += lap_end - self.mark;
            self.mark = lap_end;
            if (self.instructions) |counter| {
                const read_at = counter.read();
                self.frame_instructions[@backingInt(part)] += read_at - self.instructions_mark;
                self.instructions_mark = read_at;
            }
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
            self.frame_instructions = @splat(0);
        }

        // a frame that is no frame of the measure (a ctl perf window between its steps)
        pub fn drop_frame(self: *Self) void {
            self.frame = @splat(0);
            self.frame_instructions = @splat(0);
        }

        fn keep(self: *Self) void {
            if (self.recorded == max_frames) {
                self.dropped += 1;
                return;
            }
            for (&self.record[self.recorded], self.frame) |*frame_ns, spent_ns| {
                frame_ns.* = @intCast(@min(spent_ns, std.math.maxInt(u32)));
            }
            const frame_instructions = &self.record_instructions[self.recorded];
            for (frame_instructions, self.frame_instructions) |*stored, spent| {
                stored.* = @intCast(@min(spent, std.math.maxInt(u32)));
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
        pub fn column(self: *const Self, of: Column, part: Part, out: *[max_frames]u32) []u32 {
            const values = out[0..self.recorded];
            const frames = switch (of) {
                .ns => self.record[0..self.recorded],
                .instructions => self.record_instructions[0..self.recorded],
            };
            for (values, frames) |*value, *frame| value.* = frame[@backingInt(part)];
            return values;
        }

        pub fn reset(self: *Self) void {
            self.* = .{ .on = self.on, .instructions = self.instructions };
        }

        // the record is written now: a run's first frames would fault its pages in; the counter
        // counts the calling thread
        pub fn start_recording(self: *Self) void {
            const counter = self.instructions orelse Instructions.init();
            self.* = .{
                .on = true,
                .recording = true,
                .instructions = counter,
                .counted = counter != null,
            };
            @memset(&self.record, @splat(0));
            @memset(&self.record_instructions, @splat(0));
        }

        pub fn end_recording(self: *Self) void {
            self.recording = false;
            if (self.instructions) |counter| counter.deinit();
            self.instructions = null;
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
    try std.testing.expectEqualSlices(u32, &.{ 1000, 2000, 3000 }, laps.column(.ns, .a, &out));
    try std.testing.expectEqualSlices(u32, &.{ 0, 0, 0 }, laps.column(.ns, .b, &out));
    laps.end_recording();
}

test "the spread of a run: nearest rank percentiles, exact" {
    var ns: [200]u32 = undefined;
    for (&ns, 0..) |*value, i| value.* = @intCast((200 - i) * 1000);
    const got = spread(&ns, per_ms);
    try std.testing.expectEqual(Spread{
        .min = 0.001,
        .p50 = 0.1,
        .mean = 0.1005,
        .p99 = 0.198,
        .max = 0.2,
    }, got);
    var none: [0]u32 = .{};
    try std.testing.expectEqual(Spread{}, spread(&none, per_ms));
    var one = [_]u32{5_000_000};
    const flat: Spread = .{ .min = 5, .p50 = 5, .mean = 5, .p99 = 5, .max = 5 };
    try std.testing.expectEqual(flat, spread(&one, per_ms));
}

test "the thread's usage grows with its own work" {
    const start = thread_usage();
    const from = now();
    while (now() - from < 2 * std.time.ns_per_ms) {}
    const spent = thread_usage().since(start);
    try std.testing.expect(spent.cpu_ns > 0);
}

test "instructions count the thread's own work: twice the loop, twice the count" {
    const counter = Instructions.init() orelse return error.SkipZigTest;
    defer counter.deinit();
    const short = counted_loop(counter, 100_000);
    const long = counted_loop(counter, 200_000);
    try std.testing.expect(short >= 100_000);
    const ratio = @as(f64, @floatFromInt(long)) / @as(f64, @floatFromInt(short));
    try std.testing.expect(ratio > 1.95 and ratio < 2.05);
}

fn counted_loop(counter: Instructions, steps: u32) u64 {
    const from = counter.read();
    var sum: u32 = 0;
    for (0..steps) |step| {
        sum +%= @truncate(step);
        std.mem.doNotOptimizeAway(sum);
    }
    return counter.read() - from;
}
