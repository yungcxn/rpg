//! gate: every gate of agent/README.txt, the lints first, then the rest in parallel

const std = @import("std");
const debt = @import("debt.zig");
const lints = @import("hook/lints.zig");
const shell = @import("shell.zig");
const store = @import("store.zig");

// the tree's fingerprint after a green gate --full --gpu: a full run on it again is skipped
const full_stamp_path = ".zig-cache/agent-gate-full";
const tail_lines = 25;
// a longer line (a compiler command) is cut in the log and on stdout, whole in fail_log_dir
const line_cap = 220;
const log_path = "agent/scratch/gate.log";
// a failing step's whole output stays here, so a flake green on the rerun keeps its evidence
const fail_log_dir = "agent/scratch/gate-fail";

const usage =
    \\usage: zig run agent/tool/gate.zig -- [--gpu] [--full] [--perf]
    \\  the lints first: a red one ends the gate before any build, naming what did not run; then
    \\  every other step in parallel, the live runs one by one, the gpu tests last; with --full
    \\  the optimized release (hot.zig, one core for longer than the rest) beside all of them
    \\  prints only the failing steps (fail lines, output tail) and the verdict; every step's line
    \\  is in agent/scratch/gate.log, a failing step's whole output in agent/scratch/gate-fail/;
    \\  slow steps are noted as debt (debt.zig); waits while another session's gate runs
    \\  a step runs only when its inputs changed: the build when compiled files did, the golden
    \\  run when src, assets or tests did, a changed agent tool its tests
    \\  --gpu: the gpu live tests offscreen on the real gpu (after render changes)
    \\  --full: every step and every test whatever changed (the session runs it whenever work
    \\  finishes); with --gpu a green run stamps the content of the code, so a full run on the
    \\  same content again, committed or not, is skipped
    \\  --perf: the perf check (agent/tool/perf.zig) after the golden run, alone (minutes)
    \\
;

// every gate runs test-quick; --full (the session, whenever work finishes) runs test: the
// walk shards (test/walk.zig) and the exhaustive src tests too (the user 2026-12-07)
const build = "zig build install test-quick";
const full_build = "zig build install test";
// the player release builds and holds no dev code (agent/tool/release.zig); optimized, its
// memcpy, math calls and divides only go down (agent/tool/hot.zig)
const release = "zig run agent/tool/release.zig";
const hot = "zig run agent/tool/hot.zig";
// one comptime decl past 2 s fails the gate (agent/tool/decl.zig)
const decls = "zig run agent/tool/decl.zig";
const lint_steps = [_][]const u8{
    lints.fmt,
    lints.textlint,
    "zig run agent/tool/work.zig -- lint",
    "zig run agent/tool/layer.zig",
    "zig run agent/tool/style.zig",
    "zig run agent/tool/dead.zig",
};
// the board pages' own scripts (highlight.js): node runs their tests, the glob its own
const web_tests = "node --test agent/web/*.test.js";
const structure = [_][]const u8{
    "zig build px -- structure assets/menu.png 0 0 1600 720 13 15",
    "zig build px -- structure assets/menu.png 400 0 940 470 13 15 wood 2 5 leaf 6 8 9 edge 1 3" ++
        // the skull on the howl's twig, the cord of the gun's sign
        " prop 450 429 23 21 prop 1196 276 5 5",
    "zig build px -- structure assets/menu.png 1330 0 270 430 13 15 wood 2 5 leaf 6 8 9 edge 1 3" ++
        // the pirate's stay and sail, the cord of the captain's sign
        " prop 1450 238 56 62 prop 1558 288 8 12",
    "zig build px -- structure assets/menu.png 0 0 400 585 13 15 wood 2 5 leaf 6 8 9 edge 1 3" ++
        // the zombie's screen with its wire, his candles
        " prop 270 455 26 26 prop 298 182 24 26",
};
// the live runs take the ./rpg the build step installed (ctl --no-build)
const golden = "zig run agent/tool/ctl.zig -- --launch --headless --no-build " ++
    "@test/ctl/golden.txt";
const replay = "zig run agent/tool/ctl.zig -- --launch --headless --no-build replay";
const reload = "zig run agent/tool/ctl.zig -- --launch --headless --no-build " ++
    "@test/ctl/reload.txt";
// the live runs of a changed app, each alone
const app_runs = [_][]const u8{ golden, replay, reload };
const perf_check = "zig run agent/tool/perf.zig -- check";
const lake = "~/.elan/bin/lake -d proofs build";
const vectors = "proofs/.lake/build/bin/vectors check test/vector";
const gpu_live = [_][]const u8{
    "look", "day_fx", "motion", "light_fx", "weather", "sword", "mob", "particles",
    "menu", "cards",
};

const Step = struct {
    cmd: []const u8,
    ok: bool = false,
    secs: f64 = 0,
    out: []const u8 = "",
};

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    var out_buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &out_buf);
    const out = &stdout.interface;
    try no_core_dumps();
    // a real handle: a child process cannot start in the cwd placeholder
    const root = try std.Io.Dir.cwd().openDir(io, ".", .{});
    const proofs = if (root.statFile(io, "proofs/lakefile.toml", .{})) |_| true else |_| false;
    var options: Options = .{ .gpu = false, .proofs = proofs };
    for (args[1..]) |arg| {
        if (std.mem.eql(u8, arg, "--gpu")) {
            options.gpu = true;
        } else if (std.mem.eql(u8, arg, "--full")) {
            options.full = true;
        } else if (std.mem.eql(u8, arg, "--perf")) {
            options.perf = true;
        } else return error.Usage;
    }
    // one gate at a time over all sessions: they share the log, ./rpg and the timed steps' cpu
    const turn = try store.lock(io, root, "gate");
    defer turn.close(io);
    const stamps = options.full and options.gpu;
    const start_print = if (stamps) try fingerprint(io, arena, root) else undefined;
    if (stamps and !options.perf) {
        const last_full = root.readFileAlloc(io, full_stamp_path, arena, .limited(64)) catch "";
        if (std.mem.eql(u8, last_full, &start_print)) {
            try out.writeAll("gate: green (full, the code unchanged since the last full run)\n");
            return out.flush();
        }
    }
    const inputs = if (options.full)
        try tree_files(io, arena, root)
    else
        try changed_paths(io, arena, root);
    var changed: Cmds = .empty;
    var tool_tests: Cmds = .empty;
    for (inputs) |path| {
        const test_root = try tool_test_root(io, arena, root, path) orelse {
            try changed.append(arena, path);
            continue;
        };
        // a file under a tool's folder is tested through the tool (work/lint.zig by work.zig)
        if (std.mem.eql(u8, test_root, path)) try changed.append(arena, path);
        for (tool_tests.items) |known| {
            if (std.mem.eql(u8, known, test_root)) break;
        } else try tool_tests.append(arena, test_root);
    }
    const planned = try plan(arena, changed.items, tool_tests.items, options);

    try root.createDirPath(io, std.fs.path.dirname(log_path).?);
    const log_file = try root.createFile(io, log_path, .{});
    defer log_file.close(io);
    var log_buf: [4096]u8 = undefined;
    var log_writer = log_file.writerStreaming(io, &log_buf);
    var report: Report = .{
        .io = io,
        .arena = arena,
        .root = root,
        .out = out,
        .log = &log_writer.interface,
        .run_at = std.Io.Clock.real.now(io).toSeconds(),
    };
    const start = std.Io.Clock.awake.now(io);
    try run_phases(&report, planned, init.environ_map.get("HOME"));
    const green = report.fails == 0;
    if (green and stamps) {
        // a file edited during the run was not tested as it is now
        if (std.mem.eql(u8, &start_print, &try fingerprint(io, arena, root))) {
            try root.createDirPath(io, std.fs.path.dirname(full_stamp_path).?);
            try root.writeFile(io, .{ .sub_path = full_stamp_path, .data = &start_print });
        } else try report.both("code changed during the run: not stamped as a full run\n");
    }
    try report.both(try std.fmt.allocPrint(
        arena,
        "gate: {s} ({d} of {d} steps ok, {d:.0} s; {s})\n",
        .{
            if (green) "green" else "red",
            report.steps - report.fails,
            planned.len(),
            seconds_since(io, start),
            log_path,
        },
    ));
    if (!green) return error.Failed;
}

// what a step leaves: its line in the log, a failing one its tail there and on stdout and its
// whole output in fail_log_dir, a slow one its debt note
const Report = struct {
    io: std.Io,
    arena: std.mem.Allocator,
    root: std.Io.Dir,
    out: *std.Io.Writer,
    log: *std.Io.Writer,
    run_at: i64,
    steps: usize = 0,
    fails: usize = 0,

    fn add(self: *Report, step: Step) !void {
        self.steps += 1;
        const line = try std.fmt.allocPrint(self.arena, "{s} {d:>6.1}s {s}\n", .{
            if (step.ok) "ok  " else "FAIL", step.secs, step.cmd,
        });
        if (step.ok) {
            try self.log.writeAll(line);
            try self.log.flush();
        } else {
            self.fails += 1;
            const evidence = try std.fmt.allocPrint(
                self.arena,
                fail_log_dir ++ "/{d}-{d}.log",
                .{ self.run_at, self.fails },
            );
            try self.root.createDirPath(self.io, fail_log_dir);
            const whole = try std.mem.concat(self.arena, u8, &.{ step.cmd, "\n", step.out });
            try self.root.writeFile(self.io, .{ .sub_path = evidence, .data = whole });

            var block: std.Io.Writer.Allocating = .init(self.arena);
            try block.writer.writeAll(line);
            const failed_tail = shell.tail(step.out, tail_lines);
            try print_fail_lines(&block.writer, step.out, failed_tail);
            var tail = std.mem.splitScalar(u8, failed_tail, '\n');
            while (tail.next()) |tail_line| try print_capped(&block.writer, tail_line);
            try block.writer.print("whole output: {s}\n", .{evidence});
            try self.both(block.written());
        }
        try debt.check(self.io, self.arena, self.root, step.cmd, step.secs);
    }

    fn both(self: *Report, text: []const u8) !void {
        for ([_]*std.Io.Writer{ self.log, self.out }) |writer| {
            try writer.writeAll(text);
            try writer.flush();
        }
    }
};

const Cmds = std.ArrayList([]const u8);

const How = enum { together, alone, beside_the_rest };
const Phase = struct { name: []const u8, cmds: []const []const u8, how: How };

// the lints, the gate's end when one is red; the long one core step beside all that follow; the
// steps beside each other; the lone ones (a golden run beside a build measured its load); the gpu
// tests together
const Plan = struct {
    lints: Cmds = .empty,
    beside: Cmds = .empty,
    parallel: Cmds = .empty,
    lone: Cmds = .empty,
    gpu: Cmds = .empty,

    fn phases(self: Plan) [5]Phase {
        return .{
            .{ .name = "lints", .cmds = self.lints.items, .how = .together },
            .{ .name = "optimized", .cmds = self.beside.items, .how = .beside_the_rest },
            .{ .name = "build and tests", .cmds = self.parallel.items, .how = .together },
            .{ .name = "timed and live runs", .cmds = self.lone.items, .how = .alone },
            .{ .name = "gpu live tests", .cmds = self.gpu.items, .how = .together },
        };
    }

    fn len(self: Plan) usize {
        var count: usize = 0;
        for (self.phases()) |phase| count += phase.cmds.len;
        return count;
    }
};

fn run_phases(report: *Report, planned: Plan, home: ?[]const u8) !void {
    const phases = planned.phases();
    var beside: Running = .{};
    defer beside.join();
    for (phases, 0..) |phase, i| {
        const steps = try steps_of(report.arena, phase.cmds, home);
        switch (phase.how) {
            .together => {
                var running = try Running.start(report.io, report.arena, steps);
                running.join();
                for (steps) |*s| if (!s.ok and is_timed(s.cmd)) run_step(report.io, s);
            },
            .alone => for (steps) |*s| run_step(report.io, s),
            .beside_the_rest => {
                beside = try .start(report.io, report.arena, steps);
                continue;
            },
        }
        for (steps) |step| try report.add(step);
        if (i > 0 or report.fails == 0) continue;
        for (phases[1..]) |skipped| if (skipped.cmds.len > 0) try report.both(
            try std.fmt.allocPrint(
                report.arena,
                "not run: {s} ({d} steps)\n",
                .{ skipped.name, skipped.cmds.len },
            ),
        );
        return;
    }
    beside.join();
    for (beside.steps) |step| try report.add(step);
}

// a time budget: load only ever adds to it, so one kept beside other steps is kept; one missed
// there is measured again alone
fn is_timed(cmd: []const u8) bool {
    return std.mem.eql(u8, cmd, decls);
}

// a phase's steps with ~/ as $HOME
fn steps_of(arena: std.mem.Allocator, cmds: []const []const u8, home: ?[]const u8) ![]Step {
    const home_dir = if (home) |h| try std.fmt.allocPrint(arena, "{s}/", .{h}) else null;
    const steps = try arena.alloc(Step, cmds.len);
    for (cmds, steps) |c, *s| {
        const cmd = if (home_dir) |h| try std.mem.replaceOwned(u8, arena, c, "~/", h) else c;
        s.* = .{ .cmd = cmd };
    }
    return steps;
}

// steps under way, a thread each
const Running = struct {
    steps: []Step = &.{},
    threads: []std.Thread = &.{},

    fn start(io: std.Io, arena: std.mem.Allocator, steps: []Step) !Running {
        const threads = try arena.alloc(std.Thread, steps.len);
        for (steps, threads) |*s, *t| t.* = try std.Thread.spawn(.{}, run_step, .{ io, s });
        return .{ .steps = steps, .threads = threads };
    }

    fn join(self: *Running) void {
        for (self.threads) |t| t.join();
        self.threads = &.{};
    }
};

const Options = struct {
    gpu: bool,
    proofs: bool,
    perf: bool = false,
    full: bool = false,
};

fn plan(
    arena: std.mem.Allocator,
    changed: []const []const u8,
    tool_tests: []const []const u8,
    o: Options,
) !Plan {
    var app = false;
    var compiled = false;
    var menu_art = false;
    var lean = false;
    var web = false;
    for (changed) |path| {
        app = app or starts(path, &.{ "src/", "assets/", "test/" });
        const tool_test = for (tool_tests) |t| {
            if (std.mem.eql(u8, t, path)) break true;
        } else false;
        compiled = compiled or !(tool_test or starts(path, &.{"proofs/"}) or
            (starts(path, &.{"agent/"}) and !starts(path, &.{"agent/tool/"})));
        menu_art = menu_art or std.mem.eql(u8, path, "assets/menu.png") or
            starts(path, &.{"agent/tool/px"});
        lean = lean or starts(path, &.{ "proofs/", "test/vector/" });
        web = web or starts(path, &.{"agent/web/"});
    }

    var path: Plan = .{};
    try path.lints.appendSlice(arena, &lint_steps);
    if (o.full or compiled or app or o.gpu)
        try path.parallel.append(arena, if (o.full) full_build else build);
    if (o.full or compiled) {
        try path.parallel.appendSlice(arena, &.{ release, decls });
    }
    if (o.full) {
        // the perf check is measured with nothing beside it
        const long = if (o.perf) &path.parallel else &path.beside;
        try long.append(arena, hot);
    }
    if (o.full or menu_art) try path.parallel.appendSlice(arena, &structure);
    if (o.full or web) try path.parallel.append(arena, web_tests);
    for (tool_tests) |t|
        try path.parallel.append(arena, try std.fmt.allocPrint(arena, "zig test {s}", .{t}));
    const with_lean = o.proofs and (o.full or lean);
    if (with_lean) try path.parallel.append(arena, lake);
    if (with_lean) try path.lone.append(arena, vectors);
    if (o.full or app) try path.lone.appendSlice(arena, &app_runs);
    if (o.perf) try path.lone.append(arena, perf_check);
    if (o.gpu) for (gpu_live) |name| try path.gpu.append(arena, try std.fmt.allocPrint(
        arena,
        "zig run agent/tool/ctl.zig -- --launch --offscreen --no-build @test/ctl/{s}.txt",
        .{name},
    ));
    return path;
}

fn starts(path: []const u8, prefixes: []const []const u8) bool {
    for (prefixes) |prefix| if (std.mem.startsWith(u8, path, prefix)) return true;
    return false;
}

// a step killed under load left a 500 MB core here; the steps inherit the limit
fn no_core_dumps() !void {
    try std.posix.setrlimit(.CORE, .{ .cur = 0, .max = 0 });
}

fn seconds_since(io: std.Io, start: std.Io.Timestamp) f64 {
    const spent = start.untilNow(io, .awake).nanoseconds;
    return @as(f64, @floatFromInt(spent)) / std.time.ns_per_s;
}

fn run_step(io: std.Io, step: *Step) void {
    const start = std.Io.Clock.awake.now(io);
    const result = shell.run(io, std.heap.smp_allocator, step.cmd) catch |err| {
        step.out = @errorName(err);
        return;
    };
    step.secs = seconds_since(io, start);
    step.ok = result.ok;
    step.out = result.out;
}

// the file zig test runs for a changed agent tool file: the file, or the tool whose folder holds
// it (agent/tool/work.zig for work/lint.zig); null when a zig build step tests it
fn tool_test_root(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    path: []const u8,
) !?[]const u8 {
    const tools = "agent/tool/";
    if (!std.mem.startsWith(u8, path, tools) or !std.mem.endsWith(u8, path, ".zig")) return null;
    const rest = path[tools.len..];
    const test_root = if (std.mem.indexOfScalar(u8, rest, '/')) |slash| blk: {
        const tool = try std.fmt.allocPrint(gpa, "{s}{s}.zig", .{ tools, rest[0..slash] });
        _ = root.statFile(io, tool, .{}) catch break :blk path;
        break :blk tool;
    } else path;
    return if (standalone(io, gpa, root, test_root)) test_root else null;
}

// zig test runs a tool alone unless a zig build step makes it: px.zig with px/, or a tool that
// imports a build module by name (engine:dev/Meter.zig); zig build install test-quick tests those
fn standalone(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, path: []const u8) bool {
    if (std.mem.startsWith(u8, path, "agent/tool/px")) return false;
    const src = root.readFileAlloc(io, path, gpa, .unlimited) catch return false;
    const import = "@import(\"";
    var lines = std.mem.splitScalar(u8, src, '\n');
    while (lines.next()) |line| {
        // an import named in a comment is no import (layer.zig's tests never ran, 2026-12-14)
        var rest = line[0 .. std.mem.indexOf(u8, line, "//") orelse line.len];
        while (std.mem.indexOf(u8, rest, import)) |at| {
            rest = rest[at + import.len ..];
            const name = rest[0 .. std.mem.indexOfScalar(u8, rest, '"') orelse return false];
            const module = std.mem.startsWith(u8, name, "engine:");
            const file = !module and std.mem.endsWith(u8, name, ".zig");
            if (!file and !std.mem.eql(u8, name, "std") and !std.mem.eql(u8, name, "builtin"))
                return false;
        }
    }
    return true;
}

fn print_fail_lines(out: *std.Io.Writer, text: []const u8, shown: []const u8) !void {
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (!std.mem.startsWith(u8, line, "fail") and !std.mem.startsWith(u8, line, "err"))
            continue;
        if (std.mem.indexOf(u8, shown, line) != null) continue;
        try print_capped(out, line);
    }
}

fn print_capped(out: *std.Io.Writer, line: []const u8) !void {
    const cut = line.len > line_cap;
    try out.print("{s}{s}\n", .{ line[0..@min(line.len, line_cap)], if (cut) "..." else "" });
}

// a git command's stdout; its failure ends the gate: an empty list would pass for a clean tree
fn git(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, args: []const u8) ![]const u8 {
    const line = try std.mem.concat(gpa, u8, &.{ "git ", args });
    const result = try std.process.run(gpa, io, .{
        .argv = try shell.argv(gpa, line),
        .cwd = .{ .dir = root },
    });
    if (result.term == .exited and result.term.exited == 0) return result.stdout;
    std.debug.print("{s}: {s}\n", .{ line, result.stderr });
    return error.Failed;
}

fn changed_paths(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) ![]const []const u8 {
    const status = try git(io, gpa, root, "status --porcelain=v1 -z --untracked-files=all");
    var paths: std.ArrayList([]const u8) = .empty;
    var fields = std.mem.splitScalar(u8, status, 0);
    var skip_next = false;
    while (fields.next()) |path| {
        if (skip_next) {
            skip_next = false;
            continue;
        }
        if (path.len < 4) continue;
        if (path[0] == 'R' or path[0] == 'C') skip_next = true;
        try paths.append(gpa, path[3..]);
    }
    return paths.items;
}

// every file git tracks or would track, by name: the same list before and after a commit
fn tree_files(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) ![]const []const u8 {
    const args = "ls-files -z --cached --others --exclude-standard --deduplicate";
    var paths: std.ArrayList([]const u8) = .empty;
    var names = std.mem.tokenizeScalar(u8, try git(io, gpa, root, args), 0);
    while (names.next()) |path| try paths.append(gpa, path);
    std.mem.sort([]const u8, paths.items, {}, struct {
        fn before(_: void, a: []const u8, b: []const u8) bool {
            return std.mem.lessThan(u8, a, b);
        }
    }.before);
    return paths.items;
}

// the names and the content on disk of the files that count, so a commit of the same content
// keeps it; a deleted file is missing from it, still in the index or not; all of them are read
// (12 MB in 25 to 40 ms, a debug build)
fn fingerprint(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) ![16]u8 {
    var hasher = std.hash.Wyhash.init(0);
    for (try tree_files(io, gpa, root)) |path| {
        if (!counts(path)) continue;
        const content = root.readFileAlloc(io, path, gpa, .unlimited) catch |err| switch (err) {
            error.FileNotFound, error.NotDir => continue,
            // the content of a link to a folder is its files' own
            error.IsDir => "",
            else => return err,
        };
        defer gpa.free(content);
        hasher.update(path);
        hasher.update(&.{0});
        hasher.update(std.mem.asBytes(&content.len));
        hasher.update(content);
    }
    return std.fmt.hex(hasher.final());
}

fn counts(path: []const u8) bool {
    if (starts(path, &.{"docs/"}) or std.mem.endsWith(u8, path, ".md")) return false;
    if (std.mem.startsWith(u8, path, "agent/web/")) return false;
    if (std.mem.startsWith(u8, path, "agent/workfiles/blender/")) return false;
    if (starts(path, &.{"agent/workfiles/"}) and std.mem.endsWith(u8, path, ".py")) return false;
    if (std.mem.startsWith(u8, path, "agent/") and std.mem.endsWith(u8, path, ".txt")) return false;
    const agent_top = std.mem.startsWith(u8, path, "agent/") and
        std.mem.indexOfScalar(u8, path["agent/".len..], '/') == null;
    return !agent_top;
}

test "only code counts for the gate" {
    try std.testing.expect(counts("src/game/Game.zig"));
    try std.testing.expect(counts("agent/tool/gate.zig"));
    try std.testing.expect(!counts("agent/open.json"));
    try std.testing.expect(!counts("agent/kb/design/combat.txt"));
    try std.testing.expect(!counts("agent/workfiles/blender/wolf/kits.py"));
    try std.testing.expect(!counts("agent/workfiles/art/zombie/arm.py"));
    try std.testing.expect(counts("agent/workfiles/art/cyborg/head_right.png"));
    try std.testing.expect(!counts("agent/web/review.js"));
    try std.testing.expect(!counts("docs/screenshot.png"));
}

test "each step runs only when its inputs changed" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const o: Options = .{ .gpu = false, .proofs = true };

    const docs_only = [_][]const u8{"agent/kb/perf.txt"};
    try std.testing.expectEqual(lint_steps.len, (try plan(arena, &docs_only, &.{}, o)).len());
    const web_plan = try plan(arena, &.{"agent/web/highlight.js"}, &.{}, o);
    try std.testing.expectEqualStrings(web_tests, web_plan.parallel.items[0]);

    const game = [_][]const u8{ "src/game/Game.zig", "agent/tool/work.zig" };
    const game_plan = try plan(arena, &game, &.{"agent/tool/work.zig"}, o);
    try std.testing.expectEqualStrings(build, game_plan.parallel.items[0]);
    try std.testing.expectEqualStrings(release, game_plan.parallel.items[1]);
    try std.testing.expectEqual(4, game_plan.parallel.items.len);
    try std.testing.expectEqualStrings(decls, game_plan.parallel.items[2]);
    try std.testing.expectEqual(0, game_plan.beside.items.len);
    try std.testing.expectEqualStrings(golden, game_plan.lone.items[0]);

    const art = [_][]const u8{ "assets/menu.png", "proofs/Proofs/Health.lean" };
    const art_plan = try plan(arena, &art, &.{}, o);
    try std.testing.expectEqual(
        3 + lint_steps.len + structure.len + 2 + app_runs.len,
        art_plan.len(),
    );

    const tool_only = [_][]const u8{"agent/tool/gate.zig"};
    const tool = try plan(arena, &tool_only, &tool_only, o);
    try std.testing.expectEqual(lint_steps.len + 1, tool.len());
    const px_plan = try plan(arena, &.{"agent/tool/px.zig"}, &.{}, o);
    try std.testing.expectEqual(3 + lint_steps.len + structure.len, px_plan.len());
}

test "--full plans every step on an empty change list" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const o: Options = .{ .gpu = true, .proofs = true, .full = true };
    const clean = try plan(arena, &.{}, &.{}, o);
    const everything = [_][]const u8{
        "src/game/Game.zig", "assets/menu.png", "proofs/Proofs/Health.lean", "agent/web/review.js",
    };
    const touched = try plan(arena, &everything, &.{}, o);
    for (clean.phases(), touched.phases()) |a, b| {
        try std.testing.expectEqual(b.cmds.len, a.cmds.len);
        for (a.cmds, b.cmds) |cmd, expected| try std.testing.expectEqualStrings(expected, cmd);
    }
    const steps = lint_steps.len + 3 + structure.len + 1 + 1 + 1 + 1 + app_runs.len +
        gpu_live.len;
    try std.testing.expectEqual(steps, clean.len());
    try std.testing.expectEqualStrings(full_build, clean.parallel.items[0]);
    try std.testing.expectEqualStrings(hot, clean.beside.items[0]);
    const timed = try plan(arena, &.{}, &.{}, .{
        .gpu = true,
        .proofs = true,
        .full = true,
        .perf = true,
    });
    try std.testing.expectEqual(0, timed.beside.items.len);
    try std.testing.expectEqual(clean.len() + 1, timed.len());
}

test "the lints are the first phase, a red one ends the gate there" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const planned = try plan(arena, &.{"src/a.zig"}, &.{}, .{ .gpu = true, .proofs = true });
    const first = planned.phases()[0];
    try std.testing.expectEqual(lint_steps.len, first.cmds.len);
    for (lint_steps, first.cmds) |lint, cmd| try std.testing.expectEqualStrings(lint, cmd);

    var out: std.Io.Writer.Allocating = .init(arena);
    var log: std.Io.Writer.Allocating = .init(arena);
    var report: Report = .{
        .io = std.testing.io,
        .arena = arena,
        .root = tmp.dir,
        .out = &out.writer,
        .log = &log.writer,
        .run_at = 7,
    };
    var red: Plan = .{};
    try red.lints.appendSlice(arena, &.{ "true", "false" });
    try red.parallel.append(arena, "true");
    try run_phases(&report, red, null);
    try std.testing.expectEqual(2, report.steps);
    try std.testing.expectEqual(1, report.fails);
    const shown = out.written();
    try std.testing.expect(std.mem.startsWith(u8, shown, "FAIL"));
    try std.testing.expect(std.mem.endsWith(u8, shown, "not run: build and tests (1 steps)\n"));
    try std.testing.expect(std.mem.startsWith(u8, log.written(), "ok  "));
    try std.testing.expect(std.mem.endsWith(u8, log.written(), shown));
    _ = try tmp.dir.statFile(std.testing.io, fail_log_dir ++ "/7-1.log", .{});

    var green: Plan = .{};
    try green.lints.append(arena, "true");
    try green.gpu.append(arena, "true");
    out.clearRetainingCapacity();
    report.fails = 0;
    try run_phases(&report, green, null);
    try std.testing.expectEqual(4, report.steps);
    try std.testing.expectEqualStrings("", out.written());

    // one beside the rest runs while they do, and a red one there is seen
    var beside: Plan = .{};
    const file = try std.fmt.allocPrint(arena, ".zig-cache/tmp/{s}/seen", .{tmp.sub_path});
    try beside.beside.append(
        arena,
        try std.fmt.allocPrint(
            arena,
            "for i in $(seq 100); do [ -e {s} ] && exit 3; sleep 0.05; done",
            .{file},
        ),
    );
    try beside.gpu.append(arena, try std.fmt.allocPrint(arena, "touch {s}", .{file}));
    try run_phases(&report, beside, null);
    try std.testing.expectEqual(6, report.steps);
    try std.testing.expectEqual(1, report.fails);
}

test "a step cannot dump core" {
    try no_core_dumps();
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const limits = try shell.run(std.testing.io, arena_state.allocator(), "cat /proc/self/limits");
    const name = "Max core file size";
    const core = std.mem.indexOf(u8, limits.out, name).?;
    const values = std.mem.trimStart(u8, limits.out[core + name.len ..], " ");
    try std.testing.expect(std.mem.startsWith(u8, values, "0 "));
}

test "the fingerprint is the content's: a commit keeps it, a docs edit too, a deletion does not" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const repo = tmp.dir;
    // --git-dir: a failed init must never let these reach the repo around the tmp dir
    const add = "--git-dir=.git add -A";
    const commit = "--git-dir=.git -c user.name=gate -c user.email=gate@localhost " ++
        "-c commit.gpgsign=false -c core.hooksPath=/dev/null commit -q -m x";
    const write = struct {
        fn write(dir: std.Io.Dir, path: []const u8, data: []const u8) !void {
            try dir.writeFile(std.testing.io, .{ .sub_path = path, .data = data });
        }
    }.write;

    _ = try git(io, arena, repo, "init -q .");
    try repo.createDirPath(io, "agent/kb");
    try write(repo, "b.zig", "b");
    try write(repo, "agent/kb/perf.txt", "slow");
    const untracked = try fingerprint(io, arena, repo);
    _ = try git(io, arena, repo, add);
    _ = try git(io, arena, repo, commit);
    try std.testing.expectEqual(untracked, try fingerprint(io, arena, repo));

    // an untracked file git lists before the tracked ones, whatever its name
    try write(repo, "c.zig", "c");
    try write(repo, "b.zig", "b2");
    try write(repo, "agent/kb/perf.txt", "fast");
    const edited = try fingerprint(io, arena, repo);
    try std.testing.expect(!std.mem.eql(u8, &untracked, &edited));
    _ = try git(io, arena, repo, add);
    _ = try git(io, arena, repo, commit);
    try std.testing.expectEqual(edited, try fingerprint(io, arena, repo));
    try write(repo, "agent/kb/perf.txt", "docs only");
    try std.testing.expectEqual(edited, try fingerprint(io, arena, repo));

    try repo.deleteFile(io, "c.zig");
    const deleted = try fingerprint(io, arena, repo);
    try std.testing.expect(!std.mem.eql(u8, &edited, &deleted));
    _ = try git(io, arena, repo, add);
    _ = try git(io, arena, repo, commit);
    try std.testing.expectEqual(deleted, try fingerprint(io, arena, repo));
    try write(repo, "b.zig", "b");
    try std.testing.expectEqual(untracked, try fingerprint(io, arena, repo));
}

test "--perf adds the perf check to the lone steps, before the gpu tests" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const o: Options = .{ .gpu = true, .proofs = false, .perf = true };
    const perf_plan = try plan(arena, &.{"agent/kb/perf.txt"}, &.{}, o);
    const lone = perf_plan.lone.items;
    try std.testing.expectEqualStrings(perf_check, lone[lone.len - 1]);
    try std.testing.expectEqual(gpu_live.len, perf_plan.gpu.items.len);
    const quiet: Options = .{ .gpu = false, .proofs = false };
    const plain = try plan(arena, &.{"agent/kb/perf.txt"}, &.{}, quiet);
    for (plain.lone.items) |command| try std.testing.expect(!std.mem.eql(u8, command, perf_check));
}

test "every fail line is printed, not only the tail's" {
    var buf: [256]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try print_fail_lines(&w, "fail golden a\nok x\nfail golden b\nok y\nok z", "ok z");
    try std.testing.expectEqualStrings("fail golden a\nfail golden b\n", w.buffered());
    w = .fixed(&buf);
    try print_fail_lines(&w, "fail a\nok\nfail b", "ok\nfail b");
    try std.testing.expectEqualStrings("fail a\n", w.buffered());
    w = .fixed(&buf);
    const long: [line_cap + 1]u8 = @splat('x');
    try print_capped(&w, &long);
    try std.testing.expectEqualStrings(long[0..line_cap] ++ "...\n", w.buffered());
}

test "a tool tests alone unless a build step makes it" {
    const io = std.testing.io;
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const root = std.Io.Dir.cwd();
    try std.testing.expect(standalone(io, arena, root, "agent/tool/gate.zig"));
    try std.testing.expect(standalone(io, arena, root, "agent/tool/sound/refsound.zig"));
    try std.testing.expect(standalone(io, arena, root, "agent/tool/layer.zig"));
    try std.testing.expect(!standalone(io, arena, root, "agent/tool/sound/loud.zig"));
    try std.testing.expect(!standalone(io, arena, root, "agent/tool/px/flora.zig"));
    const lint = (try tool_test_root(io, arena, root, "agent/tool/work/lint.zig")).?;
    try std.testing.expectEqualStrings("agent/tool/work.zig", lint);
    const loud = try tool_test_root(io, arena, root, "agent/tool/sound/loud.zig");
    try std.testing.expect(loud == null);
    try std.testing.expect(try tool_test_root(io, arena, root, "agent/tool/px/pair.zig") == null);
}

test {
    std.testing.refAllDecls(@This());
}
