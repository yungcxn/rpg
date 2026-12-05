// gate: every gate of agent/README.txt in parallel, one line per step, the fail lines and
// the tail of a failing step's output, slow steps noted as debt (debt.zig). The live golden
// run joins when src, assets or tests changed, a changed agent tool runs its tests; --gpu
// adds the gpu live tests (after render changes). All green: the tree's fingerprint goes to
// stamp_path, the Stop hook (hook.zig) compares against it.
// usage: zig run agent/tools/gate.zig -- [--gpu]
const std = @import("std");
const Io = std.Io;
const debt = @import("debt.zig");

pub const stamp_path = ".zig-cache/agent-gate";
const tail_lines = 40;

const always = [_][]const u8{
    "zig build install test",
    "zig fmt --check --exclude agent/crew src tools build.zig agent tests",
    "zig run -O ReleaseFast agent/tools/linecap.zig -- src tools build.zig agent cdeps tests",
    "zig build px -- structure assets/menu.png 0 0 960 720 13 15",
};
const golden = "zig run agent/tools/ctl.zig -- --launch --headless @tests/live/golden.txt";
const replay = "zig run agent/tools/ctl.zig -- --launch --headless replay";
const lake = "~/.elan/bin/lake -d proofs build";
const vectors = "proofs/.lake/build/bin/vectors check tests/vectors";
// the live tests on the real gpu in a window: frame time and validation (look), and the two
// whose bounds hold at 1280x720 only (day_fx luma, motion flicker); the rest pass on lavapipe
// headless too and run there in parallel, no window (the user 2026-12-05: no pile of windows)
const gpu_window = [_][]const u8{ "look", "day_fx", "motion" };
const gpu_headless = [_][]const u8{
    "light_fx", "weather", "sword", "robot", "particles", "menu", "cards",
};

const status_files = [_][]const u8{
    "agent/debt.txt", "agent/log.txt", "agent/open.txt", "agent/ask.txt", "agent/taste.txt",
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
    const gpu = args.len > 1 and std.mem.eql(u8, args[1], "--gpu");
    const root = Io.Dir.cwd();

    var cmds: std.ArrayList([]const u8) = .empty;
    try cmds.appendSlice(arena, &always);
    const changed = try changed_paths(io, arena);
    var live = false;
    for (changed) |p| {
        const app = std.mem.startsWith(u8, p, "src/") or std.mem.startsWith(u8, p, "assets/") or
            std.mem.startsWith(u8, p, "tests/");
        live = live or app;
        if (std.mem.startsWith(u8, p, "agent/tools/") and std.mem.endsWith(u8, p, ".zig") and
            standalone(io, arena, root, p))
            try cmds.append(arena, try std.fmt.allocPrint(arena, "zig test {s}", .{p}));
    }
    const proofs = if (root.statFile(io, "proofs/lakefile.toml", .{})) |_| true else |_| false;
    if (proofs) try cmds.append(arena, lake);
    const parallel = cmds.items.len;
    if (proofs) try cmds.append(arena, vectors);
    if (live) try cmds.appendSlice(arena, &.{ golden, replay });
    const second = cmds.items.len;
    if (gpu) for (gpu_headless) |name| try cmds.append(arena, try std.fmt.allocPrint(
        arena,
        "zig run agent/tools/ctl.zig -- --launch --headless @tests/live/{s}.txt",
        .{name},
    ));
    const second_end = cmds.items.len;
    if (gpu) for (gpu_window) |name| try cmds.append(arena, try std.fmt.allocPrint(
        arena,
        "zig run agent/tools/ctl.zig -- --launch --float @tests/live/{s}.txt",
        .{name},
    ));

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
    for (steps[second_end..]) |*s| run(io, s);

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
        const fp = try fingerprint(io, arena, root);
        var hex: [16]u8 = undefined;
        _ = try std.fmt.bufPrint(&hex, "{x:0>16}", .{fp});
        try root.writeFile(io, .{ .sub_path = stamp_path, .data = &hex });
    }
    try out.print("{s}\n", .{if (green) "gate: green" else "gate: red"});
    try out.flush();
    if (!green) std.process.exit(1);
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

fn standalone(io: Io, gpa: std.mem.Allocator, root: Io.Dir, path: []const u8) bool {
    const src = root.readFileAlloc(io, path, gpa, .unlimited) catch return false;
    for ([_][]const u8{ "@import(\"palette\")", "@import(\"png\")", "@import(\"meter\")" }) |m|
        if (std.mem.indexOf(u8, src, m) != null) return false;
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
    if (std.mem.startsWith(u8, p, "agent/log/")) return true;
    for (status_files) |f| if (std.mem.eql(u8, p, f)) return true;
    return false;
}

pub fn counts(p: []const u8) bool {
    if (is_status(p)) return false;
    if (std.mem.startsWith(u8, p, "agent/review/")) return false;
    if (std.mem.startsWith(u8, p, "agent/blender/")) return false;
    if (std.mem.startsWith(u8, p, "agent/") and std.mem.endsWith(u8, p, ".txt")) return false;
    const agent_top = std.mem.startsWith(u8, p, "agent/") and
        std.mem.indexOfScalar(u8, p["agent/".len..], '/') == null;
    return !agent_top;
}

test "only code counts for the gate" {
    try std.testing.expect(counts("src/game/Game.zig"));
    try std.testing.expect(counts("agent/tools/gate.zig"));
    try std.testing.expect(!counts("agent/open.txt"));
    try std.testing.expect(!counts("agent/kb/design.txt"));
    try std.testing.expect(!counts("agent/blender/kits_wolf.py"));
    try std.testing.expect(!counts("agent/review/review.js"));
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

test "status files do not count as code" {
    try std.testing.expect(is_status("agent/log/2026-12-02-1.txt"));
    try std.testing.expect(is_status("agent/open.txt"));
    try std.testing.expect(!is_status("agent/tools/gate.zig"));
}

test {
    std.testing.refAllDecls(@This());
}
