//! hook: the claude code hooks of this project

const std = @import("std");
const board = @import("board.zig");
const context = @import("hook/context.zig");
const debt = @import("debt.zig");
const handoff = @import("session/handoff.zig");
const hold = @import("session/hold.zig");
const lints = @import("hook/lints.zig");
const shell = @import("shell.zig");
const store = @import("store.zig");
const work = @import("work.zig");
const history = @import("work/history.zig");

const done_tail = 5;
const note_shown = 96;
const debt_days = 3;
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
    // how a session starts: startup, clear, resume, compact, fork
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
    \\usage: zig run agent/tool/hook.zig -- start|pre|post|stop < hook json
    \\  start: the status as short context (the other sessions at work, the handoff, work tree
    \\         --short, debt as a count and the entries of the last 3 days, the last done steps:
    \\         pending, then git log); a cleared session gets the handoff of its name, a new one
    \\         main when it alone waits and no other session works; else a list; brings up board.zig
    \\         serving agent/ on its port (the board and the review pages under agent/pages),
    \\         opens the board once when it was down; a session sent to the background takes its
    \\         name and claims along
    \\  pre:   claims the file an edit is about to change for this session (session.zig), refuses
    \\         it where another session works, and a git command that would throw away or move
    \\         the other's uncommitted work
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
        return start(io, arena, root, input, out);
    }
    if (std.mem.eql(u8, args[1], "pre")) return pre(io, arena, root, input, out);
    if (std.mem.eql(u8, args[1], "post")) return post(io, arena, root, input, out);
    if (std.mem.eql(u8, args[1], "stop")) return stop(io, arena, root, input);
    return error.Usage;
}

// these rewrite the work tree under every session at once
const tree_commands = [_][]const u8{
    "git stash", "git checkout", "git switch", "git restore", "git reset", "git clean",
};

fn pre(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    input: Input,
    out: *std.Io.Writer,
) !void {
    const me = try hold.current(io, gpa) orelse return;
    const command = input.tool_input.command;
    if (command.len > 0) {
        const asked = tree_command_in(command) orelse return;
        const others = try hold.others(io, gpa, root, me);
        if (others.len == 0) return;
        return deny(gpa, out, others[0], try std.fmt.allocPrint(
            gpa,
            "{s} changes the work tree under another session's uncommitted work",
            .{asked},
        ));
    }
    const checkout = try std.process.currentPathAlloc(io, gpa);
    const path = below(checkout, input.tool_input.file_path) orelse return;
    const refusal = try hold.claim(io, gpa, root, me, .{ .paths = &.{path} }) orelse return;
    const why = if (std.mem.eql(u8, refusal.what, hold.code))
        "compiled code has one session at a time, it is taken"
    else
        "another session works on it";
    const reason = try std.fmt.allocPrint(gpa, "{s}: {s}", .{ path, why });
    return deny(gpa, out, refusal.holder, reason);
}

fn tree_command_in(command: []const u8) ?[]const u8 {
    for (tree_commands) |tree_command|
        if (std.mem.indexOf(u8, command, tree_command) != null) return tree_command;
    return null;
}

/// the path below the checkout, null for a file elsewhere
fn below(checkout: []const u8, path: []const u8) ?[]const u8 {
    return std.mem.cutPrefix(u8, std.mem.cutPrefix(u8, path, checkout) orelse return null, "/");
}

fn deny(
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    holder: hold.Session,
    reason: []const u8,
) !void {
    var text: std.Io.Writer.Allocating = .init(gpa);
    try text.writer.print("{s}. held by ", .{reason});
    try hold.print(holder, &text.writer);
    try text.writer.writeAll("no way around it (no shell edit): agent/rules.txt parallel sessions");
    try std.json.Stringify.value(.{
        .hookSpecificOutput = .{
            .hookEventName = "PreToolUse",
            .permissionDecision = "deny",
            .permissionDecisionReason = text.written(),
        },
    }, .{}, out);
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
    const files = try touched(io, gpa, root, input);
    if (files.foreign.len > 0) try told.writer.print(
        "changed while this call ran, held by another session: {s}\n" ++
            "if this call wrote it: stop and tell the user; else the tree moved under it\n",
        .{try std.mem.join(gpa, " ", files.foreign)},
    );
    const found = try lints.hits(io, gpa, try lints.covered_of(gpa, files.own));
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

/// what the call changed: an edit names its file, a command is asked of git; another session's
/// files are told apart, of the rest this one claims what the command names
const Touched = struct { own: []const []const u8 = &.{}, foreign: []const []const u8 = &.{} };

fn touched(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, input: Input) !Touched {
    if (input.tool_input.command.len == 0) {
        const checkout = try std.process.currentPathAlloc(io, gpa);
        const path = below(checkout, input.tool_input.file_path) orelse return .{};
        return .{ .own = try gpa.dupe([]const u8, &.{path}) };
    }
    const ran_ms = input.duration_ms orelse return .{};
    const changed = try lints.changed_by_command(io, gpa, root, ran_ms);
    const me = try hold.current(io, gpa) orelse return .{ .own = changed };
    const split = try apart(gpa, changed, try hold.others(io, gpa, root, me));
    // lost only to a session that claimed one in this very moment: its next edit is refused
    const named = try named_in(gpa, input.tool_input.command, split.own);
    _ = try hold.claim(io, gpa, root, me, .{ .paths = named });
    return split;
}

/// the files a command names: the others that changed while it ran may be any session's
fn named_in(
    gpa: std.mem.Allocator,
    command: []const u8,
    paths: []const []const u8,
) ![]const []const u8 {
    var named: std.ArrayList([]const u8) = .empty;
    for (paths) |path| {
        const name = std.fs.path.basename(path);
        if (std.mem.indexOf(u8, command, name) != null) try named.append(gpa, path);
    }
    return named.items;
}

fn apart(
    gpa: std.mem.Allocator,
    paths: []const []const u8,
    others: []const hold.Session,
) !Touched {
    var own: std.ArrayList([]const u8) = .empty;
    var foreign: std.ArrayList([]const u8) = .empty;
    for (paths) |path| {
        const list = if (hold.holder_of(others, path) == null) &own else &foreign;
        try list.append(gpa, path);
    }
    return .{ .own = own.items, .foreign = foreign.items };
}

/// the hook protocol's way to put text before the model without calling the tool call failed
fn tell(out: *std.Io.Writer, text: []const u8) !void {
    try std.json.Stringify.value(.{
        .hookSpecificOutput = .{ .hookEventName = "PostToolUse", .additionalContext = text },
    }, .{}, out);
}

fn stop(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, input: Input) !void {
    if (input.stop_hook_active) return;
    // a page without its entry may be another session's, half made
    if ((try hold.others(io, gpa, root, try hold.current(io, gpa))).len > 0) return;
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
        const comm = try shell.proc_file(io, gpa, pid, "comm") orelse continue;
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
    input: Input,
    out: *std.Io.Writer,
) !void {
    const id = try hold.current(io, gpa);
    if (id) |me| {
        const before = try continued(io, gpa, root, input);
        try hold.begin(io, gpa, root, me, input.transcript_path, before);
    }
    try hand_over(io, gpa, root, id, input.source, out);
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

/// the session whose conversation goes on in this one (sent to the background, its window's process
/// stays): its transcript names the new session; a fork beside a running session is named nowhere
fn continued(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, input: Input) !?hold.Session {
    if (!std.mem.eql(u8, input.source, "fork") or input.session_id.len == 0) return null;
    const mark = try std.fmt.allocPrint(gpa, "\"continuedInSessionId\":\"{s}\"", .{
        input.session_id,
    });
    for (try hold.live(io, gpa, root)) |session| {
        if (session.transcript.len == 0) continue;
        const tail = context.tail_of(io, gpa, session.transcript) catch continue;
        if (std.mem.indexOf(u8, tail, mark) != null) return session;
    }
    return null;
}

/// a cleared session gets the handoff of its own name or job; a new one the unnamed text, only
/// when it alone waits and no other session is at work (else the user's first words say which
/// text this window is for); the rest are listed. a resumed or compacted session wrote its own:
/// it stays for the next
fn hand_over(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    id: ?hold.Id,
    source: []const u8,
    out: *std.Io.Writer,
) !void {
    const others = try hold.others(io, gpa, root, id);
    for (others) |other| {
        try out.writeAll("== another session at work: ");
        try hold.print(other, out);
    }
    if (!std.mem.eql(u8, source, "startup") and !std.mem.eql(u8, source, "clear")) return;
    if (id) |me| {
        const state = try hold.state_of(io, gpa, root, me);
        const own = if (state.name.len > 0) state.name else state.job;
        if (own.len > 0 and try handoff.give(io, gpa, root, own, out)) {
            return handoff.list(io, gpa, root, out);
        }
    }
    const names = try handoff.names(io, gpa, root);
    const only_unnamed = names.len == 1 and std.mem.eql(u8, names[0], handoff.unnamed);
    if (only_unnamed and others.len == 0) {
        _ = try handoff.give(io, gpa, root, handoff.unnamed, out);
    } else try handoff.list(io, gpa, root, out);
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

test "the unnamed handoff goes to a new session when it alone waits, a compacted one leaves it" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent/handoff");
    try tmp.dir.writeFile(io, .{ .sub_path = "agent/handoff/main.txt", .data = "the bats\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "agent/handoff/pages.txt", .data = "pages\n" });
    var buf: [512]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try hand_over(io, gpa, tmp.dir, null, "compact", &w);
    try std.testing.expectEqualStrings("", w.buffered());
    try hand_over(io, gpa, tmp.dir, null, "startup", &w);
    try std.testing.expect(std.mem.indexOf(u8, w.buffered(), "waiting: main: the bats\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, w.buffered(), "waiting: pages: pages\n") != null);

    try tmp.dir.deleteFile(io, "agent/handoff/pages.txt");
    try hand_over(io, gpa, tmp.dir, null, "startup", &w);
    try std.testing.expect(std.mem.endsWith(u8, w.buffered(), ")\nthe bats\n"));
}

test "continued: only the session whose transcript names this one" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const line = "{\"type\":\"continued-in\",\"continuedInSessionId\":\"new\"}\n{\"type\":\"x\"}\n";
    try tmp.dir.writeFile(io, .{ .sub_path = "old.jsonl", .data = line });
    const folder = try tmp.dir.realPathFileAlloc(io, ".", gpa);
    const transcript = try std.fs.path.join(gpa, &.{ folder, "old.jsonl" });
    const old = try hold.of_pid(io, gpa, std.os.linux.getpid());
    try hold.begin(io, gpa, tmp.dir, old.?, transcript, null);

    const fork: Input = .{ .session_id = "new", .source = "fork" };
    const found = (try continued(io, gpa, tmp.dir, fork)).?;
    try std.testing.expectEqual(old.?.pid, found.pid);
    const other: Input = .{ .session_id = "beside", .source = "fork" };
    try std.testing.expectEqual(null, try continued(io, gpa, tmp.dir, other));
}

test "apart: the other session's files, whatever part of the code it holds" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const other: hold.Session = .{ .pid = 1, .born = 1, .holds = &.{ hold.code, "agent/web/" } };
    const paths = [_][]const u8{ "src/a.zig", "agent/web/b.js", "agent/kb/x.txt", "agent/y.zig" };
    const split = try apart(arena.allocator(), &paths, &.{other});
    try std.testing.expectEqualDeep(@as([]const []const u8, paths[0..2]), split.foreign);
    try std.testing.expectEqualDeep(@as([]const []const u8, paths[2..]), split.own);
}

test "named_in: a file changed while a command ran is claimed only when the command names it" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const paths = [_][]const u8{ "agent/art/a/iron.py", "agent/art/b/drake.py" };
    const named = try named_in(arena.allocator(), "cd b && sed -i s/x/y/ drake.py", &paths);
    try std.testing.expectEqualDeep(@as([]const []const u8, paths[1..]), named);
}

test "below, tree_command_in: files of the checkout, commands over the whole tree" {
    try std.testing.expectEqualStrings("src/a.zig", below("/x/rpg", "/x/rpg/src/a.zig").?);
    try std.testing.expectEqual(null, below("/x/rpg", "/x/rpg2/src/a.zig"));
    try std.testing.expectEqual(null, below("/x/rpg", "/tmp/a.zig"));
    try std.testing.expect(tree_command_in("cd x && git stash -u") != null);
    try std.testing.expectEqual(null, tree_command_in("git status && git diff"));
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
