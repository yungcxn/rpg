//! where a frame's cpu time goes: the laps the sim tick, scene build and render submit fill

const std = @import("std");
const build_options = @import("build_options");
const engine_perf = @import("engine:perf.zig");

pub const Part = enum {
    player,
    mobs,
    particles,
    ambience,
    world,
    scene,
    overlay,
    record,
    acquire,
    queue,
    present,
    audio,
    audio_block,
    wait,
    canary,
    gpu_shadow,
    gpu_scene,
    gpu_light,
    gpu_out,
};

// player to present lead the enum: the main thread's cost, the cpu sum
const cpu_parts = @backingInt(Part.present) + 1;
// the game's own laps: record to present wrap driver calls and the offscreen pace's wait
const instruction_parts = @backingInt(Part.overlay) + 1;
const record_frames = if (build_options.dev) 1024 else 0;
const canary_words = 1024;
const canary_steps = 2048;
const ns_per_ms = 1_000_000.0;

pub const max_line = 2048;

pub var laps: engine_perf.Laps(Part, record_frames) = .{};

// a ctl perf run's counters, summed over its frames
const Run = struct {
    xruns: u64 = 0,
    short_writes: u64 = 0,
    ring_drops: u64 = 0,
    stolen_voices: u64 = 0,
    worst_gap_ns: u64 = 0,
    lapped_ns: u64 = 0,
    usage_from: engine_perf.Usage = .{},
    usage: engine_perf.Usage = .{},
};

var run: Run = .{};

pub fn begin() void {
    if (!build_options.dev) return;
    laps.begin();
}

pub fn lap(part: Part) void {
    if (!build_options.dev) return;
    laps.lap(part);
}

// the render lap goes to record, less what the renderer's own clock reads put elsewhere
// (Renderer.take_submit_split)
pub fn render(split: anytype) void {
    if (!build_options.dev) return;
    if (!laps.on) return;
    laps.lap(.record);
    laps.add(.acquire, split.acquire_ns);
    laps.add(.queue, split.queue_ns);
    laps.add(.present, split.present_ns);
    laps.add(.wait, split.wait_ns);
    const elsewhere = split.acquire_ns + split.queue_ns + split.present_ns + split.wait_ns;
    laps.frame[@backingInt(Part.record)] -|= elsewhere;
}

// fixed work: a machine that drifted (clock, heat, load) moves it while the game's own parts may
// not (Daly 2020); the seed is the clock so nothing folds at compile time
pub fn canary() void {
    if (!build_options.dev) return;
    if (!laps.on) return;
    var words: [canary_words]u32 align(@alignOf(@Vector(8, u32))) = undefined;
    var state: u32 = @truncate(laps.mark | 1);
    for (0..canary_steps) |step| {
        state ^= state << 13;
        state ^= state >> 17;
        state ^= state << 5;
        words[step % canary_words] = state;
    }
    const lanes: *const [canary_words / 8]@Vector(8, u32) = @ptrCast(&words);
    var sum: @Vector(8, u32) = @splat(0);
    for (lanes) |lane| sum +%= lane;
    std.mem.doNotOptimizeAway(@reduce(.Add, sum));
    laps.lap(.canary);
}

// the gpu passes of the newest finished frame (raw ms) and the mix thread's blocks since the last
// frame (Audio.take_block_stats) join the frame; a frame not kept (a perf window between its
// steps) adds only to the run's counters
pub fn end_frame(gpu_pass_ms: [4]f32, audio: anytype, kept: bool) void {
    if (!build_options.dev) return;
    if (!laps.on) return;
    const gpu_parts = [_]Part{ .gpu_shadow, .gpu_scene, .gpu_light, .gpu_out };
    for (gpu_parts, gpu_pass_ms) |part, pass_ms| {
        laps.add(part, @intFromFloat(@max(pass_ms, 0) * ns_per_ms));
    }
    laps.add(.audio, audio.mixed_ns);
    laps.add(.audio_block, audio.worst_block_ns);
    if (laps.recording) {
        run.xruns += audio.xruns;
        run.short_writes += audio.short_writes;
        run.ring_drops += audio.ring_drops;
        run.stolen_voices += audio.stolen_voices;
        run.worst_gap_ns = @max(run.worst_gap_ns, audio.worst_gap_ns);
        run.lapped_ns += laps.frame[@backingInt(Part.canary)];
        for (laps.frame[0..cpu_parts]) |spent_ns| run.lapped_ns += spent_ns;
    }
    if (kept) laps.end_frame() else laps.drop_frame();
}

pub fn set_on(on: bool) void {
    if (laps.on == on) return;
    laps.reset();
    laps.on = on;
}

// the thread's usage is read last: the record's first touch is no fault of the run
pub fn start_run() void {
    if (!build_options.dev) return;
    laps.start_recording();
    run = .{};
    run.usage_from = engine_perf.thread_usage();
}

pub fn end_run() void {
    if (!build_options.dev) return;
    laps.end_recording();
    run.usage = engine_perf.thread_usage().since(run.usage_from);
}

// one line: every part's min/p50/mean/p99/max ms over the run, the cpu sum's own, the counters;
// too long for `buf` is an error reply, never a cut line
pub fn line(buf: []u8) []const u8 {
    var writer: std.Io.Writer = .fixed(buf);
    write_line(&writer) catch return "err perf line too long";
    return writer.buffered();
}

fn write_line(writer: *std.Io.Writer) std.Io.Writer.Error!void {
    try writer.print("perf frames={d} dropped={d}", .{ laps.recorded, laps.dropped });
    var column: [record_frames]u32 = undefined;
    for (std.enums.values(Part)) |part| {
        const times = laps.column(.ns, part, &column);
        try write_spread(writer, @tagName(part), engine_perf.spread(times, engine_perf.per_ms));
    }
    const kept = laps.kept();
    for (column[0..kept.len], kept) |*sum, *frame_ns| {
        sum.* = 0;
        for (frame_ns[0..cpu_parts]) |spent_ns| sum.* +|= spent_ns;
    }
    try write_spread(writer, "cpu", engine_perf.spread(column[0..kept.len], engine_perf.per_ms));
    if (laps.counted) for (std.enums.values(Part)[0..instruction_parts]) |part| {
        const counts = laps.column(.instructions, part, &column);
        const spread = engine_perf.spread(counts, engine_perf.per_kilo);
        try writer.print(" ins_{s}=", .{@tagName(part)});
        try write_five(writer, spread);
    };

    const frames = laps.recorded + laps.dropped;
    const unlapped_ns = @as(f64, @floatFromInt(run.usage.cpu_ns)) -
        @as(f64, @floatFromInt(run.lapped_ns));
    const frames_f: f64 = @floatFromInt(@max(frames, 1));
    const unlapped_frame_ns = unlapped_ns / frames_f;
    try writer.print(" audio_xruns={d} audio_short_writes={d} audio_ring_drops={d} " ++
        "audio_stolen={d} audio_gap_max={d:.4} minflt={d} nvcsw={d} nivcsw={d} unlapped={d:.4}", .{
        run.xruns,
        run.short_writes,
        run.ring_drops,
        run.stolen_voices,
        @as(f64, @floatFromInt(run.worst_gap_ns)) / ns_per_ms,
        run.usage.minflt,
        run.usage.nvcsw,
        run.usage.nivcsw,
        unlapped_frame_ns / ns_per_ms,
    });
}

fn write_spread(writer: *std.Io.Writer, name: []const u8, spread: engine_perf.Spread) !void {
    try writer.print(" {s}=", .{name});
    try write_five(writer, spread);
}

fn write_five(writer: *std.Io.Writer, spread: engine_perf.Spread) !void {
    try writer.print("{d:.4}/{d:.4}/{d:.4}/{d:.4}/{d:.4}", .{
        spread.min,
        spread.p50,
        spread.mean,
        spread.p99,
        spread.max,
    });
}

// the F3 block: a row of avg:max ms per group of parts
const f3_rows = [_]struct { []const u8, []const Part }{
    .{ "tick", &.{ .player, .mobs, .particles, .ambience, .world } },
    .{ "frame", &.{ .scene, .overlay, .wait, .canary } },
    .{ "submit", &.{ .record, .acquire, .queue, .present } },
    .{ "audio", &.{ .audio, .audio_block } },
    .{ "gpu", &.{ .gpu_shadow, .gpu_scene, .gpu_light, .gpu_out } },
};

pub const row_count = f3_rows.len;
pub const row_len = 80;

fn short_name(part: Part) []const u8 {
    return switch (part) {
        .player => "plr",
        .mobs => "bot",
        .particles => "prt",
        .ambience => "amb",
        .world => "wld",
        .scene => "scn",
        .overlay => "ovl",
        .record => "rec",
        .acquire => "acq",
        .queue => "que",
        .present => "pre",
        .audio => "mix",
        .audio_block => "blk",
        .wait => "wait",
        .canary => "can",
        .gpu_shadow => "shd",
        .gpu_scene => "scn",
        .gpu_light => "lit",
        .gpu_out => "out",
    };
}

pub fn rows(bufs: *[row_count][row_len]u8) [row_count][]const u8 {
    var out: [row_count][]const u8 = undefined;
    for (&out, bufs, f3_rows) |*row, *buf, group| {
        var writer: std.Io.Writer = .fixed(buf);
        writer.writeAll(group[0]) catch {};
        for (group[1]) |part| {
            const times = laps.row(part);
            const name = short_name(part);
            writer.print(" {s} {d:.1}:{d:.1}", .{ name, times.avg, times.max }) catch {};
        }
        row.* = writer.buffered();
    }
    return out;
}

test "the line names every part and every counter, and the worst numbers still fit" {
    start_run();
    defer {
        set_on(false);
        run = .{};
    }
    begin();
    lap(.player);
    render(.{ .acquire_ns = 1, .queue_ns = 2, .present_ns = 3, .wait_ns = 4 });
    canary();
    end_frame(.{ 0.1, 0.2, 0.3, 0.4 }, .{
        .mixed_ns = 5,
        .worst_block_ns = 5,
        .worst_gap_ns = 7,
        .xruns = 1,
        .short_writes = 0,
        .ring_drops = 0,
        .stolen_voices = 0,
    }, true);
    begin();
    lap(.player);
    end_frame(.{ 0.1, 0.2, 0.3, 0.4 }, .{
        .mixed_ns = 5,
        .worst_block_ns = 5,
        .worst_gap_ns = 7,
        .xruns = 1,
        .short_writes = 0,
        .ring_drops = 0,
        .stolen_voices = 0,
    }, false);
    end_run();
    var buf: [max_line]u8 = undefined;
    const got = line(&buf);
    try std.testing.expect(std.mem.startsWith(u8, got, "perf frames=1 dropped=0 player="));
    inline for (std.enums.values(Part)) |part| {
        try std.testing.expect(std.mem.indexOf(u8, got, " " ++ @tagName(part) ++ "=") != null);
    }
    const counters = [_][]const u8{
        "cpu",           "audio_xruns", "audio_short_writes", "audio_ring_drops", "audio_stolen",
        "audio_gap_max", "minflt",      "nvcsw",              "nivcsw",           "unlapped",
    };
    for (counters) |name| {
        try std.testing.expect(std.mem.indexOf(u8, got, name) != null);
    }
    try std.testing.expect(std.mem.indexOf(u8, got, " gpu_light=0.3000/0.3000/") != null);
    try std.testing.expect(std.mem.indexOf(u8, got, " audio_xruns=2 ") != null);

    laps.recorded = record_frames;
    for (&laps.record) |*frame_ns| frame_ns.* = @splat(std.math.maxInt(u32));
    run = .{
        .xruns = std.math.maxInt(u64),
        .short_writes = std.math.maxInt(u64),
        .ring_drops = std.math.maxInt(u64),
        .stolen_voices = std.math.maxInt(u64),
        .worst_gap_ns = std.math.maxInt(u64),
        .usage = .{
            .minflt = std.math.maxInt(u64),
            .nvcsw = std.math.maxInt(u64),
            .nivcsw = std.math.maxInt(u64),
        },
        .lapped_ns = std.math.maxInt(u64),
    };
    laps.dropped = std.math.maxInt(u32) - record_frames;
    try std.testing.expect(std.mem.startsWith(u8, line(&buf), "perf frames="));
}

test "the player release keeps no record, and the dev guard is known at compile time" {
    try std.testing.expectEqual(0, @sizeOf(@FieldType(engine_perf.Laps(Part, 0), "record")));
    const guard = @typeInfo(@TypeOf(.{build_options.dev})).@"struct".field_attrs[0];
    try std.testing.expect(guard.@"comptime");
}
