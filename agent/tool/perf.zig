//! perf: builds both modes, runs the test/perf scenes offscreen, checks the per system ms

// a part fails above its limit: base * factor + floor, factors from run to run noise
// (kb/perf.txt: compare trees only interleaved, one run drifts +-25%)
const std = @import("std");
const shell = @import("shell.zig");

const usage =
    \\usage: zig run agent/tool/perf.zig -- check|bless|show [--mode fast|debug] [--runs N]
    \\  per mode (fast = ReleaseFast, debug) zig build install, then each test/perf/*.txt scene
    \\  through ctl --launch --offscreen (its `perf <frames>` line: avg/max ms per part,
    \\  src/game/system/lap.zig), the median of --runs runs (3), against test/perf/baseline.txt
    \\  (lines `<mode> <scene> part=ms ...`, the averages)
    \\  check: exit 1 on a regression; bless: rewrites the lines of the modes run; show: numbers
    \\
;

const scene_dir = "test/perf";
const baseline_path = "test/perf/baseline.txt";
const default_runs = 3;

// the pairs of the game's perf line no budget holds: the vsync wait and the frame count
const skipped = [_][]const u8{ "wait", "frames" };

/// one part's average ms (or gpu, cpu); the names come from the game's perf line
pub const Metric = struct { name: []const u8, ms: f32 };

const Mode = struct { name: []const u8, build: []const u8 };
const modes = [_]Mode{
    .{ .name = "fast", .build = "zig build install -Doptimize=ReleaseFast" },
    .{ .name = "debug", .build = "zig build install" },
};

pub const Limit = struct { factor: f32, floor_ms: f32 };

// the cpu sum is the steadiest number, a single part jitters more, the gpu clock most
// FIXME perf: the check is a smoke alarm, not a regression detector: fast field_noon cpu fails only
//   past 0.159 x 1.3 + 0.05 = 0.257 ms (+61 %), a part only past 1.6x + 0.03 ms (mobs 0.014 ->
//   0.052, 3.7x), gpu past 2x + 0.1 ms (2.8x); a doubled scene build or mob update passes green,
//   and an absolute baseline from another day (clock, heat, load) can trip it with no code change
//   fix: keep these limits as the 2x smoke alarm and say so in the usage text; regressions are
//   decided by the ab verb (measure below); normalize by a canary part (system/lap.zig Part):
//   compare ms / canary and print "machine drifted, rerun" instead of FAIL when the canary moved
//   past ~10 %; compare p99 as well once parse_pairs keeps it
//   gain: no false FAIL on a loaded or cold day; real regressions decided by an interval
const limits = [_]struct { name: []const u8, limit: Limit }{
    .{ .name = "cpu", .limit = .{ .factor = 1.3, .floor_ms = 0.05 } },
    .{ .name = "gpu", .limit = .{ .factor = 2.0, .floor_ms = 0.1 } },
};
const part_limit: Limit = .{ .factor = 1.6, .floor_ms = 0.03 };

pub fn limit_of(name: []const u8) Limit {
    for (limits) |entry| if (std.mem.eql(u8, entry.name, name)) return entry.limit;
    return part_limit;
}

/// the averages of `name=avg[/max] ...` pairs, the skipped ones left out
pub fn parse_pairs(gpa: std.mem.Allocator, text: []const u8) ![]Metric {
    var out: std.ArrayList(Metric) = .empty;
    var pairs = std.mem.tokenizeScalar(u8, text, ' ');
    while (pairs.next()) |pair| {
        const equals_at = std.mem.indexOfScalar(u8, pair, '=') orelse return error.NotAPair;
        const name = pair[0..equals_at];
        if (is_skipped(name)) continue;
        // FIXME perf: the max after the slash is dropped: nothing ever compares a tail (rules.txt:
        //   worst frame and p99 beside the median); keep min/p50/p99/max once the game prints them
        //   (engine/perf.zig Laps), and let `regressed` compare p99 with its own wider limit
        const slash = std.mem.indexOfScalar(u8, pair, '/') orelse pair.len;
        const ms = try std.fmt.parseFloat(f32, pair[equals_at + 1 .. slash]);
        try out.append(gpa, .{ .name = name, .ms = ms });
    }
    return out.items;
}

fn is_skipped(name: []const u8) bool {
    for (skipped) |skipped_name| if (std.mem.eql(u8, skipped_name, name)) return true;
    return false;
}

/// the metrics of a `perf ...` reply line; null for any other line
pub fn parse_line(gpa: std.mem.Allocator, line: []const u8) !?[]Metric {
    if (!std.mem.startsWith(u8, line, "perf ")) return null;
    return try parse_pairs(gpa, line["perf ".len..]);
}

/// each metric's median over runs of one binary (the same names in the same order)
pub fn median(gpa: std.mem.Allocator, runs: []const []const Metric) ![]Metric {
    const out = try gpa.dupe(Metric, runs[0]);
    for (out, 0..) |*metric, i| {
        var column: [16]f32 = undefined;
        for (runs, 0..) |one_run, k| {
            if (one_run.len != out.len) return error.RunsDiffer;
            if (!std.mem.eql(u8, one_run[i].name, metric.name)) return error.RunsDiffer;
            column[k] = one_run[i].ms;
        }
        metric.ms = shell.median(f32, column[0..runs.len]);
    }
    return out;
}

fn find(metrics: []const Metric, name: []const u8) ?f32 {
    for (metrics) |metric| if (std.mem.eql(u8, metric.name, name)) return metric.ms;
    return null;
}

/// prints a FAIL line per metric over its limit against the baseline, per metric only one
/// side has (a renamed or new part: perf bless); true when any did
pub fn regressed(
    out: *std.Io.Writer,
    label: []const u8,
    base: []const Metric,
    got: []const Metric,
) !bool {
    var failed = false;
    for (got) |fresh| {
        const base_entry = find(base, fresh.name) orelse {
            try out.print("FAIL {s} {s}: no baseline (perf bless)\n", .{ label, fresh.name });
            failed = true;
            continue;
        };
        const limit = limit_of(fresh.name);
        if (fresh.ms <= base_entry * limit.factor + limit.floor_ms) continue;
        try out.print("FAIL {s} {s}: {d:.3} ms over baseline {d:.3}\n", .{
            label, fresh.name, fresh.ms, base_entry,
        });
        failed = true;
    }
    for (base) |base_entry| if (find(got, base_entry.name) == null) {
        try out.print("FAIL {s} {s}: in the baseline, not measured (perf bless)\n", .{
            label, base_entry.name,
        });
        failed = true;
    };
    return failed;
}

pub fn format_metrics(writer: *std.Io.Writer, metrics: []const Metric) !void {
    for (metrics) |metric| try writer.print(" {s}={d:.3}", .{ metric.name, metric.ms });
}

const BaseLine = struct { mode: []const u8, scene: []const u8, metrics: []Metric };

/// `<mode> <scene> name=ms ...`
pub fn parse_baseline_line(gpa: std.mem.Allocator, line: []const u8) !?BaseLine {
    var words = std.mem.tokenizeScalar(u8, line, ' ');
    const mode = words.next() orelse return null;
    const scene = words.next() orelse return null;
    return .{ .mode = mode, .scene = scene, .metrics = try parse_pairs(gpa, words.rest()) };
}

// FIXME perf: the scenes assert nothing about the load they claim (16 mobs, 32 shots, 160
//   particles), and none covers the newest load: ebur's arrows and volley (shots pool), a fight
//   with many mobs and particles at once, rain, and silence after a loud sound (the echo tail into
//   denormals)
//   fix: print mobs_live, shots and particles in ctl's state line (dev/Control.zig state_line) and
//   add `expect` lines before `perf` in each scene; add combat_full, ebur_volley and sound_tail
//   scenes (plain loads, never stress: kb/perf.txt)
fn scenes(io: std.Io, gpa: std.mem.Allocator) ![]const []const u8 {
    var dir = try std.Io.Dir.cwd().openDir(io, scene_dir, .{ .iterate = true });
    defer dir.close(io);
    var names: std.ArrayList([]const u8) = .empty;
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| {
        if (entry.kind == .file and std.mem.endsWith(u8, entry.name, ".txt") and
            !std.mem.eql(u8, entry.name, "baseline.txt"))
            try names.append(gpa, try gpa.dupe(u8, entry.name[0 .. entry.name.len - ".txt".len]));
    }
    std.mem.sort([]const u8, names.items, {}, struct {
        fn less(_: void, a: []const u8, b: []const u8) bool {
            return std.mem.lessThan(u8, a, b);
        }
    }.less);
    return names.items;
}

const Verb = enum { check, bless, show };
const Options = struct { verb: Verb, only: ?[]const u8 = null, runs: usize = default_runs };
const max_runs = 15;

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.arena.allocator();
    const args = try init.minimal.args.toSlice(gpa);
    if (shell.asks_help(args)) return error.Help;
    const config = options(args) catch return error.Usage;
    var buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    const base_text = std.Io.Dir.cwd().readFileAlloc(io, baseline_path, gpa, .unlimited) catch "";
    const fresh = try measure(io, gpa, config, out);
    const failed = switch (config.verb) {
        .check => try check(gpa, out, base_text, fresh),
        .bless => blk: {
            try bless(io, gpa, base_text, fresh, config.only);
            try out.print("perf: baseline written\n", .{});
            break :blk false;
        },
        .show => false,
    };
    try out.print("perf: {s}\n", .{if (failed) "red" else "ok"});
    if (failed) return error.Failed;
}

fn options(args: []const [:0]const u8) !Options {
    if (args.len < 2) return error.Usage;
    var o: Options = .{ .verb = std.meta.stringToEnum(Verb, args[1]) orelse return error.Usage };
    var i: usize = 2;
    while (i + 1 < args.len) : (i += 2) {
        if (std.mem.eql(u8, args[i], "--mode")) {
            o.only = args[i + 1];
        } else if (std.mem.eql(u8, args[i], "--runs")) {
            o.runs = std.math.clamp(try std.fmt.parseInt(usize, args[i + 1], 10), 1, max_runs);
        } else return error.Usage;
    }
    if (i != args.len) return error.Usage;
    return o;
}

const Measured = struct { mode: []const u8, scene: []const u8, metrics: []Metric };

// builds each mode, runs each scene o.runs times on that binary, prints and returns the medians
// FIXME perf: runs are back to back per scene in a fixed order, the first scene (cyborg_dash) right
//   after the 20 s release build (kb/perf.txt: a run drifts +-25 % from the build's heat), so heat
//   and drift land on the same scene every time; 3 runs and a median give no interval (Georges
//   2007); there is no way to compare two trees at all (agent/scratch/ab.sh is broken: it calls
//   agent/tools/perf.zig, a fixed start-then-now order, 3 rounds, `: > $log` on each start)
//   fix: build first, idle 15 s, then 10-15 rounds over the scenes shuffled per round (std.Random),
//   round 0 thrown away; and a verb `perf ab <dirA> <dirB> [--rounds 15] [--scene x]`: build both
//   trees (each run cds into its tree, ctl.zig runs ./rpg), every round runs both in random order,
//   then per part the B/A ratio of each round's p50 and a bootstrap 95 % interval (2000 resamples
//   over rounds); `perf ab X X` with the tree built twice into two dirs is the A/A floor (two
//   binaries: layout noise, Mytkowicz 2009); delete ab.sh after
//   gain: a +9 % change (ab.log cyborg_dash scene 0.042 -> 0.046, 3/3 rounds) becomes decidable,
//   where the absolute check needs +60 %; ~14 min a mode for 4 scenes x 2 trees x 15 rounds
fn measure(io: std.Io, gpa: std.mem.Allocator, config: Options, out: *std.Io.Writer) ![]Measured {
    var fresh: std.ArrayList(Measured) = .empty;
    const names = try scenes(io, gpa);
    for (modes) |mode| {
        if (config.only) |only| if (!std.mem.eql(u8, only, mode.name)) continue;
        const built = try shell.run(io, gpa, mode.build);
        if (!built.ok) {
            try out.print("FAIL build {s}\n{s}\n", .{ mode.name, built.out });
            return error.Failed;
        }
        for (names) |scene| {
            var runs: [max_runs][]Metric = undefined;
            for (runs[0..config.runs]) |*one| one.* = try scene_run(io, gpa, mode.name, scene, out);
            const m: Measured = .{
                .mode = mode.name,
                .scene = scene,
                .metrics = try median(gpa, runs[0..config.runs]),
            };
            try out.print("{s} {s}", .{ m.mode, m.scene });
            try format_metrics(out, m.metrics);
            try out.writeAll("\n");
            try fresh.append(gpa, m);
        }
    }
    return fresh.items;
}

// one ctl run of a scene on the built ./rpg (--no-build: ctl's own build would put debug back)
fn scene_run(
    io: std.Io,
    gpa: std.mem.Allocator,
    mode: []const u8,
    scene: []const u8,
    out: *std.Io.Writer,
) ![]Metric {
    const cmd = try std.fmt.allocPrint(
        gpa,
        // FIXME perf: nothing pins the run: the main and mix threads migrate onto e cores (8-19,
        //   3.2 GHz vs 3.9-4.0 on p cores 0-7) and aslr shifts layout per run (kb/perf.txt method:
        //   taskset, setarch -R)
        //   fix: prefix the command with `setarch -R taskset -c 2,5` (two p cores: on one core the
        //   mix thread would preempt the sim and inflate parts); check the cores still are p cores
        //   on this machine (lscpu --extended) before hard coding them, or read them from an option
        //   gain: removes the e core outliers and per run layout drift; confirm with an A/A run
        "zig run agent/tool/ctl.zig -- --launch --offscreen --no-build @{s}/{s}.txt",
        .{ scene_dir, scene },
    );
    const result = try shell.run(io, gpa, cmd);
    var lines = std.mem.splitScalar(u8, result.out, '\n');
    while (lines.next()) |line| if (try parse_line(gpa, line)) |metrics| return metrics;
    try out.print("FAIL {s} {s}: no perf line\n{s}\n", .{ mode, scene, result.out });
    return error.Failed;
}

fn check(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    base_text: []const u8,
    fresh: []const Measured,
) !bool {
    var failed = false;
    for (fresh) |metric| {
        const label = try std.fmt.allocPrint(gpa, "{s} {s}", .{ metric.mode, metric.scene });
        var lines = std.mem.splitScalar(u8, base_text, '\n');
        const base = while (lines.next()) |line| {
            const baseline = try parse_baseline_line(gpa, line) orelse continue;
            const same_mode = std.mem.eql(u8, baseline.mode, metric.mode);
            if (same_mode and std.mem.eql(u8, baseline.scene, metric.scene)) break baseline;
        } else {
            try out.print("FAIL {s}: no baseline line (perf bless)\n", .{label});
            failed = true;
            continue;
        };
        failed = try regressed(out, label, base.metrics, metric.metrics) or failed;
    }
    return failed;
}

// the baseline with the lines of the modes run replaced by the fresh ones
fn bless(
    io: std.Io,
    gpa: std.mem.Allocator,
    base_text: []const u8,
    fresh: []const Measured,
    only: ?[]const u8,
) !void {
    var text: std.Io.Writer.Allocating = .init(gpa);
    var lines = std.mem.splitScalar(u8, base_text, '\n');
    while (lines.next()) |line| {
        const baseline = try parse_baseline_line(gpa, line) orelse continue;
        const ran = only == null or std.mem.eql(u8, only.?, baseline.mode);
        if (!ran) try text.writer.print("{s}\n", .{line});
    }
    for (fresh) |metric| {
        try text.writer.print("{s} {s}", .{ metric.mode, metric.scene });
        try format_metrics(&text.writer, metric.metrics);
        try text.writer.writeAll("\n");
    }
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = baseline_path, .data = text.written() });
}

test "a perf reply line parses to the averages, skipped pairs out, any other line is null" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const line = "perf player=0.009/0.012 mobs=0.016/0.020 wait=16.245/16.373 gpu=0.120 " ++
        "cpu=0.415 frames=300";
    const got = (try parse_line(gpa, line)).?;
    try std.testing.expectEqual(4, got.len);
    try std.testing.expectEqualStrings("mobs", got[1].name);
    try std.testing.expectEqual(@as(f32, 0.016), got[1].ms);
    try std.testing.expectEqual(@as(f32, 0.415), find(got, "cpu").?);
    try std.testing.expect(try parse_line(gpa, "tick=3 hour=12") == null);
}

test "the median of runs drops the outlier, a regression needs factor and floor" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const steady = try parse_pairs(gpa, "player=0.1 cpu=0.40");
    const steady_again = try parse_pairs(gpa, "player=0.1 cpu=0.42");
    const outlier = try parse_pairs(gpa, "player=9 cpu=7");
    const middle = try median(gpa, &.{ steady, outlier, steady_again });
    try std.testing.expectEqual(@as(f32, 0.42), find(middle, "cpu").?);
    const other = try parse_pairs(gpa, "x=1 cpu=1");
    try std.testing.expectError(error.RunsDiffer, median(gpa, &.{ steady, other }));

    var sink: std.Io.Writer.Discarding = .init(&.{});
    const base = try parse_pairs(gpa, "player=0.02 cpu=0.42");
    try std.testing.expect(!try regressed(&sink.writer, "x", base, base));
    const cpu_over = try parse_pairs(gpa, "player=0.02 cpu=0.612");
    try std.testing.expect(try regressed(&sink.writer, "x", base, cpu_over));
    const part_under = try parse_pairs(gpa, "player=0.05 cpu=0.42");
    try std.testing.expect(!try regressed(&sink.writer, "x", base, part_under));
    const part_over = try parse_pairs(gpa, "player=0.08 cpu=0.42");
    try std.testing.expect(try regressed(&sink.writer, "x", base, part_over));
    const renamed = try parse_pairs(gpa, "players=0.02 cpu=0.42");
    try std.testing.expect(try regressed(&sink.writer, "x", base, renamed));
}

test "a baseline line parses back from its own format" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var buf: [512]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try w.writeAll("fast field_noon");
    try format_metrics(&w, try parse_pairs(gpa, "player=0.5 mobs=0.25"));
    const got = (try parse_baseline_line(gpa, w.buffered())).?;
    try std.testing.expectEqualStrings("fast", got.mode);
    try std.testing.expectEqualStrings("field_noon", got.scene);
    try std.testing.expectEqual(@as(f32, 0.25), find(got.metrics, "mobs").?);
}
