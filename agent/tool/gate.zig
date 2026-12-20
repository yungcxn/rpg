//! gate: every gate of agent/README.txt in parallel, one line per step

const std = @import("std");
const debt = @import("debt.zig");
const shell = @import("shell.zig");

// the tree's fingerprint after a green gate --full --gpu: a full run on it again is skipped
const full_stamp_path = ".zig-cache/agent-gate-full";
const tail_lines = 40;
// a failing step's whole output stays here, so a flake green on the rerun keeps its evidence
const fail_log_dir = "agent/scratch/gate-fail";

const usage =
    \\usage: zig run agent/tool/gate.zig -- [--gpu] [--full] [--perf]
    \\  every gate in parallel, one line a step; a failing step's fail lines and output tail;
    \\  slow steps noted as debt (debt.zig); a step runs only when its inputs changed: the build
    \\  when compiled files did, the golden run when src, assets or tests did, a changed agent
    \\  tool its tests; a failing step's whole output stays in agent/scratch/gate-fail/
    \\  --gpu: the gpu live tests offscreen on the real gpu (after render changes)
    \\  --full: every step and every test (the session runs it whenever work finishes)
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
const releases = [_][]const u8{ release, "zig run agent/tool/hot.zig" };
// one comptime decl past 2 s fails the gate (agent/tool/decl.zig)
const decls = "zig run agent/tool/decl.zig";
const docs = [_][]const u8{
    "zig fmt --check src tool build.zig agent test",
    "zig run agent/tool/textlint.zig -- src tool build.zig agent cdeps test",
    "zig run agent/tool/work.zig -- lint",
    "zig run agent/tool/layer.zig",
    "zig run agent/tool/style.zig",
    "zig run agent/tool/dead.zig",
};
// the board pages' own scripts (highlight.js): node runs their tests, the glob its own
const web_tests = "node --test agent/web/*.test.js";
const structure = [_][]const u8{
    "zig build px -- structure assets/menu.png 0 0 960 720 13 15",
    "zig build px -- structure assets/menu.png 0 0 960 470 13 15 wood 2 5 leaf 6 8 9 edge 1 3",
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

const status_files = [_][]const u8{
    "agent/debt.json", "agent/open.json", "agent/taste.txt",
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
    const root = std.Io.Dir.cwd();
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
    if (options.full and options.gpu) {
        const last_full = root.readFileAlloc(io, full_stamp_path, arena, .limited(64));
        if (last_full) |stamp| {
            if (std.mem.eql(u8, stamp, &try hex_fingerprint(io, arena, root))) {
                try out_line(io, "gate: green (full, the tree unchanged since the last full run)");
                return;
            }
        } else |_| {}
    }
    var changed: std.ArrayList([]const u8) = .empty;
    var tool_tests: std.ArrayList([]const u8) = .empty;
    for (try changed_paths(io, arena)) |path| {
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
    const home = init.environ_map.get("HOME");
    const phases = [_][]Step{
        try run_phase(io, arena, planned.parallel.items, home, .together),
        try run_phase(io, arena, planned.lone.items, home, .alone),
        try run_phase(io, arena, planned.gpu.items, home, .together),
    };

    var buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &stdout.interface;
    var green = true;
    var fails: usize = 0;
    const run_at = std.Io.Clock.real.now(io).toSeconds();
    for (phases) |steps| for (steps) |step| {
        green = green and step.ok;
        const verdict = if (step.ok) "ok  " else "FAIL";
        try out.print("{s} {d:>6.1}s {s}\n", .{ verdict, step.secs, step.cmd });
        if (!step.ok) {
            const failed_tail = shell.tail(step.out, tail_lines);
            try print_fail_lines(out, step.out, failed_tail);
            try out.print("{s}\n", .{failed_tail});
            fails += 1;
            const log_path = try std.fmt.allocPrint(
                arena,
                fail_log_dir ++ "/{d}-{d}.log",
                .{ run_at, fails },
            );
            try root.createDirPath(io, fail_log_dir);
            const log = try std.mem.concat(arena, u8, &.{ step.cmd, "\n", step.out });
            try root.writeFile(io, .{ .sub_path = log_path, .data = log });
            try out.print("whole output: {s}\n", .{log_path});
        }
        try debt.check(io, arena, root, step.cmd, step.secs);
    };
    if (green) {
        if (options.full and options.gpu) {
            const hex = try hex_fingerprint(io, arena, root);
            try root.createDirPath(io, std.fs.path.dirname(full_stamp_path).?);
            try root.writeFile(io, .{ .sub_path = full_stamp_path, .data = &hex });
        }
    }
    try out.print("{s}\n", .{if (green) "gate: green" else "gate: red"});
    try out.flush();
    if (!green) return error.Failed;
}

const Cmds = std.ArrayList([]const u8);

// the steps beside each other, then the lone ones (a compile time budget or a golden run is
// measured alone: beside other steps it measured their load), then the gpu tests together
const Plan = struct {
    parallel: Cmds = .empty,
    lone: Cmds = .empty,
    gpu: Cmds = .empty,

    fn len(self: Plan) usize {
        return self.parallel.items.len + self.lone.items.len + self.gpu.items.len;
    }
};

// the steps of one phase with ~/ as $HOME, run beside each other or one after another
fn run_phase(
    io: std.Io,
    arena: std.mem.Allocator,
    cmds: []const []const u8,
    home: ?[]const u8,
    how: enum { together, alone },
) ![]Step {
    const home_dir = if (home) |h| try std.fmt.allocPrint(arena, "{s}/", .{h}) else null;
    const steps = try arena.alloc(Step, cmds.len);
    for (cmds, steps) |c, *s| {
        const cmd = if (home_dir) |h| try std.mem.replaceOwned(u8, arena, c, "~/", h) else c;
        s.* = .{ .cmd = cmd };
    }
    if (how == .alone) {
        for (steps) |*s| run_step(io, s);
        return steps;
    }
    const threads = try arena.alloc(std.Thread, steps.len);
    for (steps, threads) |*s, *t| t.* = try std.Thread.spawn(.{}, run_step, .{ io, s });
    for (threads) |t| t.join();
    return steps;
}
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
    if (o.full or compiled or app or o.gpu)
        try path.parallel.append(arena, if (o.full) full_build else build);
    if (o.full or compiled) try path.parallel.appendSlice(arena, &releases);
    try path.parallel.appendSlice(arena, &docs);
    if (o.full or menu_art) try path.parallel.appendSlice(arena, &structure);
    if (o.full or web) try path.parallel.append(arena, web_tests);
    for (tool_tests) |t|
        try path.parallel.append(arena, try std.fmt.allocPrint(arena, "zig test {s}", .{t}));
    const with_lean = o.proofs and (o.full or lean);
    if (with_lean) try path.parallel.append(arena, lake);
    if (o.full or compiled) try path.lone.append(arena, decls);
    if (with_lean) try path.lone.append(arena, vectors);
    if (app) try path.lone.appendSlice(arena, &app_runs);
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

fn out_line(io: std.Io, line: []const u8) !void {
    var buf: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    try stdout.interface.print("{s}\n", .{line});
    try stdout.interface.flush();
}

fn run_step(io: std.Io, step: *Step) void {
    const start = std.Io.Clock.awake.now(io);
    const result = shell.run(io, std.heap.smp_allocator, step.cmd) catch |err| {
        step.out = @errorName(err);
        return;
    };
    step.secs = @as(f64, @floatFromInt(start.untilNow(io, .awake).nanoseconds)) / std.time.ns_per_s;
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
        try out.print("{s}\n", .{line});
    }
}

fn changed_paths(io: std.Io, gpa: std.mem.Allocator) ![]const []const u8 {
    const result = try std.process.run(gpa, io, .{
        .argv = &.{ "git", "status", "--porcelain=v1", "-z", "--untracked-files=all" },
    });
    var paths: std.ArrayList([]const u8) = .empty;
    var fields = std.mem.splitScalar(u8, result.stdout, 0);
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

fn hex_fingerprint(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) ![16]u8 {
    var hex: [16]u8 = undefined;
    _ = try std.fmt.bufPrint(&hex, "{x:0>16}", .{try fingerprint(io, gpa, root)});
    return hex;
}

fn fingerprint(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) !u64 {
    var hasher = std.hash.Wyhash.init(0);
    const head = try std.process.run(gpa, io, .{ .argv = &.{ "git", "rev-parse", "HEAD^{tree}" } });
    hasher.update(head.stdout);
    for (try changed_paths(io, gpa)) |path| {
        if (!counts(path)) continue;
        hasher.update(path);
        const stat = root.statFile(io, path, .{}) catch {
            hasher.update("gone");
            continue;
        };
        hasher.update(std.mem.asBytes(&stat.size));
        hasher.update(std.mem.asBytes(&stat.mtime.nanoseconds));
    }
    return hasher.final();
}

fn is_status(path: []const u8) bool {
    for (status_files) |status_file| if (std.mem.eql(u8, path, status_file)) return true;
    return false;
}

fn counts(path: []const u8) bool {
    if (is_status(path)) return false;
    if (std.mem.startsWith(u8, path, "agent/web/")) return false;
    if (std.mem.startsWith(u8, path, "agent/workfiles/blender/")) return false;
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
    try std.testing.expect(!counts("agent/web/review.js"));
}

test "each step runs only when its inputs changed, --full runs every step" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const o: Options = .{ .gpu = false, .proofs = true };
    var full = o;
    full.full = true;

    const docs_only = [_][]const u8{"agent/kb/perf.txt"};
    try std.testing.expectEqual(docs.len, (try plan(arena, &docs_only, &.{}, o)).len());
    const all = try plan(arena, &docs_only, &.{}, full);
    try std.testing.expectEqualStrings(full_build, all.parallel.items[0]);
    try std.testing.expectEqual(3 + releases.len + docs.len + structure.len + 2, all.len());
    const web_plan = try plan(arena, &.{"agent/web/highlight.js"}, &.{}, o);
    try std.testing.expectEqualStrings(web_tests, web_plan.parallel.items[docs.len]);

    const game = [_][]const u8{ "src/game/Game.zig", "agent/tool/work.zig" };
    const game_plan = try plan(arena, &game, &.{"agent/tool/work.zig"}, o);
    try std.testing.expectEqualStrings(build, game_plan.parallel.items[0]);
    try std.testing.expectEqualStrings(release, game_plan.parallel.items[1]);
    try std.testing.expectEqual(1 + releases.len + docs.len + 1, game_plan.parallel.items.len);
    try std.testing.expectEqualStrings(decls, game_plan.lone.items[0]);
    try std.testing.expectEqualStrings(golden, game_plan.lone.items[1]);

    const art = [_][]const u8{ "assets/menu.png", "proofs/Proofs/Health.lean" };
    const art_plan = try plan(arena, &art, &.{}, o);
    try std.testing.expectEqual(
        2 + releases.len + docs.len + structure.len + 2 + app_runs.len,
        art_plan.len(),
    );

    const tool_only = [_][]const u8{"agent/tool/gate.zig"};
    const tool = try plan(arena, &tool_only, &tool_only, o);
    try std.testing.expectEqual(docs.len + 1, tool.len());
    const px_plan = try plan(arena, &.{"agent/tool/px.zig"}, &.{}, o);
    try std.testing.expectEqual(2 + releases.len + docs.len + structure.len, px_plan.len());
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
