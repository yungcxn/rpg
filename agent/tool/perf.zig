//! perf: builds, runs the test/perf scenes offscreen in shuffled rounds, checks or compares trees

const std = @import("std");
const shell = @import("shell.zig");
const perf_line = @import("perf/line.zig");
const perf_bootstrap = @import("perf/bootstrap.zig");

const usage =
    \\usage: zig run agent/tool/perf.zig -- check|bless|show [options]
    \\       zig run agent/tool/perf.zig -- ab <dirA> <dirB> [options]
    \\  per mode (fast = ReleaseFast, debug; ab fast alone unless --mode) zig build install in
    \\  each tree, 15 s idle, then rounds: round 0 warms up and is thrown away, each round runs
    \\  every test/perf/*.txt scene once in a shuffled order (ab: both trees a scene, in random
    \\  order) by `env RPG_NO_VALIDATION=1 setarch -R taskset -c <cores> zig run
    \\  agent/tool/ctl.zig -- --launch --offscreen --no-build @<scene>` (no vulkan validation
    \\  layer in debug); a scene's numbers are its run's last perf reply line,
    \\  its `expect` lines assert the load it claims (one failing fails the run)
    \\  the line: frames= dropped=, per part min/p50/mean/p99/max ms (player .. gpu_light, cpu),
    \\  ins_player .. ins_overlay in thousands of user mode instructions (only while
    \\  kernel.perf_event_paranoid <= 2: ab judges them, check skips them), then counts and ms
    \\  alone (audio_xruns= .. unlapped=); any later key parses too
    \\  check: a 2x smoke alarm against test/perf/baseline.txt, not a regression detector (ab
    \\    decides those): per part the median over rounds of p50 and of p99 (a wider limit)
    \\    against base x factor + floor, cpu side parts divided by the canary's drift; a canary
    \\    p50 off the baseline's by over 10 % prints `machine drifted, rerun` instead of FAIL
    \\  bless: rewrites the baseline lines of the scenes run, `<mode> <scene> key=value ...` in
    \\    the line's own grammar, each number the median over the kept rounds, 4 decimals
    \\  show: those lines, nothing written
    \\  ab: per scene and part B/A of each round's p50, the geometric mean and a bootstrap 95 %
    \\    interval (2000 resamples over rounds); slower or faster only when it leaves 1. Both
    \\    trees print the per frame line; the scenes come from the current directory. A base
    \\    tree: mkdir -p agent/scratch/ab/base && git archive HEAD | tar -x -C
    \\    agent/scratch/ab/base (never a git worktree); the A/A noise floor: one tree extracted
    \\    into two dirs, perf ab on both (two binaries: layout alone moves timings)
    \\  every verb fails on audio_xruns > 0, an audio_block max past 2 ms (a quarter of the 8 ms
    \\  block) or fewer than 200 frames; minflt > 0 and dropped > 0 print as findings
    \\  --mode fast|debug   --scene <name>   --rounds N (10, ab 15; 1 to 30)
    \\  --cores <list> (2,5: two p cores, lscpu --extended)   --seed N (printed; repeats an order)
    \\
;

const scene_dir = "test/perf";
const baseline_path = "test/perf/baseline.txt";
const max_rounds = 30;
const default_rounds = 10;
const ab_rounds = 15;
// p cores 0-7 own an l2 each (lscpu --extended; e cores 8-19 share one by four), 2 and 5 clock
// highest; two of them: on one core the mix thread would preempt the sim and inflate parts
const default_cores = "2,5";
// the build's heat and load fade before the first round (kb/perf.txt: a run drifts +-25 %)
const idle_s = 15;
// the canary's p50 moved this far from the baseline's: the machine changed, not the code
const drift_limit = 0.10;
// a mix block is 8 ms (256 frames at 32 khz): past a quarter of it the deadline is at risk
const audio_block_limit_ms = 2.0;
// under this a part's p99 is its max
const min_frames = 200;

const Mode = struct { name: []const u8, build: []const []const u8 };
const modes = [_]Mode{
    .{ .name = "fast", .build = &.{ "zig", "build", "install", "-Doptimize=ReleaseFast" } },
    .{ .name = "debug", .build = &.{ "zig", "build", "install" } },
};

const Limit = struct { factor: f64, floor_ms: f64 };
const Limits = struct { p50: Limit, p99: Limit };
// the cpu sum is the steadiest number, a single part jitters more, the gpu clock most; a p99 is
// three frames of a run, so its limit is wider
const cpu_limits: Limits = .{
    .p50 = .{ .factor = 1.3, .floor_ms = 0.05 },
    .p99 = .{ .factor = 2.0, .floor_ms = 0.1 },
};
const gpu_limits: Limits = .{
    .p50 = .{ .factor = 2.0, .floor_ms = 0.1 },
    .p99 = .{ .factor = 3.0, .floor_ms = 0.2 },
};
const part_limits: Limits = .{
    .p50 = .{ .factor = 1.6, .floor_ms = 0.03 },
    .p99 = .{ .factor = 2.5, .floor_ms = 0.1 },
};
const gpu_prefix = "gpu_";
// counted only where the kernel opens the counter
const instructions_prefix = "ins_";
// wait is the pace, vsync and fence, not cost; the canary is the yardstick itself
const unchecked = [_][]const u8{ "wait", "canary" };

fn limits_of(name: []const u8) Limits {
    if (std.mem.eql(u8, name, "cpu")) return cpu_limits;
    if (std.mem.startsWith(u8, name, gpu_prefix)) return gpu_limits;
    return part_limits;
}

fn is_unchecked(name: []const u8) bool {
    if (std.mem.startsWith(u8, name, instructions_prefix)) return true;
    for (unchecked) |skipped| if (std.mem.eql(u8, skipped, name)) return true;
    return false;
}

// a key past its bound in any kept round: an audible fault fails, a finding is printed
const Alarm = struct { key: []const u8, above: f64, fails: bool };
const alarms = [_]Alarm{
    .{ .key = "audio_xruns", .above = 0, .fails = true },
    .{ .key = "audio_block", .above = audio_block_limit_ms, .fails = true },
    .{ .key = "minflt", .above = 0, .fails = false },
    .{ .key = "dropped", .above = 0, .fails = false },
};

const Verb = enum { check, bless, show, ab };
const Options = struct {
    verb: Verb,
    trees: []const []const u8 = &.{"."},
    mode: ?[]const u8 = null,
    scene: ?[]const u8 = null,
    rounds: u8,
    cores: []const u8 = default_cores,
    seed: ?u64 = null,
};

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

const Verdict = enum { ok, drifted, red };

fn worse(a: Verdict, b: Verdict) Verdict {
    return @fromBackingInt(@intCast(@max(@backingInt(a), @backingInt(b))));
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

    const names = try scenes(io, gpa, config.scene) orelse {
        try out.print("perf: no scene {s} in {s}\n", .{ config.scene.?, scene_dir });
        return error.Failed;
    };
    const here = try std.process.currentPathAlloc(io, gpa);
    const paths = try gpa.alloc([]const u8, names.len);
    for (paths, names) |*path, name| {
        path.* = try std.fmt.allocPrint(gpa, "{s}/{s}/{s}.txt", .{ here, scene_dir, name });
    }
    const seed = config.seed orelse blk: {
        var bytes: [8]u8 = undefined;
        io.random(&bytes);
        break :blk std.mem.readInt(u64, &bytes, .little);
    };
    try out.print("perf: seed {d} (--seed {d} repeats this order)\n", .{ seed, seed });
    var prng: std.Random.DefaultPrng = .init(seed);
    const random = prng.random();

    var fresh: std.ArrayList(Measured) = .empty;
    var verdict: Verdict = .ok;
    for (modes) |mode| {
        if (!runs_mode(config, mode)) continue;
        for (config.trees) |tree| try build(io, gpa, tree, mode, out);
        try out.print("perf: {s} built, {d} s idle\n", .{ mode.name, idle_s });
        try out.flush();
        try io.sleep(.fromSeconds(idle_s), .awake);
        const plan: Plan = .{
            .mode = mode.name,
            .trees = config.trees,
            .scenes = names,
            .paths = paths,
            .rounds = config.rounds,
            .cores = config.cores,
        };
        const kept = try play(io, gpa, plan, random, out);
        for (0..plan.trees.len) |tree| for (0..names.len) |scene| {
            const label = try plan.label(gpa, tree, scene);
            const rounds = kept[plan.slot(tree, scene)].items;
            if (try sound_alarms(out, label, rounds)) verdict = .red;
        };
        if (config.verb == .ab) {
            try ab_report(gpa, random, out, plan, kept);
            continue;
        }
        for (names, 0..) |name, scene| {
            const measured: Measured = .{
                .mode = mode.name,
                .scene = name,
                .metrics = try perf_line.median(gpa, kept[plan.slot(0, scene)].items),
            };
            try out.print("{s} {s}", .{ measured.mode, measured.scene });
            try perf_line.format(out, measured.metrics);
            try out.writeAll("\n");
            try fresh.append(gpa, measured);
        }
    }

    const base_text = std.Io.Dir.cwd().readFileAlloc(io, baseline_path, gpa, .unlimited) catch "";
    switch (config.verb) {
        .check => verdict = worse(verdict, try check(gpa, out, base_text, fresh.items)),
        .bless => {
            try bless(io, gpa, base_text, fresh.items);
            try out.print("perf: baseline written\n", .{});
        },
        .show, .ab => {},
    }
    try out.print("perf: {s}\n", .{switch (verdict) {
        .ok => "ok",
        .drifted => "machine drifted, rerun",
        .red => "red",
    }});
    if (verdict != .ok) return error.Failed;
}

fn options(args: []const []const u8) !Options {
    if (args.len < 2) return error.Usage;
    const verb = std.meta.stringToEnum(Verb, args[1]) orelse return error.Usage;
    var o: Options = .{ .verb = verb, .rounds = if (verb == .ab) ab_rounds else default_rounds };
    var i: usize = 2;
    if (verb == .ab) {
        if (args.len < 4) return error.Usage;
        o.trees = args[2..4];
        i = 4;
    }
    while (i < args.len) : (i += 2) {
        if (i + 1 == args.len) return error.Usage;
        const flag = args[i];
        const value = args[i + 1];
        if (std.mem.eql(u8, flag, "--mode")) {
            for (modes) |mode| {
                if (std.mem.eql(u8, mode.name, value)) break;
            } else return error.Usage;
            o.mode = value;
        } else if (std.mem.eql(u8, flag, "--scene")) {
            o.scene = value;
        } else if (std.mem.eql(u8, flag, "--rounds")) {
            o.rounds = try std.fmt.parseInt(u8, value, 10);
            if (o.rounds == 0 or o.rounds > max_rounds) return error.Usage;
        } else if (std.mem.eql(u8, flag, "--cores")) {
            const cpu_list = value.len > 0 and
                std.mem.indexOfNone(u8, value, "0123456789,-") == null;
            if (!cpu_list) return error.Usage;
            o.cores = value;
        } else if (std.mem.eql(u8, flag, "--seed")) {
            o.seed = try std.fmt.parseInt(u64, value, 10);
        } else return error.Usage;
    }
    return o;
}

// ab measures what the player runs unless asked: two trees in two modes would double the hour
fn runs_mode(config: Options, mode: Mode) bool {
    if (config.mode) |only| return std.mem.eql(u8, only, mode.name);
    return config.verb != .ab or std.mem.eql(u8, mode.name, modes[0].name);
}

// the scene names in test/perf in name order, only `only` when given; null when it is none
fn scenes(io: std.Io, gpa: std.mem.Allocator, only: ?[]const u8) !?[]const []const u8 {
    var dir = try std.Io.Dir.cwd().openDir(io, scene_dir, .{ .iterate = true });
    defer dir.close(io);
    var names: std.ArrayList([]const u8) = .empty;
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| {
        const scene_file = entry.kind == .file and std.mem.endsWith(u8, entry.name, ".txt") and
            !std.mem.eql(u8, entry.name, std.fs.path.basename(baseline_path));
        if (!scene_file) continue;
        const name = entry.name[0 .. entry.name.len - ".txt".len];
        if (only) |wanted| if (!std.mem.eql(u8, wanted, name)) continue;
        try names.append(gpa, try gpa.dupe(u8, name));
    }
    if (names.items.len == 0) return null;
    std.mem.sort([]const u8, names.items, {}, struct {
        fn less(_: void, a: []const u8, b: []const u8) bool {
            return std.mem.lessThan(u8, a, b);
        }
    }.less);
    return names.items;
}

fn run_in(
    io: std.Io,
    gpa: std.mem.Allocator,
    tree: []const u8,
    argv: []const []const u8,
) !shell.Ran {
    const result = try std.process.run(gpa, io, .{ .argv = argv, .cwd = .{ .path = tree } });
    const ok = result.term == .exited and result.term.exited == 0;
    return .{ .ok = ok, .out = try std.mem.concat(gpa, u8, &.{ result.stdout, result.stderr }) };
}

fn build(
    io: std.Io,
    gpa: std.mem.Allocator,
    tree: []const u8,
    mode: Mode,
    out: *std.Io.Writer,
) !void {
    try out.print("perf: build {s} in {s}\n", .{ mode.name, tree });
    try out.flush();
    const built = try run_in(io, gpa, tree, mode.build);
    if (built.ok) return;
    const tail = shell.tail(built.out, 30);
    try out.print("FAIL build {s} in {s}\n{s}\n", .{ mode.name, tree, tail });
    return error.Failed;
}

const Plan = struct {
    mode: []const u8,
    trees: []const []const u8,
    scenes: []const []const u8,
    // absolute: every tree plays the current directory's scene file
    paths: []const []const u8,
    rounds: u8,
    cores: []const u8,

    fn slot(plan: Plan, tree: usize, scene: usize) usize {
        return tree * plan.scenes.len + scene;
    }

    fn label(plan: Plan, gpa: std.mem.Allocator, tree: usize, scene: usize) ![]const u8 {
        if (plan.trees.len == 1) return std.fmt.allocPrint(gpa, "{s} {s}", .{
            plan.mode, plan.scenes[scene],
        });
        return std.fmt.allocPrint(gpa, "{s} {s} {s}", .{
            plan.mode, plan.scenes[scene], plan.trees[tree],
        });
    }
};

const Run = struct { round: u8, scene: u16, tree: u8 };

// round 0 then plan.rounds more: per round every scene in a shuffled order, per scene every tree
// in a random order (Bulej 2020: interleaved, random order)
fn schedule(gpa: std.mem.Allocator, random: std.Random, plan: Plan) ![]Run {
    var runs: std.ArrayList(Run) = .empty;
    const order = try gpa.alloc(u16, plan.scenes.len);
    for (order, 0..) |*scene, i| scene.* = @intCast(i);
    const tree_count: u8 = @intCast(plan.trees.len);
    for (0..@as(usize, plan.rounds) + 1) |round| {
        random.shuffle(u16, order);
        for (order) |scene| {
            const reversed = random.boolean();
            for (0..tree_count) |k| {
                const tree: u8 = @intCast(if (reversed) tree_count - 1 - k else k);
                try runs.append(gpa, .{ .round = @intCast(round), .scene = scene, .tree = tree });
            }
        }
    }
    return runs.items;
}

// per tree and scene (Plan.slot) the metrics of every round after round 0
fn play(
    io: std.Io,
    gpa: std.mem.Allocator,
    plan: Plan,
    random: std.Random,
    out: *std.Io.Writer,
) ![]std.ArrayList([]perf_line.Metric) {
    const slots = plan.trees.len * plan.scenes.len;
    const kept = try gpa.alloc(std.ArrayList([]perf_line.Metric), slots);
    @memset(kept, .empty);
    const runs = try schedule(gpa, random, plan);
    for (runs, 0..) |one, i| {
        const label = try plan.label(gpa, one.tree, one.scene);
        const argv = try scene_argv(gpa, plan.cores, plan.paths[one.scene]);
        const metrics = try scene_run(io, gpa, plan.trees[one.tree], argv, label, out);
        if (one.round > 0) try kept[plan.slot(one.tree, one.scene)].append(gpa, metrics);
        const round_done = i + 1 == runs.len or runs[i + 1].round != one.round;
        if (!round_done) continue;
        const thrown = if (one.round == 0) " (warm up, thrown away)" else "";
        try out.print("perf: {s} round {d} of {d} done{s}\n", .{
            plan.mode, one.round, plan.rounds, thrown,
        });
        try out.flush();
    }
    return kept;
}

// pinned to p cores, aslr off, no validation layer (kb/perf.txt method); env, taskset and the
// personality pass to ./rpg
fn scene_argv(
    gpa: std.mem.Allocator,
    cores: []const u8,
    scene_path: []const u8,
) ![]const []const u8 {
    const script = try std.fmt.allocPrint(gpa, "@{s}", .{scene_path});
    return gpa.dupe([]const u8, &.{
        "env",         "RPG_NO_VALIDATION=1",
        "setarch",     "-R",
        "taskset",     "-c",
        cores,         "zig",
        "run",         "agent/tool/ctl.zig",
        "--",          "--launch",
        "--offscreen", "--no-build",
        script,
    });
}

// one ctl run of a scene on the tree's built ./rpg (--no-build: ctl's own build would put debug
// back): its last perf line; any failed expect, missing line or short window fails
fn scene_run(
    io: std.Io,
    gpa: std.mem.Allocator,
    tree: []const u8,
    argv: []const []const u8,
    label: []const u8,
    out: *std.Io.Writer,
) ![]perf_line.Metric {
    const result = try run_in(io, gpa, tree, argv);
    if (!result.ok) {
        try out.print("FAIL {s}: the ctl run failed\n", .{label});
        try failed_lines(out, result.out);
        return error.Failed;
    }
    const metrics = perf_line.last(gpa, result.out) catch |err| {
        try out.print("FAIL {s}: perf line unreadable ({s}): a game before per frame stats?\n", .{
            label, @errorName(err),
        });
        return error.Failed;
    } orelse {
        try out.print("FAIL {s}: no perf line\n{s}\n", .{ label, shell.tail(result.out, 10) });
        return error.Failed;
    };
    const frames = if (perf_line.find(metrics, "frames")) |value| perf_line.worst(value) else 0;
    if (frames < min_frames) {
        try out.print("FAIL {s}: frames={d} under {d}: the window is too short for a p99\n", .{
            label, frames, min_frames,
        });
        return error.Failed;
    }
    return metrics;
}

// the fail and err replies with their commands, and ctl's live: line
fn failed_lines(out: *std.Io.Writer, text: []const u8) !void {
    var command: []const u8 = "";
    var shown: usize = 0;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        const refused = std.mem.startsWith(u8, line, "fail") or std.mem.startsWith(u8, line, "err");
        const live = std.mem.startsWith(u8, line, "live:");
        if (refused) try out.print("  {s}: {s}\n", .{ command, line });
        if (live) try out.print("  {s}\n", .{line});
        if (refused or live) shown += 1;
        if (std.mem.startsWith(u8, line, "> ")) command = line[2..];
    }
    if (shown == 0) try out.print("{s}\n", .{shell.tail(text, 10)});
}

// prints a line per alarm key past its bound in any round; true when one that fails did
fn sound_alarms(
    out: *std.Io.Writer,
    label: []const u8,
    rounds: []const []const perf_line.Metric,
) !bool {
    var failed = false;
    for (alarms) |alarm| {
        var worst: f64 = 0;
        var hits: usize = 0;
        for (rounds) |metrics| {
            const value = perf_line.worst(perf_line.find(metrics, alarm.key) orelse continue);
            if (value <= alarm.above) continue;
            hits += 1;
            worst = @max(worst, value);
        }
        if (hits == 0) continue;
        const kind = if (alarm.fails) "FAIL" else "finding";
        try out.print("{s} {s}: {s} up to {d:.4}, past {d} in {d} of {d} rounds\n", .{
            kind, label, alarm.key, worst, alarm.above, hits, rounds.len,
        });
        failed = failed or alarm.fails;
    }
    return failed;
}

// a scene's numbers in a mode: the medians of a run, or a baseline line
const Measured = struct { mode: []const u8, scene: []const u8, metrics: []perf_line.Metric };

/// `<mode> <scene> key=value ...`; null for a blank or `#` line
fn parse_baseline_line(gpa: std.mem.Allocator, line: []const u8) !?Measured {
    if (std.mem.startsWith(u8, line, "#")) return null;
    var words = std.mem.tokenizeScalar(u8, line, ' ');
    const mode = words.next() orelse return null;
    const scene = words.next() orelse return null;
    const metrics = try perf_line.parse_pairs(gpa, words.rest());
    return .{ .mode = mode, .scene = scene, .metrics = metrics };
}

fn check(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    base_text: []const u8,
    fresh: []const Measured,
) !Verdict {
    var verdict: Verdict = .ok;
    for (fresh) |measured| {
        const label = try std.fmt.allocPrint(gpa, "{s} {s}", .{ measured.mode, measured.scene });
        var lines = std.mem.splitScalar(u8, base_text, '\n');
        const base = while (lines.next()) |line| {
            const baseline = try parse_baseline_line(gpa, line) orelse continue;
            const same_mode = std.mem.eql(u8, baseline.mode, measured.mode);
            if (same_mode and std.mem.eql(u8, baseline.scene, measured.scene)) break baseline;
        } else {
            try out.print("FAIL {s}: no baseline line (perf bless)\n", .{label});
            verdict = .red;
            continue;
        };
        verdict = worse(verdict, try compare(out, label, base.metrics, measured.metrics));
    }
    return verdict;
}

/// a part's p50 and p99 against the baseline's, the cpu side divided by the canary's drift; a
/// canary moved past drift_limit leaves the parts unjudged
fn compare(
    out: *std.Io.Writer,
    label: []const u8,
    base: []const perf_line.Metric,
    got: []const perf_line.Metric,
) !Verdict {
    const base_canary = perf_line.five(base, "canary");
    const got_canary = perf_line.five(got, "canary");
    const drift: f64 = if (base_canary != null and got_canary != null)
        got_canary.?.p50 / base_canary.?.p50
    else
        1;
    if (@abs(drift - 1) > drift_limit) {
        try out.print("DRIFT {s}: canary p50 {d:.4} -> {d:.4} ms: the machine drifted, rerun\n", .{
            label, base_canary.?.p50, got_canary.?.p50,
        });
        return .drifted;
    }
    if (got_canary == null) try out.print("note {s}: no canary, nothing scaled\n", .{label});

    var verdict: Verdict = .ok;
    for (got) |metric| {
        const stats = switch (metric.value) {
            .five => |stats| stats,
            .one => continue,
        };
        if (is_unchecked(metric.name)) continue;
        const base_stats = perf_line.five(base, metric.name) orelse {
            try out.print("FAIL {s} {s}: no baseline (perf bless)\n", .{ label, metric.name });
            verdict = .red;
            continue;
        };
        const scale = if (std.mem.startsWith(u8, metric.name, gpu_prefix)) 1 else drift;
        const limits = limits_of(metric.name);
        const Judged = struct { stat: []const u8, base: f64, got: f64, limit: Limit };
        const pairs = [_]Judged{
            .{ .stat = "p50", .base = base_stats.p50, .got = stats.p50, .limit = limits.p50 },
            .{ .stat = "p99", .base = base_stats.p99, .got = stats.p99, .limit = limits.p99 },
        };
        for (pairs) |pair| {
            const bound = pair.base * pair.limit.factor + pair.limit.floor_ms;
            const scaled = pair.got / scale;
            if (scaled <= bound) continue;
            try out.print("FAIL {s} {s} {s}: {d:.4} ms over {d:.4} (baseline {d:.4})\n", .{
                label, metric.name, pair.stat, scaled, bound, pair.base,
            });
            verdict = .red;
        }
    }
    for (base) |metric| {
        const measured = perf_line.find(got, metric.name) != null;
        if (metric.value != .five or measured or is_unchecked(metric.name)) continue;
        try out.print("FAIL {s} {s}: in the baseline, not measured (perf bless)\n", .{
            label, metric.name,
        });
        verdict = .red;
    }
    return verdict;
}

// the baseline with the lines of the scenes run replaced by the fresh ones, its `#` lines kept
fn bless(io: std.Io, gpa: std.mem.Allocator, base_text: []const u8, fresh: []const Measured) !void {
    const text = try blessed(gpa, base_text, fresh);
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = baseline_path, .data = text });
}

fn blessed(gpa: std.mem.Allocator, base_text: []const u8, fresh: []const Measured) ![]const u8 {
    var text: std.Io.Writer.Allocating = .init(gpa);
    var lines = std.mem.splitScalar(u8, base_text, '\n');
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, "#")) {
            try text.writer.print("{s}\n", .{line});
            continue;
        }
        const baseline = try parse_baseline_line(gpa, line) orelse continue;
        const replaced = for (fresh) |measured| {
            const same_mode = std.mem.eql(u8, measured.mode, baseline.mode);
            if (same_mode and std.mem.eql(u8, measured.scene, baseline.scene)) break true;
        } else false;
        if (!replaced) try text.writer.print("{s}\n", .{line});
    }
    for (fresh) |measured| {
        try text.writer.print("{s} {s}", .{ measured.mode, measured.scene });
        try perf_line.format(&text.writer, measured.metrics);
        try text.writer.writeAll("\n");
    }
    return text.written();
}

// per scene and part: B/A of each round's p50, its geometric mean and bootstrap interval
fn ab_report(
    gpa: std.mem.Allocator,
    random: std.Random,
    out: *std.Io.Writer,
    plan: Plan,
    kept: []const std.ArrayList([]perf_line.Metric),
) !void {
    try out.print("ab {s}: A {s}, B {s}; B/A of each round's p50, {d} rounds, 95 % interval\n", .{
        plan.mode, plan.trees[0], plan.trees[1], plan.rounds,
    });
    for (plan.scenes, 0..) |scene, index| {
        const a = kept[plan.slot(0, index)].items;
        const b = kept[plan.slot(1, index)].items;
        for (a[0]) |metric| {
            if (metric.value != .five or std.mem.eql(u8, metric.name, "wait")) continue;
            const ratios = try p50_ratios(gpa, a, b, metric.name) orelse {
                try out.print("ab {s} {s} {s}: a p50 of 0, no ratio\n", .{
                    plan.mode, scene, metric.name,
                });
                continue;
            };
            const interval = try perf_bootstrap.ratio(gpa, random, ratios);
            const a_p50 = try p50_median(gpa, a, metric.name);
            const b_p50 = try p50_median(gpa, b, metric.name);
            const counted = std.mem.startsWith(u8, metric.name, instructions_prefix);
            const unit = if (counted) "k ins" else "ms";
            const ab_format = "ab {s} {s} {s}: {d:.4} -> {d:.4} {s}, B/A {d:.3} " ++
                "[{d:.3}, {d:.3}] {s}\n";
            try out.print(ab_format, .{
                plan.mode,    scene,        metric.name,   a_p50,            b_p50, unit,
                interval.mid, interval.low, interval.high, change(interval),
            });
        }
    }
}

// B/A of each round's p50; null when a round's p50 is 0 on either side (overlay off)
fn p50_ratios(
    gpa: std.mem.Allocator,
    a: []const []const perf_line.Metric,
    b: []const []const perf_line.Metric,
    name: []const u8,
) !?[]f64 {
    const ratios = try gpa.alloc(f64, a.len);
    for (ratios, a, b) |*ratio, a_round, b_round| {
        const a_stats = perf_line.five(a_round, name) orelse return error.PartMissing;
        const b_stats = perf_line.five(b_round, name) orelse return error.PartMissing;
        if (a_stats.p50 <= 0 or b_stats.p50 <= 0) return null;
        ratio.* = b_stats.p50 / a_stats.p50;
    }
    return ratios;
}

// slower or faster only when the whole interval is on one side of 1
fn change(interval: perf_bootstrap.Interval) []const u8 {
    if (interval.low > 1) return "slower";
    if (interval.high < 1) return "faster";
    return "same";
}

fn p50_median(
    gpa: std.mem.Allocator,
    rounds: []const []const perf_line.Metric,
    name: []const u8,
) !f64 {
    const column = try gpa.alloc(f64, rounds.len);
    for (column, rounds) |*cell, metrics| cell.* = perf_line.five(metrics, name).?.p50;
    return shell.median(f64, column);
}

test {
    std.testing.refAllDecls(@This());
    _ = perf_line;
    _ = perf_bootstrap;
}

const t = std.testing;

test "options: verbs, ab's two trees, defaults, bad values are usage errors" {
    const check_options = try options(&.{ "perf", "check" });
    try t.expectEqual(Verb.check, check_options.verb);
    try t.expectEqual(@as(u8, default_rounds), check_options.rounds);
    try t.expectEqualStrings(default_cores, check_options.cores);
    try t.expectEqual(1, check_options.trees.len);

    const ab = try options(&.{ "perf", "ab", "base", ".", "--scene", "field_noon", "--seed", "9" });
    try t.expectEqual(@as(u8, ab_rounds), ab.rounds);
    try t.expectEqualStrings("base", ab.trees[0]);
    try t.expectEqualStrings(".", ab.trees[1]);
    try t.expectEqualStrings("field_noon", ab.scene.?);
    try t.expectEqual(@as(?u64, 9), ab.seed);
    try t.expect(runs_mode(ab, modes[0]) and !runs_mode(ab, modes[1]));
    try t.expect(runs_mode(check_options, modes[0]) and runs_mode(check_options, modes[1]));

    const pinned = try options(&.{ "perf", "show", "--cores", "0-3,6", "--mode", "debug" });
    try t.expectEqualStrings("0-3,6", pinned.cores);
    try t.expect(!runs_mode(pinned, modes[0]) and runs_mode(pinned, modes[1]));

    const bad = [_][]const []const u8{
        &.{"perf"},
        &.{ "perf", "measure" },
        &.{ "perf", "ab", "base" },
        &.{ "perf", "check", "--mode", "safe" },
        &.{ "perf", "check", "--rounds", "0" },
        &.{ "perf", "check", "--rounds", "31" },
        &.{ "perf", "check", "--cores", "2;rm" },
        &.{ "perf", "check", "--cores", "" },
        &.{ "perf", "check", "--runs", "3" },
        &.{ "perf", "check", "--scene" },
    };
    for (bad) |args| if (options(args)) |_| return error.Accepted else |_| {};
}

test "a scene runs pinned through ctl on the tree's own build, the scene path absolute" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const argv = try scene_argv(arena.allocator(), "2,5", "/repo/test/perf/field_noon.txt");
    const line = try std.mem.join(arena.allocator(), " ", argv);
    try t.expectEqualStrings("env RPG_NO_VALIDATION=1 setarch -R taskset -c 2,5 zig run " ++
        "agent/tool/ctl.zig -- --launch " ++
        "--offscreen --no-build @/repo/test/perf/field_noon.txt", line);
}

fn test_plan(trees: []const []const u8, rounds: u8) Plan {
    return .{
        .mode = "fast",
        .trees = trees,
        .scenes = &.{ "a", "b", "c", "d", "e" },
        .paths = &.{},
        .rounds = rounds,
        .cores = default_cores,
    };
}

test "the schedule: round 0 and the rest, each with every scene and tree once, one seed one order" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const plan = test_plan(&.{ "base", "." }, 12);
    var prng: std.Random.DefaultPrng = .init(42);
    const runs = try schedule(gpa, prng.random(), plan);
    try t.expectEqual((12 + 1) * 5 * 2, runs.len);

    var a_first: usize = 0;
    var first_scenes: std.StaticBitSet(5) = .empty;
    for (0..13) |round| {
        var seen: std.StaticBitSet(10) = .empty;
        const one_round = runs[round * 10 ..][0..10];
        for (one_round) |one| {
            try t.expectEqual(round, one.round);
            seen.set(plan.slot(one.tree, one.scene));
        }
        try t.expectEqual(10, seen.count());
        for (0..5) |pair| a_first += @intFromBool(one_round[pair * 2].tree == 0);
        first_scenes.set(one_round[0].scene);
    }
    try t.expect(a_first > 13 and a_first < 52);
    try t.expect(first_scenes.count() > 1);

    var again: std.Random.DefaultPrng = .init(42);
    try t.expectEqualSlices(Run, runs, try schedule(gpa, again.random(), plan));
    var other: std.Random.DefaultPrng = .init(43);
    try t.expect(!std.mem.eql(u8, std.mem.sliceAsBytes(runs), std.mem.sliceAsBytes(
        try schedule(gpa, other.random(), plan),
    )));
}

const base_line = "fast field_noon frames=300 dropped=0 " ++
    "player=0.0030/0.0040/0.0042/0.0080/0.0120 scene=0.0400/0.0500/0.0520/0.0900/0.1200 " ++
    "canary=0.0050/0.0060/0.0060/0.0070/0.0090 gpu_light=0.0500/0.0600/0.0600/0.0800/0.1000 " ++
    "cpu=0.1200/0.1500/0.1500/0.2500/0.4000 wait=1/16/15/16/17 audio_xruns=0";

// the baseline with each `key=value` edit put in (a new key appended) and each `-key` cut out,
// judged against the baseline
fn judged(gpa: std.mem.Allocator, edits: []const []const u8) !Verdict {
    var sink: std.Io.Writer.Discarding = .init(&.{});
    const base = (try parse_baseline_line(gpa, base_line)).?;
    var got: std.ArrayList(perf_line.Metric) = .empty;
    try got.appendSlice(gpa, base.metrics);
    for (edits) |edit| {
        if (edit[0] == '-') {
            const gone = for (got.items, 0..) |metric, i| {
                if (std.mem.eql(u8, metric.name, edit[1..])) break i;
            } else return error.NoSuchKey;
            _ = got.orderedRemove(gone);
            continue;
        }
        const fresh = (try perf_line.parse_pairs(gpa, edit))[0];
        for (got.items) |*metric| {
            if (!std.mem.eql(u8, metric.name, fresh.name)) continue;
            metric.value = fresh.value;
            break;
        } else try got.append(gpa, fresh);
    }
    return compare(&sink.writer, "fast field_noon", base.metrics, got.items);
}

test "check: p50 and p99 against their own limits, the cpu side scaled by the canary's drift" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try t.expectEqual(Verdict.ok, try judged(gpa, &.{}));

    // scene p50 limit 0.05 x 1.6 + 0.03 = 0.11
    try t.expectEqual(Verdict.red, try judged(gpa, &.{"scene=0.04/0.12/0.12/0.13/0.2"}));
    // scene p99 limit 0.09 x 2.5 + 0.1 = 0.325, wider than the p50 one
    try t.expectEqual(Verdict.ok, try judged(gpa, &.{"scene=0.04/0.05/0.05/0.3/0.4"}));
    try t.expectEqual(Verdict.red, try judged(gpa, &.{"scene=0.04/0.05/0.05/0.34/0.4"}));

    // cpu p50 limit 0.15 x 1.3 + 0.05 = 0.245: 0.25 fails, unless the canary ran 8 % slower
    try t.expectEqual(Verdict.red, try judged(gpa, &.{"cpu=0.12/0.25/0.25/0.25/0.4"}));
    const slow_canary = "canary=0.005/0.00648/0.006/0.007/0.009";
    const slow_cpu = [_][]const u8{ slow_canary, "cpu=0.12/0.25/0.25/0.25/0.4" };
    try t.expectEqual(Verdict.ok, try judged(gpa, &slow_cpu));
    // the gpu is never scaled by the cpu's canary: gpu_light limit 0.06 x 2 + 0.1 = 0.22
    const slow_gpu = [_][]const u8{ slow_canary, "gpu_light=0.05/0.23/0.23/0.25/0.3" };
    try t.expectEqual(Verdict.red, try judged(gpa, &slow_gpu));
    // the canary 20 % off: no part judged, the machine drifted
    const drifted = [_][]const u8{ "canary=0.005/0.0072/0.006/0.007/0.009", "scene=1/1/1/1/1" };
    try t.expectEqual(Verdict.drifted, try judged(gpa, &drifted));
    // wait is no cost: anything passes, and its loss too
    try t.expectEqual(Verdict.ok, try judged(gpa, &.{"wait=9/90/90/99/99"}));
    try t.expectEqual(Verdict.ok, try judged(gpa, &.{"-wait"}));
    // instruction counts come and go with the kernel's setting: ab judges them, check never
    try t.expectEqual(Verdict.ok, try judged(gpa, &.{"ins_scene=9/90/90/99/99"}));

    try t.expectEqual(Verdict.red, try judged(gpa, &.{"-player"}));
    try t.expectEqual(Verdict.red, try judged(gpa, &.{"present=0.01/0.01/0.01/0.01/0.01"}));
}

test "alarms: an xrun or a 2 ms block fails, a fault or a dropped frame is a finding" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var sink: std.Io.Writer.Discarding = .init(&.{});
    const block = "audio_block=0.1/0.2/0.2/0.4/1.9";
    const quiet = try perf_line.parse_pairs(gpa, block ++ " audio_xruns=0 minflt=0 dropped=0");
    const faulted = try perf_line.parse_pairs(gpa, block ++ " audio_xruns=0 minflt=4 dropped=9");
    const xrun = try perf_line.parse_pairs(gpa, block ++ " audio_xruns=1");
    const long_block = try perf_line.parse_pairs(gpa, "audio_xruns=0 audio_block=0/0/0/0.4/2.1");
    try t.expect(!try sound_alarms(&sink.writer, "x", &.{ quiet, quiet }));
    try t.expect(!try sound_alarms(&sink.writer, "x", &.{ quiet, faulted }));
    try t.expect(try sound_alarms(&sink.writer, "x", &.{ quiet, xrun }));
    try t.expect(try sound_alarms(&sink.writer, "x", &.{ long_block, quiet }));

    var buf: [256]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    _ = try sound_alarms(&w, "fast x", &.{ quiet, faulted, faulted });
    try t.expectEqualStrings("finding fast x: minflt up to 4.0000, past 0 in 2 of 3 rounds\n" ++
        "finding fast x: dropped up to 9.0000, past 0 in 2 of 3 rounds\n", w.buffered());
}

test "bless replaces the scenes run, keeps the rest and the header; a line reads back" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const old = "# perf bless writes this\nfast a frames=1 cpu=1/1/1/1/1\n" ++
        "debug a frames=1 cpu=2/2/2/2/2\n\nfast b frames=1 cpu=3/3/3/3/3\n";
    const fresh = [_]Measured{.{
        .mode = "fast",
        .scene = "a",
        .metrics = try perf_line.parse_pairs(gpa, "frames=300 cpu=0.1/0.15/0.1525/0.25/0.4"),
    }};
    const want = "# perf bless writes this\ndebug a frames=1 cpu=2/2/2/2/2\n" ++
        "fast b frames=1 cpu=3/3/3/3/3\nfast a frames=300 cpu=0.1000/0.1500/0.1525/0.2500/0.4000\n";
    try t.expectEqualStrings(want, try blessed(gpa, old, &fresh));
    try t.expect(try parse_baseline_line(gpa, "# a header") == null);
    const back = (try parse_baseline_line(gpa, "fast a frames=300 cpu=0.1/0.15/0.1525/0.25/0.4")).?;
    try t.expectEqual(@as(f64, 0.1525), perf_line.five(back.metrics, "cpu").?.mean);
}

test "ab ratios: B/A of each round's p50; a p50 of 0 gives none" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const a1 = try perf_line.parse_pairs(gpa, "scene=1/2/2/3/4 overlay=0/0/0/0/0");
    const a2 = try perf_line.parse_pairs(gpa, "scene=1/4/4/5/6 overlay=0/0/0/0/0");
    const b1 = try perf_line.parse_pairs(gpa, "scene=1/3/3/3/4 overlay=0/0/0/0/0");
    const b2 = try perf_line.parse_pairs(gpa, "scene=1/2/2/5/6 overlay=0/0/0/0/0");
    const ratios = (try p50_ratios(gpa, &.{ a1, a2 }, &.{ b1, b2 }, "scene")).?;
    try t.expectEqualSlices(f64, &.{ 1.5, 0.5 }, ratios);
    try t.expect(try p50_ratios(gpa, &.{ a1, a2 }, &.{ b1, b2 }, "overlay") == null);
    try t.expectError(error.PartMissing, p50_ratios(gpa, &.{a1}, &.{b1}, "cpu"));
    try t.expectEqual(@as(f64, 3), try p50_median(gpa, &.{ a1, a2 }, "scene"));
}
