//! hook: the claude code hooks of this project

const std = @import("std");
const tools_board = @import("board.zig");
const debt = @import("debt.zig");
const gate = @import("gate.zig");
const shell = @import("shell.zig");
const store = @import("store.zig");
const work = @import("work.zig");

const nagged_path = ".zig-cache/agent-gate-nagged";
const done_tail = 5;
const board_url = std.fmt.comptimePrint(
    "http://127.0.0.1:{d}/web/board.html",
    .{tools_board.port},
);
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
    // set when a subagent made the call: it runs beside the session, its timings are shared
    agent_id: []const u8 = "",
};

const usage =
    \\usage: zig run agent/tools/hook.zig -- start|post|stop < hook json
    \\  start: the status as short context (work tree --short, debt one line an entry, the last
    \\         done lines; the files hold the rest); brings up board.zig serving agent/ on its
    \\         port (the board and the review pages under agent/pages), opens the board once
    \\         when it was down
    \\  post:  a Bash call over its budget becomes debt (debt.zig), from the hook's duration_ms;
    \\         not while another build, blender or the game runs (shared cpu)
    \\  stop:  sends the agent back while a review page has no entry; once per tree state, when
    \\         code changed and the gate did not pass on it (gate.zig writes the stamp)
    \\
;

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| switch (err) {
        // exit 2 is the hook protocol's "back to the agent", the reason on stderr
        error.Blocked => std.process.exit(2),
        else => return shell.end(err, usage),
    };
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    if (args.len < 2) return error.Usage;
    const root = std.Io.Dir.cwd();
    var out_buf: [4096]u8 = undefined;
    var fw = std.Io.File.stdout().writerStreaming(io, &out_buf);
    const out = &fw.interface;
    defer out.flush() catch {};

    if (std.mem.eql(u8, args[1], "start")) {
        board(io) catch |err| try out.print("board: {s}\n", .{@errorName(err)});
        return start(io, arena, root, out);
    }

    var in_buf: [4096]u8 = undefined;
    var in = std.Io.File.stdin().reader(io, &in_buf);
    const raw = try in.interface.allocRemaining(arena, .unlimited);
    const input = try std.json.parseFromSliceLeaky(Input, arena, raw, .{
        .ignore_unknown_fields = true,
    });
    if (std.mem.eql(u8, args[1], "post")) return post(io, arena, root, input);
    if (std.mem.eql(u8, args[1], "stop")) return stop(io, arena, root, input);
    return error.Usage;
}

fn post(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, input: Input) !void {
    const ms = input.duration_ms orelse return;
    if (input.tool_input.run_in_background or input.tool_input.command.len == 0) return;
    if (input.agent_id.len > 0) return;
    if (try shared_cpu(io, gpa)) return;
    try debt.check(io, gpa, root, input.tool_input.command, ms / 1000);
}

fn stop(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, input: Input) !void {
    if (input.stop_hook_active) return;
    const unlisted = try unlisted_pages(io, gpa, root);
    if (unlisted.len > 0) {
        std.debug.print(
            "review page {s}/{s} has no open.json entry, so the board does not link " ++
                "it: add a review entry with its page, or trash it, then say so.\n",
            .{ work.pages_path, unlisted[0] },
        );
        return error.Blocked;
    }
    if (!try code_changed(io, gpa)) return;
    const hex = try gate.hex_fingerprint(io, gpa, root);
    const stamp = root.readFileAlloc(io, gate.stamp_path, gpa, .unlimited) catch "";
    const nagged = root.readFileAlloc(io, nagged_path, gpa, .unlimited) catch "";
    if (std.mem.eql(u8, stamp, &hex) or std.mem.eql(u8, nagged, &hex)) return;
    try root.writeFile(io, .{ .sub_path = nagged_path, .data = &hex });
    std.debug.print(
        "code changed and the gate has not passed on it: run " ++
            "zig run agent/tools/gate.zig (add --gpu after render changes), or say " ++
            "why not. asked once per tree state.\n",
        .{},
    );
    return error.Blocked;
}

// another build, blender or game still runs (an agent's): a time measured beside it is
// not the command's own, so it is no debt (2026-12-02: noise lines from parallel agents)
const heavy = [_][]const u8{ "zig", "blender", "rpg" };

fn shared_cpu(io: std.Io, gpa: std.mem.Allocator) !bool {
    const parent = std.os.linux.getppid();
    var proc = try std.Io.Dir.openDirAbsolute(io, "/proc", .{ .iterate = true });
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

fn code_changed(io: std.Io, gpa: std.mem.Allocator) !bool {
    for (try gate.changed_paths(io, gpa)) |p| if (gate.counts(p)) return true;
    return false;
}

fn up(io: std.Io, port: u16) bool {
    const addr = std.Io.net.IpAddress.parseIp4("127.0.0.1", port) catch return false;
    const stream = addr.connect(io, .{ .mode = .stream }) catch return false;
    stream.close(io);
    return true;
}

// the server and the board's firefox tab outlive the hook: their own process group, no
// stdio; the tab opens only when the board was down
fn board(io: std.Io) !void {
    const quiet: std.process.SpawnOptions = .{
        .argv = &.{},
        .pgid = 0,
        .stdin = .ignore,
        .stdout = .ignore,
        .stderr = .ignore,
    };
    if (up(io, tools_board.port)) return;
    var server = quiet;
    server.argv = &.{
        "zig", "run", "-O", "ReleaseFast", "agent/tools/board.zig", "--", "agent",
    };
    _ = try std.process.spawn(io, server);
    var waited: u32 = 0;
    while (!up(io, tools_board.port)) : (waited += board_poll_ms) {
        if (waited >= board_wait_ms) return error.ServerDidNotStart;
        try io.sleep(.fromMilliseconds(board_poll_ms), .awake);
    }
    var tab = quiet;
    tab.argv = &.{ "firefox", "--new-tab", board_url };
    _ = try std.process.spawn(io, tab);
}

fn start(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, out: *std.Io.Writer) !void {
    if (store.load(work.Open, io, gpa, root, work.open_path)) |open| {
        try out.print("== {s} (work tree --short; the board shows the whole list)\n", .{
            work.open_path,
        });
        work.tree(gpa, open, true, out) catch |e| try out.print("{s}\n", .{@errorName(e)});
    } else |e| try out.print("{s}: {s}\n", .{ work.open_path, @errorName(e) });
    if (store.load(debt.Debt, io, gpa, root, debt.debt_path)) |d| {
        try out.print("== {s}\n", .{debt.debt_path});
        for (d.entries) |e| if (e.cmd) |cmd| {
            try out.print("- slow {s}: {d:.0}s ({s})\n", .{ cmd, e.secs orelse 0, e.at[0..10] });
        } else try out.print("- {s}\n", .{clip(e.what orelse e.note, 96)});
    } else |_| {}
    for (try unlisted_pages(io, gpa, root)) |page| {
        try out.print("stale review page (no entry): {s}/{s}\n", .{ work.pages_path, page });
    }
    const done = root.readFileAlloc(io, work.done_path, gpa, .unlimited) catch return;
    try out.print("== {s} (last {d})\n", .{ work.done_path, done_tail });
    var lines = std.mem.tokenizeScalar(u8, shell.tail(done, done_tail), '\n');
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

// review pages no open.json entry names: answered or stale, they go (playbooks/review.txt);
// the board does not link them (the user 2026-12-05: pages were forgotten)
fn unlisted_pages(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) ![]const []const u8 {
    const open = store.load(work.Open, io, gpa, root, work.open_path) catch return &.{};
    var dir = root.openDir(io, work.pages_path, .{ .iterate = true }) catch return &.{};
    defer dir.close(io);
    var pages: std.ArrayList([]const u8) = .empty;
    var it = dir.iterate();
    while (try it.next(io)) |e| {
        if (e.kind != .directory or e.name[0] == '.' or listed(open, e.name)) continue;
        try pages.append(gpa, try gpa.dupe(u8, e.name));
    }
    return pages.items;
}

fn listed(open: work.Open, page: []const u8) bool {
    for (open.jobs) |job| {
        if (job.page) |p| if (std.mem.eql(u8, p, page)) return true;
        for (work.subs_of(job)) |s| if (s.page) |p| if (std.mem.eql(u8, p, page)) return true;
    }
    return false;
}

test "a page counts as asked only when an entry names it whole" {
    const subs = [_]work.Sub{
        .{ .id = "b", .title = "t", .state = .review, .page = "2026-12-05-cards-3" },
    };
    const jobs = [_]work.Job{
        .{
            .id = "a",
            .title = "t",
            .topic = "x",
            .state = .review,
            .at = "x",
            .page = "2026-12-05-cards-2",
        },
        .{ .id = "c", .title = "t", .topic = "x", .state = .review, .at = "x", .subs = &subs },
    };
    const open: work.Open = .{ .jobs = &jobs };
    try std.testing.expect(listed(open, "2026-12-05-cards-3"));
    try std.testing.expect(listed(open, "2026-12-05-cards-2"));
    try std.testing.expect(!listed(open, "2026-12-05-cards"));
}

test {
    std.testing.refAllDecls(@This());
}
