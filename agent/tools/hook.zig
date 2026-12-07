//! hook: the claude code hooks of this project

//   start: the status as short context (work tree --short, debt one line an entry, crew
//          jobs running or lost, the last done lines; the files hold the rest); brings up
//          the worklog board (agent/board, review.zig serving agent/ on board_port) and the
//          review pages (../rpg-review on 47319), and opens the board once when it was down
//   post:  a Bash call over its budget becomes debt (debt.zig), from the hook's duration_ms;
//          not while another build, blender or the game runs (an agent's: shared cpu)
//   stop:  once per tree state, sends the agent back when code changed and the gate did not
//          pass on it (gate.zig writes the stamp)
// usage: zig run agent/tools/hook.zig -- start|post|stop < hook json
const std = @import("std");
const Io = std.Io;
const crew = @import("crew.zig");
const debt = @import("debt.zig");
const gate = @import("gate.zig");
const work = @import("work.zig");

const nagged_path = ".zig-cache/agent-gate-nagged";
const done_tail = 5;
const board_port = 47320;
const review_dir = "../rpg-review";
const board_url = "http://127.0.0.1:47320/board/index.html";
// the board's server compiles on a cold cache: wait this long for it before giving up
const board_wait_ms = 20_000;
const board_poll_ms = 100;

const Input = struct {
    tool_name: []const u8 = "",
    tool_input: struct {
        command: []const u8 = "",
        run_in_background: bool = false,
    } = .{},
    duration_ms: ?f64 = null,
    stop_hook_active: bool = false,
    // set when a subagent made the call; cwd is a lane's worktree then (playbooks/lanes.txt)
    agent_id: []const u8 = "",
    cwd: []const u8 = "",
};

// a call from a lane or subagent: its timings wait on the shared lock and it takes no log
// ids; the hook runs in the main checkout, so it must not note them here
fn from_lane(in: Input) bool {
    return in.agent_id.len > 0 or std.mem.indexOf(u8, in.cwd, "/.claude/worktrees/") != null;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 2) {
        std.debug.print("usage: hook start|post|stop < hook json\n", .{});
        std.process.exit(2);
    }
    if (init.environ_map.get("AGENT_CREW") != null) return;
    const root = Io.Dir.cwd();
    var out_buf: [4096]u8 = undefined;
    var fw = Io.File.stdout().writer(io, &out_buf);
    const out = &fw.interface;
    defer out.flush() catch {};

    if (std.mem.eql(u8, args[1], "start")) {
        board(io) catch |err| try out.print("board: {s}\n", .{@errorName(err)});
        return start(io, arena, root, out);
    }

    var in_buf: [4096]u8 = undefined;
    var in = Io.File.stdin().reader(io, &in_buf);
    const raw = try in.interface.allocRemaining(arena, .unlimited);
    const input = try std.json.parseFromSliceLeaky(Input, arena, raw, .{
        .ignore_unknown_fields = true,
    });
    if (std.mem.eql(u8, args[1], "post")) {
        const ms = input.duration_ms orelse return;
        if (input.tool_input.run_in_background or input.tool_input.command.len == 0) return;
        if (from_lane(input)) return;
        if (try shared_cpu(io, arena)) return;
        try debt.check(io, arena, root, input.tool_input.command, ms / 1000);
    } else if (std.mem.eql(u8, args[1], "stop")) {
        if (input.stop_hook_active) return;
        if (try unlisted_page(io, arena, root)) |page| {
            std.debug.print(
                "review page {s}/{s} has no open.json entry, so the board does not link " ++
                    "it: add a review entry with its page, or trash it, then say so.\n",
                .{ review_dir, page },
            );
            std.process.exit(2);
        }
        if (!try code_changed(io, arena)) return;
        const fp = try gate.fingerprint(io, arena, root);
        var hex: [16]u8 = undefined;
        _ = try std.fmt.bufPrint(&hex, "{x:0>16}", .{fp});
        const stamp = root.readFileAlloc(io, gate.stamp_path, arena, .unlimited) catch "";
        const nagged = root.readFileAlloc(io, nagged_path, arena, .unlimited) catch "";
        if (std.mem.eql(u8, stamp, &hex) or std.mem.eql(u8, nagged, &hex)) return;
        try root.writeFile(io, .{ .sub_path = nagged_path, .data = &hex });
        std.debug.print(
            "code changed and the gate has not passed on it: run " ++
                "zig run agent/tools/gate.zig (add --gpu after render changes), or say " ++
                "why not. asked once per tree state.\n",
            .{},
        );
        std.process.exit(2);
    }
}

// another build, blender or game still runs (an agent's): a time measured beside it is
// not the command's own, so it is no debt (2026-12-02: noise lines from parallel agents)
const heavy = [_][]const u8{ "zig", "blender", "rpg" };

fn shared_cpu(io: Io, gpa: std.mem.Allocator) !bool {
    const parent = std.os.linux.getppid();
    var proc = try Io.Dir.openDirAbsolute(io, "/proc", .{ .iterate = true });
    defer proc.close(io);
    var it = proc.iterate();
    while (try it.next(io)) |e| {
        const pid = std.fmt.parseInt(i32, e.name, 10) catch continue;
        if (pid == parent) continue;
        const path = try std.fmt.allocPrint(gpa, "{s}/comm", .{e.name});
        const comm = proc.readFileAlloc(io, path, gpa, .limited(64)) catch continue;
        if (is_heavy(std.mem.trimEnd(u8, comm, "\n"))) return true;
    }
    return false;
}

fn is_heavy(name: []const u8) bool {
    for (heavy) |h| if (std.mem.eql(u8, name, h)) return true;
    return false;
}

test "builds, blender and the game share the cpu, the shell does not" {
    try std.testing.expect(is_heavy("zig") and is_heavy("blender") and is_heavy("rpg"));
    try std.testing.expect(!is_heavy("bash") and !is_heavy("hook"));
}

fn code_changed(io: Io, gpa: std.mem.Allocator) !bool {
    for (try gate.changed_paths(io, gpa)) |p| if (gate.counts(p)) return true;
    return false;
}

fn up(io: Io, port: u16) bool {
    const addr = Io.net.IpAddress.parseIp4("127.0.0.1", port) catch return false;
    const stream = addr.connect(io, .{ .mode = .stream }) catch return false;
    stream.close(io);
    return true;
}

// a local server (review.zig) for a dir, started when its port is closed
const Served = struct { dir: []const u8, port: []const u8 };
const served = [_]Served{
    .{ .dir = "agent", .port = "47320" },
    // every review page, linked from the board's waits on you
    .{ .dir = review_dir, .port = "47319" },
};

// the servers and the board's firefox tab outlive the hook: their own process group, no
// stdio; the tab opens only when the board itself was down
fn board(io: Io) !void {
    const quiet: std.process.SpawnOptions = .{
        .argv = &.{},
        .pgid = 0,
        .stdin = .ignore,
        .stdout = .ignore,
        .stderr = .ignore,
    };
    const board_was_up = up(io, board_port);
    for (served) |s| {
        const port = try std.fmt.parseInt(u16, s.port, 10);
        if (up(io, port)) continue;
        var server = quiet;
        server.argv = &.{
            "zig", "run", "-O", "ReleaseFast", "agent/tools/review.zig", "--", s.dir, s.port,
        };
        _ = try std.process.spawn(io, server);
        var waited: u32 = 0;
        while (!up(io, port)) : (waited += board_poll_ms) {
            if (waited >= board_wait_ms) return error.ServerDidNotStart;
            try io.sleep(.fromMilliseconds(board_poll_ms), .awake);
        }
    }
    if (board_was_up) return;
    var tab = quiet;
    tab.argv = &.{ "firefox", "--new-tab", board_url };
    _ = try std.process.spawn(io, tab);
}

fn start(io: Io, gpa: std.mem.Allocator, root: Io.Dir, out: *Io.Writer) !void {
    try out.writeAll("== mode: ask the user first (Q&A tool, agent/rules.txt modes): " ++
        "orchestrated-subsessions or solo-sequential?\n");
    if (work.load(work.Open, io, gpa, root, work.open_path)) |open| {
        try out.print("== {s} (work tree --short; the board shows the whole tree)\n", .{
            work.open_path,
        });
        work.tree(gpa, open, true, out) catch |e| try out.print("{s}\n", .{@errorName(e)});
    } else |e| try out.print("{s}: {s}\n", .{ work.open_path, @errorName(e) });
    if (work.load(work.Debt, io, gpa, root, work.debt_path)) |d| {
        try out.print("== {s}\n", .{work.debt_path});
        for (d.entries) |e| if (e.cmd) |cmd| {
            try out.print("- slow {s}: {d:.0}s ({s})\n", .{ cmd, e.secs orelse 0, e.at[0..10] });
        } else try out.print("- {s}\n", .{clip(e.what orelse e.note, 96)});
    } else |_| {}
    try crew.check(io, gpa, crew.crew_dir, out);
    try stale_pages(io, gpa, root, out);
    const done = root.readFileAlloc(io, work.done_path, gpa, .unlimited) catch return;
    try out.print("== {s} (last {d})\n", .{ work.done_path, done_tail });
    var lines = std.mem.tokenizeScalar(u8, tail(done, done_tail), '\n');
    while (lines.next()) |l| {
        const d = std.json.parseFromSliceLeaky(work.Done, gpa, l, .{}) catch continue;
        try out.print("{s} {s} ({s})\n", .{ d.at, d.title, d.how });
    }
}

// at most n bytes, cut at a char boundary
fn clip(text: []const u8, n: usize) []const u8 {
    if (text.len <= n) return text;
    var end = n;
    while (end > 0 and (text[end] & 0xc0) == 0x80) end -= 1;
    return text[0..end];
}

// the last n lines of a text that ends in a newline
fn tail(text: []const u8, n: usize) []const u8 {
    var seen: usize = 0;
    var i = std.mem.trimEnd(u8, text, "\n").len;
    while (i > 0) : (i -= 1) if (text[i - 1] == '\n') {
        seen += 1;
        if (seen == n) break;
    };
    return text[i..];
}

test "tail keeps the last lines" {
    try std.testing.expectEqualStrings("c\nd\n", tail("a\nb\nc\nd\n", 2));
    try std.testing.expectEqualStrings("a\nb\n", tail("a\nb\n", 5));
}

// review pages no open.json entry names: answered or stale, they go (playbooks/review.txt)
fn stale_pages(io: Io, gpa: std.mem.Allocator, root: Io.Dir, out: *Io.Writer) !void {
    const open = work.load(work.Open, io, gpa, root, work.open_path) catch return;
    var dir = root.openDir(io, review_dir, .{ .iterate = true }) catch return;
    defer dir.close(io);
    var it = dir.iterate();
    while (try it.next(io)) |e| {
        if (e.kind != .directory or e.name[0] == '.') continue;
        if (names_page(open, e.name)) continue;
        try out.print("stale review page (no entry): {s}/{s}\n", .{ review_dir, e.name });
    }
}

// a page on disk the board does not link (the user 2026-12-05: pages were forgotten), unless
// a running crew job still builds it (its brief names the page)
fn unlisted_page(io: Io, gpa: std.mem.Allocator, root: Io.Dir) !?[]const u8 {
    const open = work.load(work.Open, io, gpa, root, work.open_path) catch return null;
    var dir = root.openDir(io, review_dir, .{ .iterate = true }) catch return null;
    defer dir.close(io);
    var it = dir.iterate();
    while (try it.next(io)) |e| {
        if (e.kind != .directory or e.name[0] == '.') continue;
        if (names_page(open, e.name)) continue;
        if (try being_built(io, gpa, root, e.name)) continue;
        return try gpa.dupe(u8, e.name);
    }
    return null;
}

fn being_built(io: Io, gpa: std.mem.Allocator, root: Io.Dir, page: []const u8) !bool {
    var jobs = root.openDir(io, crew.crew_dir, .{ .iterate = true }) catch return false;
    defer jobs.close(io);
    var it = jobs.iterate();
    while (try it.next(io)) |e| {
        if (e.kind != .directory) continue;
        const meta_path = try std.fmt.allocPrint(gpa, "{s}/meta.txt", .{e.name});
        const meta = jobs.readFileAlloc(io, meta_path, gpa, .limited(4096)) catch continue;
        if (!std.mem.startsWith(u8, meta, "state running")) continue;
        const task_path = try std.fmt.allocPrint(gpa, "{s}/task.txt", .{e.name});
        const task = jobs.readFileAlloc(io, task_path, gpa, .unlimited) catch continue;
        if (std.mem.indexOf(u8, task, page) != null) return true;
    }
    return false;
}

fn names_page(open: work.Open, page: []const u8) bool {
    for (open.entries) |e| if (e.page) |p| if (std.mem.eql(u8, p, page)) return true;
    return false;
}

test "a page counts as asked only when an entry names it whole" {
    const entries = [_]work.Entry{
        .{ .id = "a", .title = "t", .state = .review, .at = "x", .page = "2026-12-05-cards-2" },
    };
    const open: work.Open = .{ .entries = &entries };
    try std.testing.expect(names_page(open, "2026-12-05-cards-2"));
    try std.testing.expect(!names_page(open, "2026-12-05-cards"));
}

test "hook input parses the fields it needs, ignores the rest" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const json =
        \\{"session_id":"x","tool_name":"Bash","tool_input":{"command":"zig build",
        \\"description":"d"},"tool_response":{"stdout":""},"duration_ms":45000.5}
    ;
    const in = try std.json.parseFromSliceLeaky(Input, arena.allocator(), json, .{
        .ignore_unknown_fields = true,
    });
    try std.testing.expectEqualStrings("zig build", in.tool_input.command);
    try std.testing.expect(!from_lane(in));
    try std.testing.expect(from_lane(.{ .cwd = "/r/.claude/worktrees/agent-x" }));
    try std.testing.expect(from_lane(.{ .agent_id = "a1" }));
    try std.testing.expectEqual(45000.5, in.duration_ms.?);
}

test {
    std.testing.refAllDecls(@This());
}
