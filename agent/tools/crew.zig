//! crew: a headless claude for one job in a dir, capped in turns

// crew: a headless claude for one job, capped in turns (money only by --usd), when a subagent's
// context share or a tool-started job (critic, research, proof loop) pays. The job is a dir:
// task.txt in (the whole brief: the crew member knows nothing else), result.txt and meta.txt
// out (meta.txt: state running with the pid while it runs, then done or error, cost, turns;
// stop a job: kill -- -<pid>). run.jsonl: claude's stream-json events as they arrive, one line
// each, for the board (the main session never reads it). Sonnet by default; --opus only for
// hard work sonnet failed at.
// result.txt: the job's own when it wrote one (its final message then goes to final.txt).
// usage: zig run agent/tools/crew.zig -- <job dir> [--opus] [--usd n] [--turns n]
//        [--tools Read,Grep,Glob] [--sealed] [--lane name] [--entry id]
//   --lane: runs in ~/Documents/rpg-lanes/<name>, made from HEAD when missing (run from the main
//   checkout), with lane defaults (300 turns, writing tools); --entry: that open.json
//   entry turns running with its job and lane, made when missing.
//        crew check [dir]: every job (agent/crew and below) still marked running: alive and
//        for how long, or lost (its process gone, no end reported), its run.jsonl size and
//        the minutes since its last event (the user 2026-12-06: no cost caps, progress
//        checked without tokens)
//        crew watch [silent min]: a line only when a job starts, ends, gets lost, falls silent
//        past the minutes (default 15) or wakes again: a Monitor on it costs nothing meanwhile
// every job runs in auto permission mode: the same safety classifier as the main session
// decides each call (the user 2026-12-04: sub sessions are the same org wise)
//        crew judge ...: the art judge over cases, both orders (judge.zig)
// sealed: claude runs inside the job dir and reads only it. A job dir outside any git repo
// also keeps out the repo's context (its git log, CLAUDE.md, memory): critics need that, the
// log and commits carry the user's verdicts.
const std = @import("std");
const Io = std.Io;
const judge = @import("judge.zig");
const work = @import("work.zig");

pub const Opts = struct {
    model: []const u8 = "sonnet",
    usd: ?[]const u8 = null,
    turns: []const u8 = "30",
    tools: []const u8 = "Read,Grep,Glob",
    sealed: bool = false,
    lane: ?[]const u8 = null,
    entry: ?[]const u8 = null,
    cwd: ?[]const u8 = null,
};

const lanes_dir = "Documents/rpg-lanes";
const lane_turns = "300";
const lane_tools = "Read,Grep,Glob,Bash,Write,Edit,Monitor";

const rules =
    \\You are a crew member started by a tool, not talking to a person. Your whole brief is
    \\the prompt. Write files only where the brief allows, by default only inside the job
    \\dir named in it; scratch files only in the job dir, never in /tmp. Your final message is
    \\the result file: terse plain text, no markdown, findings first, then considered not done
    \\(every strategy that was possible and why not), then noticed (anything off you saw, even
    \\outside the job), then q (questions for the user: never ask anyone, never wait), then
    \\what you did not check. Jobs you start yourself go in crew/ inside
    \\your job dir; sum their results up in yours. Say when you are unsure instead of
    \\guessing. Answer in English. Context costs:
    \\read only the parts of files you need, cut long command output (build, test, logs)
    \\to its tail or a grep of the errors, never dump it whole. A long step (build, gate): run it
    \\in the foreground with a timeout up to 600000; if it moves to the background, wait with
    \\Monitor and an until loop, never sleep (sleep is blocked). Rewrite a file with Write or
    \\Edit, never by shell redirection over it (the permission check denies that). A denied
    \\or blocked call: never work around it; name the command and the reason first in your
    \\result.
;

pub const Result = struct {
    result: []const u8 = "",
    is_error: bool = false,
    total_cost_usd: f64 = 0,
    num_turns: u32 = 0,
    duration_ms: u64 = 0,
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 2) usage();
    var env = try init.environ_map.clone(arena);
    try env.put("AGENT_CREW", "1");
    if (std.mem.eql(u8, args[1], "judge")) return judge.run(io, arena, &env, args[2..]);
    if (std.mem.eql(u8, args[1], "check")) {
        var buf: [4096]u8 = undefined;
        var w = Io.File.stdout().writer(io, &buf);
        try check(io, arena, if (args.len > 2) args[2] else crew_dir, &w.interface);
        return w.interface.flush();
    }
    if (std.mem.eql(u8, args[1], "watch")) {
        const silent_min = if (args.len > 2) try std.fmt.parseInt(i64, args[2], 10) else 15;
        return watch(io, init.gpa, silent_min);
    }
    _ = std.os.linux.setpgid(0, 0);
    var opts = try parse(args[2..]);
    if (opts.lane) |lane| opts.cwd = try open_lane(io, arena, &env, lane);
    if (opts.entry) |id| try mark_running(io, arena, id, args[1], opts.lane);
    const parsed = try run_job(io, arena, &env, args[1], opts);
    if (parsed.is_error) std.process.exit(1);
}

pub fn run_job(
    io: Io,
    arena: std.mem.Allocator,
    env: *const std.process.Environ.Map,
    job: []const u8,
    opts: Opts,
) !Result {
    const root = Io.Dir.cwd();
    const task_path = try std.fs.path.join(arena, &.{ job, "task.txt" });
    const task = try root.readFileAlloc(io, task_path, arena, .unlimited);
    const absolute = opts.sealed or opts.cwd != null;
    const named = if (absolute) try root.realPathFileAlloc(io, job, arena) else job;
    const prompt = try std.fmt.allocPrint(arena, "job dir: {s}\n\n{s}", .{ named, task });
    const meta_path = try std.fs.path.join(arena, &.{ job, "meta.txt" });
    const pid = std.os.linux.getpid();
    try root.writeFile(io, .{
        .sub_path = meta_path,
        .data = try std.fmt.allocPrint(arena, "state running\nmodel {s}\npid {d}\nstarted {d}\n", .{
            opts.model, pid, Io.Timestamp.now(io, .real).toSeconds(),
        }),
    });
    const run_path = try std.fs.path.join(arena, &.{ job, "run.jsonl" });
    const stderr_path = try std.fs.path.join(arena, &.{ job, "stderr.tmp" });
    const run_file = try root.createFile(io, run_path, .{});
    defer run_file.close(io);
    const stderr_file = try root.createFile(io, stderr_path, .{});
    defer stderr_file.close(io);
    var child = try std.process.spawn(io, .{
        .argv = try argv(arena, opts, prompt),
        .environ_map = env,
        .cwd = if (opts.sealed)
            .{ .path = job }
        else if (opts.cwd) |w| .{ .path = w } else .inherit,
        .stdin = .ignore,
        .stdout = .pipe,
        .stderr = .{ .file = stderr_file },
    });
    defer child.kill(io);
    var stream: Stream = .{};
    var read_buf: [64 * 1024]u8 = undefined;
    var reader = child.stdout.?.reader(io, &read_buf);
    var offset: u64 = 0;
    while (true) {
        reader.interface.fill(1) catch break;
        const chunk = reader.interface.buffered();
        try run_file.writePositionalAll(io, chunk, offset);
        offset += chunk.len;
        try stream.feed(arena, chunk);
        reader.interface.toss(chunk.len);
        // a job that left background shells keeps claude alive after its result: done is done
        if (stream.result != null) break;
    }
    try stream.finish(arena);
    if (stream.result == null) _ = try child.wait(io);
    const parsed = stream.result orelse Result{
        .result = "no result event in run.jsonl",
        .is_error = true,
    };
    var stderr_buf: [4096]u8 = undefined;
    const stderr_text = root.readFile(io, stderr_path, &stderr_buf) catch "";
    root.deleteFile(io, stderr_path) catch {};
    // a job that kept its own result.txt keeps it (leopard-9 lost its log lines): the final
    // message goes beside it
    const result_path = try std.fs.path.join(arena, &.{ job, "result.txt" });
    const kept = if (root.access(io, result_path, .{})) |_| true else |_| false;
    const final_path = if (kept)
        try std.fs.path.join(arena, &.{ job, "final.txt" })
    else
        result_path;
    try root.writeFile(io, .{ .sub_path = final_path, .data = parsed.result });
    const state = if (parsed.is_error) "error" else "done";
    const stderr = std.mem.trim(u8, stderr_text, "\n");
    const meta = try std.fmt.allocPrint(
        arena,
        "state {s}\nmodel {s}\ncost_usd {d:.3}\nturns {d}\nsecs {d}\nended {d}\nstderr {s}\n",
        .{
            state,            opts.model,                parsed.total_cost_usd,
            parsed.num_turns, parsed.duration_ms / 1000, Io.Timestamp.now(io, .real).toSeconds(),
            stderr,
        },
    );
    try root.writeFile(io, .{ .sub_path = meta_path, .data = meta });
    std.debug.print("{s}: {s}, {d:.3} usd, {d} turns\n", .{
        job, state, parsed.total_cost_usd, parsed.num_turns,
    });
    return parsed;
}

pub const Stream = struct {
    line: std.ArrayList(u8) = .empty,
    too_long: bool = false,
    result: ?Result = null,

    const max_line = 16 << 20;
    const Event = struct {
        type: []const u8 = "",
        result: []const u8 = "",
        is_error: bool = false,
        total_cost_usd: f64 = 0,
        num_turns: u32 = 0,
        duration_ms: u64 = 0,
    };

    pub fn feed(self: *Stream, gpa: std.mem.Allocator, chunk: []const u8) !void {
        var rest = chunk;
        while (std.mem.indexOfScalar(u8, rest, '\n')) |at| {
            try self.append(gpa, rest[0..at]);
            try self.end_line(gpa);
            rest = rest[at + 1 ..];
        }
        try self.append(gpa, rest);
    }

    pub fn finish(self: *Stream, gpa: std.mem.Allocator) !void {
        try self.end_line(gpa);
    }

    fn append(self: *Stream, gpa: std.mem.Allocator, part: []const u8) !void {
        if (self.too_long) return;
        if (self.line.items.len + part.len > max_line) {
            self.too_long = true;
            self.line.clearRetainingCapacity();
            return;
        }
        try self.line.appendSlice(gpa, part);
    }

    fn end_line(self: *Stream, gpa: std.mem.Allocator) !void {
        defer {
            self.line.clearRetainingCapacity();
            self.too_long = false;
        }
        const text = std.mem.trim(u8, self.line.items, " \r");
        if (self.too_long or std.mem.indexOf(u8, text, "\"result\"") == null) return;
        const event = std.json.parseFromSliceLeaky(Event, gpa, text, .{
            .ignore_unknown_fields = true,
        }) catch return;
        if (!std.mem.eql(u8, event.type, "result")) return;
        self.result = .{
            .result = try gpa.dupe(u8, event.result),
            .is_error = event.is_error,
            .total_cost_usd = event.total_cost_usd,
            .num_turns = event.num_turns,
            .duration_ms = event.duration_ms,
        };
    }
};

fn feed_all(gpa: std.mem.Allocator, pieces: []const []const u8) !?Result {
    var stream: Stream = .{};
    for (pieces) |piece| try stream.feed(gpa, piece);
    try stream.finish(gpa);
    return stream.result;
}

test "stream: the result event is found however the bytes are cut" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const text =
        \\{"type":"system","subtype":"init","result":"x"}
        \\{"type":"assistant","message":{"content":[{"type":"text","text":"result"}]}}
        \\{"type":"result","subtype":"success","is_error":false,"duration_ms":125000,
        \\ "num_turns":7,"result":"done\nfine","total_cost_usd":0.5}
    ;
    const flat = try std.mem.replaceOwned(u8, arena.allocator(), text, ",\n \"num", ",\"num");
    var cut: usize = 0;
    while (cut <= flat.len) : (cut += 1) {
        const r = (try feed_all(arena.allocator(), &.{ flat[0..cut], flat[cut..] })).?;
        try std.testing.expectEqualStrings("done\nfine", r.result);
        try std.testing.expectEqual(@as(u32, 7), r.num_turns);
        try std.testing.expectEqual(@as(u64, 125000), r.duration_ms);
        try std.testing.expect(!r.is_error);
    }
}

test "stream: a partial last line, no newline, still parses at the end" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const r = (try feed_all(arena.allocator(), &.{
        "{\"type\":\"result\",\"result\":\"ok\",\"num_turns\":1}",
    })).?;
    try std.testing.expectEqualStrings("ok", r.result);
    const cut = try feed_all(arena.allocator(), &.{"{\"type\":\"result\",\"resu"});
    try std.testing.expect(cut == null);
}

test "stream: partial message events never pass for the result, a text saying result neither" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const r = try feed_all(arena.allocator(), &.{
        \\{"type":"stream_event","event":{"delta":{"type":"text_delta","text":"\"result\""}}}
        \\
        \\{"type":"result","result":"ok","num_turns":2}
        \\
    });
    try std.testing.expectEqual(@as(u32, 2), r.?.num_turns);
}

test "stream: an error result keeps is_error, no result event gives null" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const r = (try feed_all(arena.allocator(), &.{
        "{\"type\":\"result\",\"subtype\":\"error_max_turns\",\"is_error\":true,",
        "\"num_turns\":30,\"total_cost_usd\":1.25}\n",
    })).?;
    try std.testing.expect(r.is_error);
    try std.testing.expectEqual(@as(u32, 30), r.num_turns);
    try std.testing.expectEqualStrings("", r.result);
    const none = try feed_all(arena.allocator(), &.{
        "{\"type\":\"system\"}\n{\"type\":\"assistant\",\"x\":\"result\"}\nnot json result\n\n",
    });
    try std.testing.expect(none == null);
}

test "stream: a line over the cap is dropped, the next one still parses" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    var stream: Stream = .{};
    const big = try arena.allocator().alloc(u8, Stream.max_line / 2 + 1);
    @memset(big, 'a');
    try stream.feed(arena.allocator(), big);
    try stream.feed(arena.allocator(), big);
    try stream.feed(arena.allocator(), "\n{\"type\":\"result\",\"result\":\"after\"}\n");
    try std.testing.expectEqualStrings("after", stream.result.?.result);
}

pub const crew_dir = "agent/crew";

pub const Status = enum { running, silent, lost, done, failed };

pub const Job = struct {
    path: []const u8,
    status: Status,
    minutes: i64 = 0,
    quiet_minutes: i64 = 0,
    kb: u64 = 0,
    cost: []const u8 = "",
};

/// Every job under root_path with a meta.txt: running ones with their age, run.jsonl size and
/// the minutes since its last write; silent past silent_min, lost when the pid is gone.
pub fn scan(
    io: Io,
    gpa: std.mem.Allocator,
    root_path: []const u8,
    silent_min: i64,
) !std.ArrayList(Job) {
    var jobs: std.ArrayList(Job) = .empty;
    var dir = Io.Dir.cwd().openDir(io, root_path, .{ .iterate = true }) catch return jobs;
    defer dir.close(io);
    var walker = try dir.walk(gpa);
    defer walker.deinit();
    const now = Io.Timestamp.now(io, .real);
    while (try walker.next(io)) |e| {
        if (e.kind != .file or !std.mem.eql(u8, e.basename, "meta.txt")) continue;
        var buf: [512]u8 = undefined;
        const text = e.dir.readFile(io, e.basename, &buf) catch continue;
        const path = try gpa.dupe(u8, std.fs.path.dirname(e.path) orelse ".");
        if (!std.mem.startsWith(u8, text, "state running")) {
            const failed = std.mem.startsWith(u8, text, "state error");
            try jobs.append(gpa, .{
                .path = path,
                .status = if (failed) .failed else .done,
                .cost = try gpa.dupe(u8, meta_value(text, "cost_usd ") orelse "?"),
            });
            continue;
        }
        const pid = running_pid(text) orelse 0;
        var proc_buf: [32]u8 = undefined;
        const proc = try std.fmt.bufPrint(&proc_buf, "/proc/{d}", .{pid});
        const alive = pid > 0 and if (Io.Dir.accessAbsolute(io, proc, .{})) true else |_| false;
        const started = (try e.dir.statFile(io, e.basename, .{})).mtime;
        const run = e.dir.statFile(io, "run.jsonl", .{}) catch null;
        const last = if (run) |r| r.mtime else started;
        const quiet = @divTrunc(last.durationTo(now).toSeconds(), 60);
        try jobs.append(gpa, .{
            .path = path,
            .status = if (!alive) .lost else if (quiet >= silent_min) .silent else .running,
            .minutes = @divTrunc(started.durationTo(now).toSeconds(), 60),
            .quiet_minutes = quiet,
            .kb = if (run) |r| r.size / 1024 else 0,
        });
    }
    return jobs;
}

fn meta_value(meta: []const u8, key: []const u8) ?[]const u8 {
    var lines = std.mem.splitScalar(u8, meta, '\n');
    while (lines.next()) |line| if (std.mem.startsWith(u8, line, key)) return line[key.len..];
    return null;
}

pub fn print_job(out: *Io.Writer, root_path: []const u8, j: Job) !void {
    switch (j.status) {
        .running, .silent => try out.print(
            "crew {s}/{s}: {t} {d} min, last event {d} min ago, run.jsonl {d} kb\n",
            .{ root_path, j.path, j.status, j.minutes, j.quiet_minutes, j.kb },
        ),
        .lost => try out.print("crew {s}/{s}: lost, no end reported (pid gone)\n", .{
            root_path, j.path,
        }),
        .done, .failed => try out.print("crew {s}/{s}: {t}, {s} usd\n", .{
            root_path, j.path, j.status, j.cost,
        }),
    }
}

pub fn check(io: Io, gpa: std.mem.Allocator, root_path: []const u8, out: *Io.Writer) !void {
    const jobs = try scan(io, gpa, root_path, 15);
    for (jobs.items) |j| switch (j.status) {
        .running, .silent, .lost => try print_job(out, root_path, j),
        .done, .failed => {},
    };
}

const watch_ms = 30_000;

/// A line per job whose status changed since the last poll (new running jobs included), so a
/// Monitor on it stays silent and free while the jobs make progress.
fn watch(io: Io, gpa: std.mem.Allocator, silent_min: i64) !void {
    var buf: [4096]u8 = undefined;
    var w = Io.File.stdout().writer(io, &buf);
    var arenas = [2]std.heap.ArenaAllocator{ .init(gpa), .init(gpa) };
    var side: u1 = 0;
    var before = try scan(io, arenas[side].allocator(), crew_dir, silent_min);
    for (before.items) |j| if (j.status != .done and j.status != .failed) {
        try print_job(&w.interface, crew_dir, j);
    };
    try w.interface.flush();
    while (true) {
        try io.sleep(.fromMilliseconds(watch_ms), .awake);
        const next = &arenas[side +% 1];
        _ = next.reset(.retain_capacity);
        const after = try scan(io, next.allocator(), crew_dir, silent_min);
        for (after.items) |j| {
            const old = for (before.items) |b| {
                if (std.mem.eql(u8, b.path, j.path)) break b.status;
            } else null;
            if (changed(old, j.status)) try print_job(&w.interface, crew_dir, j);
        }
        try w.interface.flush();
        side +%= 1;
        before = after;
    }
}

/// A job seen for the first time counts only when it runs: old finished dirs stay quiet.
fn changed(old: ?Status, new: Status) bool {
    const was = old orelse return new != .done and new != .failed;
    return was != new;
}

test "watch: a status change or a new running job prints, old finished dirs do not" {
    try std.testing.expect(changed(null, .running));
    try std.testing.expect(!changed(null, .done));
    try std.testing.expect(!changed(.running, .running));
    try std.testing.expect(changed(.running, .silent));
    try std.testing.expect(changed(.silent, .running));
    try std.testing.expect(changed(.running, .done));
    try std.testing.expect(changed(.running, .lost));
}

test "meta_value reads a key's value" {
    const meta = "state done\nmodel opus\ncost_usd 1.250\nturns 4\n";
    try std.testing.expectEqualStrings("1.250", meta_value(meta, "cost_usd ").?);
    try std.testing.expectEqual(@as(?[]const u8, null), meta_value(meta, "pid "));
}

fn running_pid(meta: []const u8) ?i32 {
    return std.fmt.parseInt(i32, meta_value(meta, "pid ") orelse return null, 10) catch null;
}

test "running_pid reads the pid line of a running meta" {
    const meta = "state running\nmodel sonnet\npid 42\n";
    try std.testing.expectEqual(@as(?i32, 42), running_pid(meta));
    try std.testing.expectEqual(@as(?i32, null), running_pid("state done\ncost_usd 0.5\n"));
}

fn usage() noreturn {
    std.debug.print(
        "usage: crew <job dir> [--opus] [--usd n] [--turns n] [--tools a,b] [--sealed]\n" ++
            "       [--lane name] [--entry id]\n",
        .{},
    );
    std.process.exit(2);
}

/// The lane's worktree under ~/Documents/rpg-lanes, made from HEAD when missing; run from the
/// main checkout. A worktree git did not make is an error, never a silent cwd.
fn open_lane(
    io: Io,
    arena: std.mem.Allocator,
    env: *const std.process.Environ.Map,
    lane: []const u8,
) ![]const u8 {
    const home = env.get("HOME") orelse return error.NoHome;
    const path = try std.fs.path.join(arena, &.{ home, lanes_dir, lane });
    const src = try std.fs.path.join(arena, &.{ path, "src" });
    if (Io.Dir.cwd().access(io, src, .{})) |_| return path else |_| {}
    const made = try std.process.run(arena, io, .{
        .argv = &.{ "git", "worktree", "add", "--detach", path, "HEAD" },
    });
    Io.Dir.cwd().access(io, src, .{}) catch {
        std.debug.print("crew: git worktree add {s} failed: {s}\n", .{ path, made.stderr });
        return error.LaneNotMade;
    };
    return path;
}

/// The entry turns running with its job and lane, so the board shows it from the start; a
/// missing entry is made, titled by the brief's first line.
fn mark_running(
    io: Io,
    arena: std.mem.Allocator,
    id: []const u8,
    job: []const u8,
    lane: ?[]const u8,
) !void {
    const root = Io.Dir.cwd();
    const open = try work.load(work.Open, io, arena, root, work.open_path);
    const at = try work.now(io, arena);
    var entries: std.ArrayList(work.Entry) = .empty;
    try entries.appendSlice(arena, open.entries);
    const index = for (entries.items, 0..) |e, i| {
        if (std.mem.eql(u8, e.id, id)) break i;
    } else blk: {
        const task_path = try std.fs.path.join(arena, &.{ job, "task.txt" });
        const task = try root.readFileAlloc(io, task_path, arena, .unlimited);
        try entries.append(arena, .{
            .id = id,
            .title = entry_title(task),
            .state = .running,
            .at = at,
        });
        break :blk entries.items.len - 1;
    };
    const e = &entries.items[index];
    e.state = .running;
    e.at = at;
    e.job = std.fs.path.basename(job);
    if (lane) |l| e.lane = l;
    const sorted = try work.sorted(arena, .{ .entries = entries.items });
    try root.writeFile(io, .{ .sub_path = work.open_path, .data = try work.render(arena, sorted) });
}

/// The brief's first line without a leading "Job: ", cut to the worklog's title length.
pub fn entry_title(task: []const u8) []const u8 {
    const line = task[0 .. std.mem.indexOfScalar(u8, task, '\n') orelse task.len];
    const bare = if (std.mem.startsWith(u8, line, "Job: ")) line["Job: ".len..] else line;
    return bare[0..@min(bare.len, work.max_title)];
}

test "a made entry is titled by the brief's first line, cut to the title length" {
    try std.testing.expectEqualStrings("the board live", entry_title("Job: the board live\nmore"));
    const long = "Job: " ++ "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx" ++
        "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx";
    try std.testing.expectEqual(work.max_title, entry_title(long).len);
}

pub fn parse(args: []const []const u8) !Opts {
    var o: Opts = .{};
    var usd: ?[]const u8 = null;
    var turns: ?[]const u8 = null;
    var tools: ?[]const u8 = null;
    var i: usize = 0;
    while (i < args.len) : (i += 1) {
        const a = args[i];
        if (std.mem.eql(u8, a, "--opus")) {
            o.model = "opus";
            continue;
        }
        if (std.mem.eql(u8, a, "--sealed")) {
            o.sealed = true;
            continue;
        }
        if (i + 1 >= args.len) return error.MissingValue;
        i += 1;
        if (std.mem.eql(u8, a, "--usd")) {
            usd = args[i];
        } else if (std.mem.eql(u8, a, "--turns")) {
            turns = args[i];
        } else if (std.mem.eql(u8, a, "--tools")) {
            tools = args[i];
        } else if (std.mem.eql(u8, a, "--lane")) {
            o.lane = args[i];
        } else if (std.mem.eql(u8, a, "--entry")) {
            o.entry = args[i];
        } else return error.UnknownOption;
    }
    const lane = o.lane != null;
    o.usd = usd;
    o.turns = turns orelse if (lane) lane_turns else o.turns;
    o.tools = tools orelse if (lane) lane_tools else o.tools;
    return o;
}

fn tool_names(gpa: std.mem.Allocator, rules_list: []const u8) ![]const u8 {
    var names: std.ArrayList(u8) = .empty;
    var it = std.mem.splitScalar(u8, rules_list, ',');
    while (it.next()) |rule| {
        const name = rule[0 .. std.mem.indexOfScalar(u8, rule, '(') orelse rule.len];
        var seen = std.mem.splitScalar(u8, names.items, ',');
        const known = while (seen.next()) |n| {
            if (std.mem.eql(u8, n, name)) break true;
        } else false;
        if (known) continue;
        if (names.items.len > 0) try names.append(gpa, ',');
        try names.appendSlice(gpa, name);
    }
    return names.toOwnedSlice(gpa);
}

fn argv(gpa: std.mem.Allocator, o: Opts, prompt: []const u8) ![]const []const u8 {
    var out: std.ArrayList([]const u8) = .empty;
    try out.appendSlice(gpa, &.{
        "claude",               "-p",
        "--model",              o.model,
        "--output-format",      "stream-json",
        "--verbose",            "--include-partial-messages",
        "--max-turns",          o.turns,
        "--tools",              try tool_names(gpa, o.tools),
        "--allowedTools",       o.tools,
        "--permission-prompts", "none",
    });
    try out.appendSlice(gpa, &.{ "--permission-mode", "auto" });
    if (o.usd) |usd| try out.appendSlice(gpa, &.{ "--max-budget-usd", usd });
    try out.appendSlice(gpa, &.{
        "--no-session-persistence",
        "--append-system-prompt",
        rules,
        prompt,
    });
    return out.toOwnedSlice(gpa);
}

test "options: a lane writes with lane caps unless told otherwise" {
    const l = try parse(&.{ "--lane", "x", "--entry", "e", "--usd", "5" });
    try std.testing.expectEqualStrings("x", l.lane.?);
    try std.testing.expectEqualStrings("e", l.entry.?);
    try std.testing.expectEqualStrings("5", l.usd.?);
    try std.testing.expectEqualStrings(lane_turns, l.turns);
    try std.testing.expectEqualStrings(lane_tools, l.tools);
}

test "options: sonnet and read only by default, opus and caps on request" {
    const d = try parse(&.{});
    try std.testing.expectEqual(@as(?[]const u8, null), d.usd);
    try std.testing.expectEqual(@as(?[]const u8, null), (try parse(&.{ "--lane", "x" })).usd);
    try std.testing.expectEqualStrings("sonnet", d.model);
    try std.testing.expectEqualStrings("Read,Grep,Glob", d.tools);
    const o = try parse(&.{ "--opus", "--usd", "3", "--tools", "Read,Write", "--sealed" });
    try std.testing.expectEqualStrings("opus", o.model);
    try std.testing.expect(o.sealed and !d.sealed);
    try std.testing.expectEqualStrings("3", o.usd.?);
    try std.testing.expectError(error.MissingValue, parse(&.{"--usd"}));
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const a = try argv(arena.allocator(), o, "p");
    try std.testing.expectEqualStrings("p", a[a.len - 1]);
    var streamed = false;
    var persisted = false;
    for (a, 0..) |x, i| {
        if (std.mem.eql(u8, x, "--output-format")) {
            streamed = std.mem.eql(u8, a[i + 1], "stream-json");
        }
        if (std.mem.eql(u8, x, "--no-session-persistence")) persisted = true;
    }
    try std.testing.expect(streamed and persisted);
    var partial = false;
    for (a) |x| partial = partial or std.mem.eql(u8, x, "--include-partial-messages");
    try std.testing.expect(partial);
    const auto = for (a, 0..) |x, i| {
        if (std.mem.eql(u8, x, "--permission-mode")) break std.mem.eql(u8, a[i + 1], "auto");
    } else false;
    try std.testing.expect(auto);
}

test "tool names: patterns keep their rule for --allowedTools, names go to --tools once" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const rules_list = "Read,Edit,Bash(zig fmt:*),Bash(git diff:*),Grep";
    const names = try tool_names(arena.allocator(), rules_list);
    try std.testing.expectEqualStrings("Read,Edit,Bash,Grep", names);
    const o = try parse(&.{ "--tools", rules_list });
    const a = try argv(arena.allocator(), o, "p");
    for (a, 0..) |x, i| if (std.mem.eql(u8, x, "--tools")) {
        try std.testing.expectEqualStrings("Read,Edit,Bash,Grep", a[i + 1]);
    } else if (std.mem.eql(u8, x, "--allowedTools")) {
        try std.testing.expectEqualStrings(rules_list, a[i + 1]);
    };
}

test {
    std.testing.refAllDecls(@This());
}
