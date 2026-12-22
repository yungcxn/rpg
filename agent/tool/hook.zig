//! hook: the claude code hooks of this project

const std = @import("std");
const board = @import("board.zig");
const context = @import("hook/context.zig");
const debt = @import("debt.zig");
const lints = @import("hook/lints.zig");
const shell = @import("shell.zig");
const store = @import("store.zig");
const work = @import("work.zig");
const history = @import("work/history.zig");

const done_tail = 5;
const note_shown = 96;
const debt_days = 3;
const handoff_path = "agent/handoff.txt";
const handoff_last_path = "agent/scratch/handoff-last.txt";
const board_url = std.fmt.comptimePrint(
    "http://127.0.0.1:{d}/web/board.html",
    .{board.port},
);
// the board's server compiles on a cold cache: wait this long for it before giving up
const board_wait_ms = 20_000;
const board_poll_ms = 100;

const Input = struct {
    session_id: []const u8 = "",
    transcript_path: []const u8 = "",
    // how a session starts: startup, clear, resume, compact
    source: []const u8 = "",
    tool_name: []const u8 = "",
    tool_input: struct {
        command: []const u8 = "",
        file_path: []const u8 = "",
        run_in_background: bool = false,
    } = .{},
    duration_ms: ?f64 = null,
    stop_hook_active: bool = false,
    // set when a subagent made the call: it runs beside the session, its timings are shared
    agent_id: []const u8 = "",
};

const usage =
    \\usage: zig run agent/tool/hook.zig -- start|post|stop < hook json
    \\  start: the status as short context (the handoff, work tree --short, debt as a count and
    \\         the entries of the last 3 days, the last done steps: pending, then git log);
    \\         a new or cleared session's start moves agent/handoff.txt to
    \\         agent/scratch/handoff-last.txt; brings up board.zig serving agent/ on its port
    \\         (the board and the review pages under agent/pages), opens the board once when it
    \\         was down
    \\  post:  tells the agent what zig fmt --check and textlint find in the files the call
    \\         changed (an edit's file; after Bash the dirty files changed while it ran), and
    \\         the session once past 250k and 400k tokens of context; a Bash call over its
    \\         budget becomes debt (debt.zig), from the hook's duration_ms, not while another
    \\         build, blender or the game runs (shared cpu)
    \\  stop:  sends the agent back while a review page has no entry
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
    var stdout = std.Io.File.stdout().writerStreaming(io, &out_buf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    var in_buf: [4096]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(io, &in_buf);
    const raw = try stdin.interface.allocRemaining(arena, .unlimited);
    const input = try std.json.parseFromSliceLeaky(Input, arena, raw, .{
        .ignore_unknown_fields = true,
    });
    if (std.mem.eql(u8, args[1], "start")) {
        serve_board(io) catch |err| try out.print("board: {s}\n", .{@errorName(err)});
        return start(io, arena, root, input.source, out);
    }
    if (std.mem.eql(u8, args[1], "post")) return post(io, arena, root, input, out);
    if (std.mem.eql(u8, args[1], "stop")) return stop(io, arena, root, input);
    return error.Usage;
}

fn post(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    input: Input,
    out: *std.Io.Writer,
) !void {
    try note_slow(io, gpa, root, input);

    var told: std.Io.Writer.Allocating = .init(gpa);
    const found = try lints.hits(io, gpa, try touched(io, gpa, root, input));
    if (found.len > 0) {
        const head = "lints, files changed while this call ran (a parallel agent's too):\n";
        try told.writer.print("{s}{s}", .{ head, found });
    }
    // a subagent's call names the session's transcript, not its own
    if (input.agent_id.len == 0 and input.transcript_path.len > 0) {
        const line = try context.passed(io, gpa, root, input.transcript_path, input.session_id);
        if (line) |text| try told.writer.writeAll(text);
    }
    if (told.written().len > 0) try tell(out, told.written());
}

fn note_slow(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, input: Input) !void {
    const ms = input.duration_ms orelse return;
    if (input.tool_input.run_in_background or input.tool_input.command.len == 0) return;
    if (input.agent_id.len > 0) return;
    if (try shared_cpu(io, gpa)) return;
    try debt.check(io, gpa, root, input.tool_input.command, ms / 1000);
}

/// the files the call changed that a lint reads: an edit names its file, a command is asked of git
fn touched(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    input: Input,
) ![]const []const u8 {
    if (input.tool_input.command.len > 0) {
        return lints.changed_by_command(io, gpa, root, input.duration_ms orelse return &.{});
    }
    const checkout = try std.process.currentPathAlloc(io, gpa);
    const path = lints.covered(checkout, input.tool_input.file_path) orelse return &.{};
    return gpa.dupe([]const u8, &.{path});
}

/// the hook protocol's way to put text before the model without calling the tool call failed
fn tell(out: *std.Io.Writer, text: []const u8) !void {
    try std.json.Stringify.value(.{
        .hookSpecificOutput = .{ .hookEventName = "PostToolUse", .additionalContext = text },
    }, .{}, out);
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
}

// another build, blender or game still runs (an agent's): a time measured beside it is
// not the command's own, so it is no debt (2026-12-02: noise lines from parallel agents)
const heavy = [_][]const u8{ "zig", "blender", "rpg" };

fn shared_cpu(io: std.Io, gpa: std.mem.Allocator) !bool {
    const parent = std.os.linux.getppid();
    var proc = try std.Io.Dir.openDirAbsolute(io, "/proc", .{ .iterate = true });
    defer proc.close(io);
    var entries = proc.iterate();
    while (try entries.next(io)) |entry| {
        const pid = std.fmt.parseInt(i32, entry.name, 10) catch continue;
        if (pid == parent) continue;
        const path = try std.fmt.allocPrint(gpa, "{s}/comm", .{entry.name});
        const comm = proc.readFileAlloc(io, path, gpa, .limited(64)) catch continue;
        if (is_heavy(std.mem.trimEnd(u8, comm, "\n"))) return true;
    }
    return false;
}

fn is_heavy(name: []const u8) bool {
    for (heavy) |heavy_name| if (std.mem.eql(u8, name, heavy_name)) return true;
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
fn serve_board(io: std.Io) !void {
    const quiet: std.process.SpawnOptions = .{
        .argv = &.{},
        .pgid = 0,
        .stdin = .ignore,
        .stdout = .ignore,
        .stderr = .ignore,
    };
    if (up(io, board.port)) return;
    var server = quiet;
    server.argv = &.{
        "zig", "run", "-O", "ReleaseFast", "agent/tool/board.zig", "--", "agent",
    };
    _ = try std.process.spawn(io, server);
    var waited: u32 = 0;
    while (!up(io, board.port)) : (waited += board_poll_ms) {
        if (waited >= board_wait_ms) return error.ServerDidNotStart;
        try io.sleep(.fromMilliseconds(board_poll_ms), .awake);
    }
    var tab = quiet;
    tab.argv = &.{ "firefox", "--new-tab", board_url };
    _ = try std.process.spawn(io, tab);
}

fn start(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    source: []const u8,
    out: *std.Io.Writer,
) !void {
    try hand_over(io, gpa, root, source, out);
    if (store.load(work.Open, io, gpa, root, work.open_path)) |open| {
        try out.print("== {s} (work tree --short; the board shows the whole list)\n", .{
            work.open_path,
        });
        work.tree(gpa, open, true, out) catch |err| try out.print("{s}\n", .{@errorName(err)});
    } else |err| try out.print("{s}: {s}\n", .{ work.open_path, @errorName(err) });
    if (store.load(debt.Entries, io, gpa, root, debt.path)) |debt_file| {
        const now = std.Io.Clock.real.now(io).toSeconds();
        const since = date_of(@intCast(now - debt_days * std.time.s_per_day));
        try print_debt(debt_file.entries, &since, out);
    } else |_| {}
    for (try unlisted_pages(io, gpa, root)) |page| {
        try out.print("stale review page (no entry): {s}/{s}\n", .{ work.pages_path, page });
    }
    const steps = history.recent(io, gpa, root, done_tail) catch |err| {
        try out.print("done steps: {s}\n", .{@errorName(err)});
        return;
    };
    try out.print("== done (last {d}, pending then git log)\n", .{done_tail});
    var i = steps.len;
    while (i > 0) : (i -= 1) {
        const dated = steps[i - 1];
        const mark = if (dated.pending) " pending" else "";
        const step = dated.step;
        const said = .{ dated.at, mark, step.id, step.plain, clip(step.note, note_shown) };
        try out.print("{s}{s} {s}: {s} · {s}\n", said);
    }
}

/// a new session gets the last one's start text, moved so none reads it twice and an interrupted
/// start still finds it; a resumed or compacted session wrote it itself: it stays for the next
fn hand_over(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    source: []const u8,
    out: *std.Io.Writer,
) !void {
    if (!std.mem.eql(u8, source, "startup") and !std.mem.eql(u8, source, "clear")) return;
    const text = root.readFileAlloc(io, handoff_path, gpa, .unlimited) catch |err| switch (err) {
        error.FileNotFound => return,
        else => return err,
    };
    try out.print("== handoff, the last session's start text (now {s})\n{s}\n", .{
        handoff_last_path, std.mem.trimEnd(u8, text, "\n"),
    });
    try out.flush();
    try root.createDirPath(io, std.fs.path.dirname(handoff_last_path).?);
    try root.rename(handoff_path, root, handoff_last_path, io);
}

/// the count, then a line for each entry since that day; the rest is read in the file
fn print_debt(entries: []const debt.Entry, since: []const u8, out: *std.Io.Writer) !void {
    var slow: usize = 0;
    var recent: usize = 0;
    for (entries) |entry| {
        slow += @intFromBool(entry.cmd != null);
        recent += @intFromBool(is_since(entry, since));
    }
    try out.print("== {s}: {d} entries, {d} of them slow runs; {d} of the last {d} days\n", .{
        debt.path, entries.len, slow, recent, debt_days,
    });
    for (entries) |entry| {
        if (!is_since(entry, since)) continue;
        if (entry.cmd) |cmd| {
            const secs = entry.secs orelse 0;
            const budget = entry.budget orelse 0;
            try out.print("- slow {s}: {d:.0}s, budget {d:.0}s\n", .{ cmd, secs, budget });
        } else try out.print("- {s}\n", .{clip(entry.what orelse entry.note, note_shown)});
    }
}

fn is_since(entry: debt.Entry, day: []const u8) bool {
    return std.mem.order(u8, entry.at, day) != .lt;
}

/// YYYY-MM-DD of a unix time (utc: an hour or two off the local stamps is no matter here)
fn date_of(secs: u64) [10]u8 {
    const day = (std.time.epoch.EpochSeconds{ .secs = secs }).getEpochDay().calculateYearDay();
    const month = day.calculateMonthDay();
    var text: [10]u8 = undefined;
    _ = std.fmt.bufPrint(&text, "{d:0>4}-{d:0>2}-{d:0>2}", .{
        day.year, month.month.numeric(), month.day_index + 1,
    }) catch unreachable;
    return text;
}

// at most n bytes, cut at a char boundary
fn clip(text: []const u8, limit: usize) []const u8 {
    if (text.len <= limit) return text;
    var end = limit;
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
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| {
        if (entry.kind != .directory or entry.name[0] == '.' or listed(open, entry.name)) continue;
        try pages.append(gpa, try gpa.dupe(u8, entry.name));
    }
    return pages.items;
}

fn listed(open: work.Open, page: []const u8) bool {
    for (open.jobs) |job| {
        if (job.page) |page_name| if (std.mem.eql(u8, page_name, page)) return true;
        for (work.subs_of(job)) |sub| if (sub.page) |page_name| {
            if (std.mem.eql(u8, page_name, page)) return true;
        };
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

test "debt at the start: the count, then only the entries since the day" {
    const entries = [_]debt.Entry{
        .{ .at = "2026-12-02 00:00", .what = "shortcut: old" },
        .{ .at = "2026-12-19 00:00", .what = "bug: new" },
        .{ .at = "2026-12-22 14:44", .cmd = "zig build", .secs = 130.6, .budget = 90 },
        .{ .at = "2026-12-18 23:59", .cmd = "blender", .secs = 300, .budget = 200 },
    };
    var buf: [512]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try print_debt(&entries, "2026-12-19", &w);
    const want = "== agent/debt.json: 4 entries, 2 of them slow runs; 2 of the last 3 days\n" ++
        "- bug: new\n- slow zig build: 131s, budget 90s\n";
    try std.testing.expectEqualStrings(want, w.buffered());
}

test "date_of: a unix time's day" {
    try std.testing.expectEqualStrings("2026-12-22", &date_of(1_797_950_000));
    try std.testing.expectEqualStrings("2024-02-29", &date_of(1_709_164_800));
}

test "the handoff is told once to a new session and kept, a compacted one leaves it" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent/scratch");
    try tmp.dir.writeFile(io, .{ .sub_path = handoff_last_path, .data = "older\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = handoff_path, .data = "resume the bats\n" });
    var buf: [256]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try hand_over(io, gpa, tmp.dir, "compact", &w);
    try std.testing.expectEqualStrings("", w.buffered());
    try hand_over(io, gpa, tmp.dir, "clear", &w);
    try std.testing.expect(std.mem.endsWith(u8, w.buffered(), ")\nresume the bats\n"));
    const told = w.end;
    try hand_over(io, gpa, tmp.dir, "startup", &w);
    try std.testing.expectEqual(told, w.end);
    const kept = try tmp.dir.readFileAlloc(io, handoff_last_path, gpa, .unlimited);
    try std.testing.expectEqualStrings("resume the bats\n", kept);
}

test "tell: the text as the hook protocol's json" {
    var buf: [256]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try tell(&w, "a \"b\"\n");
    const want = "{\"hookSpecificOutput\":{\"hookEventName\":\"PostToolUse\"," ++
        "\"additionalContext\":\"a \\\"b\\\"\\n\"}}";
    try std.testing.expectEqualStrings(want, w.buffered());
}

test {
    std.testing.refAllDecls(@This());
}
