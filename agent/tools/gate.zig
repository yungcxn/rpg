//! gate: every gate of agent/README.txt in parallel, one line per step

// FIXME: the comment below repeats the //! line in its first sentence: start it at "the fail
// lines"
// gate: every gate of agent/README.txt in parallel, one line per step, the fail lines and
// the tail of a failing step's output, slow steps noted as debt (debt.zig). Each step runs
// only when its inputs changed: the build when compiled files did, the live golden run when
// src, assets or tests did, a changed agent tool runs its tests; --gpu adds the gpu live tests
// offscreen on the real gpu (after render changes). All green: the tree's fingerprint goes to
// stamp_path, the Stop hook (hook.zig) compares against it.
// --perf adds the perf check (tools/perf.zig: both builds, the tests/perf scenes, against
// tests/perf/baseline.txt) after the golden run, alone (takes minutes, so never by default).
// --full: every step and every test (the commit hook).
// usage: zig run agent/tools/gate.zig -- [--gpu] [--full] [--perf]
const std = @import("std");
const Io = std.Io;
const debt = @import("debt.zig");

pub const stamp_path = ".zig-cache/agent-gate";
// the tree's fingerprint after a green gate --full --gpu: the commit hook skips an unchanged tree
const full_stamp_path = ".zig-cache/agent-gate-full";
const tail_lines = 40;

// every gate runs test-quick; --full (the commit hook, .githooks/pre-commit) runs test: the
// walk shards (tests/walks.zig) and the exhaustive src tests too (the user 2026-12-07)
const build = "zig build install test-quick";
const full_build = "zig build install test";
// one comptime decl past 2 s fails the gate (agent/tools/decls.zig)
const decls = "zig run agent/tools/decls.zig";
const docs = [_][]const u8{
    "zig fmt --check src tools build.zig agent tests",
    "zig run -O ReleaseFast agent/tools/linecap.zig -- src tools build.zig agent cdeps tests" ++
        " FIXME.txt",
    "zig run agent/tools/work.zig -- lint",
    "zig run agent/tools/layers.zig",
};
const structure = [_][]const u8{
    "zig build px -- structure assets/menu.png 0 0 960 720 13 15",
    "zig build px -- structure assets/menu.png 0 0 960 470 13 15 wood 2 5 leaf 6 8 9 edge 1 3",
};
const golden = "zig run agent/tools/ctl.zig -- --launch --headless @tests/ctl/golden.txt";
const replay = "zig run agent/tools/ctl.zig -- --launch --headless replay";
const perf_check = "zig run agent/tools/perf.zig -- check";
const lake = "~/.elan/bin/lake -d proofs build";
const vectors = "proofs/.lake/build/bin/vectors check tests/vectors";
const gpu_live = [_][]const u8{
    "look", "day_fx", "motion", "light_fx", "weather", "sword", "mob", "particles",
    "menu", "cards",
};

const status_files = [_][]const u8{
    "agent/debt.json", "agent/done.jsonl", "agent/open.json", "agent/taste.txt",
};

const Step = struct {
    cmd: []const u8,
    ok: bool = false,
    secs: f64 = 0,
    out: []const u8 = "",
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    // FIXME: --gpu counts only as the first argument while --full and --perf are searched in all
    // of them (gate --full --gpu runs no gpu tests and writes no full stamp): one flag loop
    const gpu = args.len > 1 and std.mem.eql(u8, args[1], "--gpu");
    const root = Io.Dir.cwd();

    const full = for (args[1..]) |a| {
        if (std.mem.eql(u8, a, "--full")) break true;
    } else false;
    const with_perf = for (args[1..]) |a| {
        if (std.mem.eql(u8, a, "--perf")) break true;
    } else false;
    if (full and gpu) if (root.readFileAlloc(io, full_stamp_path, arena, .limited(64))) |s| {
        if (std.mem.eql(u8, s, &try hex_fingerprint(io, arena, root))) {
            try out_line(io, "gate: green (full, the tree unchanged since the last full run)");
            return;
        }
    } else |_| {};
    const changed = try changed_paths(io, arena);
    var tool_tests: std.ArrayList([]const u8) = .empty;
    for (changed) |p| if (std.mem.startsWith(u8, p, "agent/tools/") and
        std.mem.endsWith(u8, p, ".zig") and standalone(io, arena, root, p))
        try tool_tests.append(arena, p);
    const proofs = if (root.statFile(io, "proofs/lakefile.toml", .{})) |_| true else |_| false;
    const p = try plan(arena, changed, tool_tests.items, .{
        .full = full,
        .gpu = gpu,
        .proofs = proofs,
        .perf = with_perf,
    });
    const cmds = p.cmds;
    const parallel = p.parallel;
    const second = p.second;
    const second_end = cmds.items.len;

    if (init.environ_map.get("HOME")) |h| for (cmds.items) |*c| {
        const dir = try std.fmt.allocPrint(arena, "{s}/", .{h});
        c.* = try std.mem.replaceOwned(u8, arena, c.*, "~/", dir);
    };
    const steps = try arena.alloc(Step, cmds.items.len);
    var threads = try arena.alloc(std.Thread, cmds.items.len);
    for (cmds.items, steps, 0..) |c, *s, i| {
        s.* = .{ .cmd = c };
        if (i < parallel) threads[i] = try std.Thread.spawn(.{}, run, .{ io, s });
    }
    for (threads[0..parallel]) |t| t.join();
    for (steps[parallel..second]) |*s| run(io, s);
    for (steps[second..second_end], second..) |*s, i| {
        threads[i] = try std.Thread.spawn(.{}, run, .{ io, s });
    }
    for (threads[second..second_end]) |t| t.join();

    var buf: [4096]u8 = undefined;
    var fw = Io.File.stdout().writer(io, &buf);
    const out = &fw.interface;
    var green = true;
    for (steps) |s| {
        green = green and s.ok;
        try out.print("{s} {d:>6.1}s {s}\n", .{ if (s.ok) "ok  " else "FAIL", s.secs, s.cmd });
        if (!s.ok) {
            const t = tail(s.out, tail_lines);
            try print_fail_lines(out, s.out, t);
            try out.print("{s}\n", .{t});
        }
        try debt.check(io, arena, root, s.cmd, s.secs);
    }
    if (green) {
        const hex = try hex_fingerprint(io, arena, root);
        try root.createDirPath(io, std.fs.path.dirname(stamp_path).?);
        try root.writeFile(io, .{ .sub_path = stamp_path, .data = &hex });
        if (full and gpu) try root.writeFile(io, .{ .sub_path = full_stamp_path, .data = &hex });
    }
    try out.print("{s}\n", .{if (green) "gate: green" else "gate: red"});
    try out.flush();
    if (!green) std.process.exit(1);
}

// FIXME: the three phases (parallel, lone, second parallel) are index marks into one list that
// main and the tests do arithmetic on: three lists say it
const Plan = struct { cmds: std.ArrayList([]const u8), parallel: usize, second: usize };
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
    for (changed) |p| {
        app = app or starts(p, &.{ "src/", "assets/", "tests/" });
        const tool_test = for (tool_tests) |t| {
            if (std.mem.eql(u8, t, p)) break true;
        } else false;
        compiled = compiled or !(tool_test or starts(p, &.{"proofs/"}) or
            (starts(p, &.{"agent/"}) and !starts(p, &.{"agent/tools/"})));
        menu_art = menu_art or std.mem.eql(u8, p, "assets/menu.png") or
            starts(p, &.{ "agent/tools/px", "agent/tools/raster/" });
        lean = lean or starts(p, &.{ "proofs/", "tests/vectors/" });
    }

    var cmds: std.ArrayList([]const u8) = .empty;
    if (o.full or compiled)
        try cmds.append(arena, if (o.full) full_build else build);
    try cmds.appendSlice(arena, &docs);
    if (o.full or menu_art) try cmds.appendSlice(arena, &structure);
    for (tool_tests) |t|
        try cmds.append(arena, try std.fmt.allocPrint(arena, "zig test {s}", .{t}));
    const with_lean = o.proofs and (o.full or lean);
    if (with_lean) try cmds.append(arena, lake);
    const parallel = cmds.items.len;
    // a compile time budget is measured alone: beside other steps it measured their load
    if (o.full or compiled) try cmds.append(arena, decls);
    if (with_lean) try cmds.append(arena, vectors);
    if (app) try cmds.appendSlice(arena, &.{ golden, replay });
    if (o.perf) try cmds.append(arena, perf_check);
    const second = cmds.items.len;
    if (o.gpu) for (gpu_live) |name| try cmds.append(arena, try std.fmt.allocPrint(
        arena,
        "zig run agent/tools/ctl.zig -- --launch --offscreen @tests/ctl/{s}.txt",
        .{name},
    ));
    return .{ .cmds = cmds, .parallel = parallel, .second = second };
}

fn starts(p: []const u8, prefixes: []const []const u8) bool {
    for (prefixes) |prefix| if (std.mem.startsWith(u8, p, prefix)) return true;
    return false;
}

fn out_line(io: Io, line: []const u8) !void {
    var buf: [256]u8 = undefined;
    var fw = Io.File.stdout().writer(io, &buf);
    try fw.interface.print("{s}\n", .{line});
    try fw.interface.flush();
}

fn run(io: Io, s: *Step) void {
    const gpa = std.heap.smp_allocator;
    var argv: std.ArrayList([]const u8) = .empty;
    var it = std.mem.tokenizeScalar(u8, s.cmd, ' ');
    while (it.next()) |a| argv.append(gpa, a) catch return;
    const start = Io.Clock.awake.now(io);
    const r = std.process.run(gpa, io, .{ .argv = argv.items }) catch |e| {
        s.out = @errorName(e);
        return;
    };
    s.secs = @as(f64, @floatFromInt(start.untilNow(io, .awake).nanoseconds)) / std.time.ns_per_s;
    s.ok = r.term == .exited and r.term.exited == 0;
    s.out = std.mem.concat(gpa, u8, &.{ r.stdout, r.stderr }) catch "";
}

// FIXME: a hand kept list of build modules decides whether a tool tests alone: a tool importing
// a new module turns the gate red until someone extends the list; ask the build (a tools test
// step) or name the module tools once in build.zig
fn standalone(io: Io, gpa: std.mem.Allocator, root: Io.Dir, path: []const u8) bool {
    const src = root.readFileAlloc(io, path, gpa, .unlimited) catch return false;
    const modules = [_][]const u8{ "palette", "png", "meter", "art" };
    for (modules) |m| {
        const import = std.fmt.allocPrint(gpa, "@import(\"{s}\")", .{m}) catch return false;
        if (std.mem.indexOf(u8, src, import) != null) return false;
    }
    return !std.mem.eql(u8, path, "agent/tools/px.zig") and
        !std.mem.startsWith(u8, path, "agent/tools/px/");
}

fn print_fail_lines(out: *Io.Writer, text: []const u8, shown: []const u8) !void {
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (!std.mem.startsWith(u8, line, "fail") and !std.mem.startsWith(u8, line, "err"))
            continue;
        if (std.mem.indexOf(u8, shown, line) != null) continue;
        try out.print("{s}\n", .{line});
    }
}

fn tail(text: []const u8, n: usize) []const u8 {
    const t = std.mem.trimEnd(u8, text, "\n");
    var seen: usize = 0;
    var i = t.len;
    while (i > 0) : (i -= 1) if (t[i - 1] == '\n') {
        seen += 1;
        if (seen == n) return t[i..];
    };
    return t;
}

pub fn changed_paths(io: Io, gpa: std.mem.Allocator) ![]const []const u8 {
    const r = try std.process.run(gpa, io, .{
        .argv = &.{ "git", "status", "--porcelain=v1", "-z", "--untracked-files=all" },
    });
    var paths: std.ArrayList([]const u8) = .empty;
    var it = std.mem.splitScalar(u8, r.stdout, 0);
    var skip_next = false;
    while (it.next()) |e| {
        if (skip_next) {
            skip_next = false;
            continue;
        }
        if (e.len < 4) continue;
        if (e[0] == 'R' or e[0] == 'C') skip_next = true;
        try paths.append(gpa, e[3..]);
    }
    return paths.items;
}

fn hex_fingerprint(io: Io, gpa: std.mem.Allocator, root: Io.Dir) ![16]u8 {
    var hex: [16]u8 = undefined;
    _ = try std.fmt.bufPrint(&hex, "{x:0>16}", .{try fingerprint(io, gpa, root)});
    return hex;
}

pub fn fingerprint(io: Io, gpa: std.mem.Allocator, root: Io.Dir) !u64 {
    var h = std.hash.Wyhash.init(0);
    const head = try std.process.run(gpa, io, .{ .argv = &.{ "git", "rev-parse", "HEAD^{tree}" } });
    h.update(head.stdout);
    for (try changed_paths(io, gpa)) |p| {
        if (!counts(p)) continue;
        h.update(p);
        const st = root.statFile(io, p, .{}) catch {
            h.update("gone");
            continue;
        };
        h.update(std.mem.asBytes(&st.size));
        h.update(std.mem.asBytes(&st.mtime.nanoseconds));
    }
    return h.final();
}

fn is_status(p: []const u8) bool {
    for (status_files) |f| if (std.mem.eql(u8, p, f)) return true;
    return false;
}

pub fn counts(p: []const u8) bool {
    if (is_status(p)) return false;
    if (std.mem.startsWith(u8, p, "agent/review/")) return false;
    if (std.mem.startsWith(u8, p, "agent/workfiles/blender/")) return false;
    if (std.mem.startsWith(u8, p, "agent/") and std.mem.endsWith(u8, p, ".txt")) return false;
    const agent_top = std.mem.startsWith(u8, p, "agent/") and
        std.mem.indexOfScalar(u8, p["agent/".len..], '/') == null;
    return !agent_top;
}

test "only code counts for the gate" {
    try std.testing.expect(counts("src/game/Game.zig"));
    try std.testing.expect(counts("agent/tools/gate.zig"));
    try std.testing.expect(!counts("agent/open.json"));
    try std.testing.expect(!counts("agent/kb/design.txt"));
    try std.testing.expect(!counts("agent/workfiles/blender/kits_wolf.py"));
    try std.testing.expect(!counts("agent/review/review.js"));
}

test "each step runs only when its inputs changed, --full runs every step" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const o: Options = .{ .gpu = false, .proofs = true };
    var full = o;
    full.full = true;

    const docs_only = [_][]const u8{"agent/kb/perf.txt"};
    try std.testing.expectEqual(docs.len, (try plan(arena, &docs_only, &.{}, o)).cmds.items.len);
    const all = try plan(arena, &docs_only, &.{}, full);
    try std.testing.expectEqualStrings(full_build, all.cmds.items[0]);
    try std.testing.expectEqual(2 + docs.len + structure.len + 2, all.cmds.items.len);

    const game = [_][]const u8{ "src/game/Game.zig", "agent/tools/work.zig" };
    const g = try plan(arena, &game, &.{"agent/tools/work.zig"}, o);
    try std.testing.expectEqualStrings(build, g.cmds.items[0]);
    try std.testing.expectEqual(1 + docs.len + 1, g.parallel);
    try std.testing.expectEqualStrings(decls, g.cmds.items[g.parallel]);
    try std.testing.expectEqualStrings(golden, g.cmds.items[g.parallel + 1]);

    const art = [_][]const u8{ "assets/menu.png", "proofs/Proofs/Health.lean" };
    const a = try plan(arena, &art, &.{}, o);
    try std.testing.expectEqual(2 + docs.len + structure.len + 2 + 2, a.cmds.items.len);

    const tool_only = [_][]const u8{"agent/tools/gate.zig"};
    const tool = try plan(arena, &tool_only, &tool_only, o);
    try std.testing.expectEqual(docs.len + 1, tool.cmds.items.len);
    const px = try plan(arena, &.{"agent/tools/px.zig"}, &.{}, o);
    try std.testing.expectEqual(2 + docs.len + structure.len, px.cmds.items.len);
}

test "--perf adds the perf check to the lone steps, before the gpu tests" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const o: Options = .{ .gpu = true, .proofs = false, .perf = true };
    const p = try plan(arena, &.{"agent/kb/perf.txt"}, &.{}, o);
    try std.testing.expectEqualStrings(perf_check, p.cmds.items[p.second - 1]);
    try std.testing.expect(p.second < p.cmds.items.len);
    const quiet: Options = .{ .gpu = false, .proofs = false };
    const plain = try plan(arena, &.{"agent/kb/perf.txt"}, &.{}, quiet);
    for (plain.cmds.items) |c| try std.testing.expect(!std.mem.eql(u8, c, perf_check));
}

test "tail keeps the last lines" {
    try std.testing.expectEqualStrings("c\nd", tail("a\nb\nc\nd\n", 2));
    try std.testing.expectEqualStrings("a\nb", tail("a\nb", 5));
}

test "every fail line is printed, not only the tail's" {
    var buf: [256]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    try print_fail_lines(&w, "fail golden a\nok x\nfail golden b\nok y\nok z", "ok z");
    try std.testing.expectEqualStrings("fail golden a\nfail golden b\n", w.buffered());
    w = .fixed(&buf);
    try print_fail_lines(&w, "fail a\nok\nfail b", "ok\nfail b");
    try std.testing.expectEqualStrings("fail a\n", w.buffered());
}

// FIXME: is_status is covered by "only code counts for the gate" (open.json) already: cut
test "status files do not count as code" {
    try std.testing.expect(is_status("agent/done.jsonl"));
    try std.testing.expect(is_status("agent/open.json"));
    try std.testing.expect(!is_status("agent/tools/gate.zig"));
}

test {
    std.testing.refAllDecls(@This());
}
