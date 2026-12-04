// crew: a headless claude for one job, capped in turns and money, when a subagent's context
// share or a tool-started job (critic, research, proof loop) pays. The job is a dir:
// task.txt in (the whole brief: the crew member knows nothing else), result.txt and meta.txt
// out (meta.txt: state running with the pid while it runs, then done or error, cost, turns;
// stop a job: kill -- -<pid>). Sonnet by default; --opus only for hard work sonnet failed at.
// usage: zig run agent/tools/crew.zig -- <job dir> [--opus] [--usd n] [--turns n]
//        [--tools Read,Grep,Glob] [--sealed]
//        crew check [dir]: every job (agent/crew and below) still marked running: alive and
//        for how long, or lost (its process gone, no end reported)
// every job runs in auto permission mode: the same safety classifier as the main session
// decides each call (the user 2026-12-04: sub sessions are the same org wise)
//        crew judge ...: the art judge over cases, both orders (judge.zig)
// sealed: claude runs inside the job dir and reads only it. A job dir outside any git repo
// also keeps out the repo's context (its git log, CLAUDE.md, memory): critics need that, the
// log and commits carry the user's verdicts.
const std = @import("std");
const Io = std.Io;
const judge = @import("judge.zig");

pub const Opts = struct {
    model: []const u8 = "sonnet",
    usd: []const u8 = "1",
    turns: []const u8 = "30",
    tools: []const u8 = "Read,Grep,Glob",
    sealed: bool = false,
};

// the crew member's frame: what holds for every job
const rules =
    \\You are a crew member started by a tool, not talking to a person. Your whole brief is
    \\the prompt. Write files only where the brief allows, by default only inside the job
    \\dir named in it; scratch files only in the job dir, never in /tmp. Your final message is
    \\the result file: terse plain text, no markdown, findings first, then noticed (anything
    \\off you saw, even outside the job), then q (questions for the user: never ask anyone,
    \\never wait), then what you did not check. Jobs you start yourself go in crew/ inside
    \\your job dir; sum their results up in yours. Say when you are unsure instead of
    \\guessing. Answer in English. Context costs:
    \\read only the parts of files you need, cut long command output (build, test, logs)
    \\to its tail or a grep of the errors, never dump it whole.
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
    // the project hooks are for the main session: a crew member skips them (hook.zig)
    var env = try init.environ_map.clone(arena);
    try env.put("AGENT_CREW", "1");
    if (std.mem.eql(u8, args[1], "judge")) return judge.run(io, arena, &env, args[2..]);
    if (std.mem.eql(u8, args[1], "check")) {
        var buf: [4096]u8 = undefined;
        var w = Io.File.stdout().writer(io, &buf);
        try check(io, arena, if (args.len > 2) args[2] else crew_dir, &w.interface);
        return w.interface.flush();
    }
    // its own process group, so kill -- -<pid> stops this job and its claude, nothing else
    _ = std.os.linux.setpgid(0, 0);
    const parsed = try run_job(io, arena, &env, args[1], try parse(args[2..]));
    if (parsed.is_error) std.process.exit(1);
}

/// One job: task.txt in, result.txt and meta.txt out.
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
    // sealed, claude starts inside the job dir: the brief names it by its whole path
    const named = if (opts.sealed) try root.realPathFileAlloc(io, job, arena) else job;
    const prompt = try std.fmt.allocPrint(arena, "job dir: {s}\n\n{s}", .{ named, task });
    const meta_path = try std.fs.path.join(arena, &.{ job, "meta.txt" });
    const pid = std.os.linux.getpid();
    try root.writeFile(io, .{
        .sub_path = meta_path,
        .data = try std.fmt.allocPrint(arena, "state running\nmodel {s}\npid {d}\nstarted {d}\n", .{
            opts.model, pid, Io.Timestamp.now(io, .real).toSeconds(),
        }),
    });
    const r = try std.process.run(arena, io, .{
        .argv = try argv(arena, opts, prompt),
        .environ_map = env,
        .cwd = if (opts.sealed) .{ .path = job } else .inherit,
    });
    const parsed = std.json.parseFromSliceLeaky(Result, arena, r.stdout, .{
        .ignore_unknown_fields = true,
    }) catch Result{ .result = r.stdout, .is_error = true };
    const result_path = try std.fs.path.join(arena, &.{ job, "result.txt" });
    try root.writeFile(io, .{ .sub_path = result_path, .data = parsed.result });
    const state = if (parsed.is_error) "error" else "done";
    const stderr = std.mem.trim(u8, r.stderr, "\n");
    const meta = try std.fmt.allocPrint(
        arena,
        "state {s}\nmodel {s}\ncost_usd {d:.3}\nturns {d}\nsecs {d}\nstderr {s}\n",
        .{
            state,            opts.model,                parsed.total_cost_usd,
            parsed.num_turns, parsed.duration_ms / 1000, stderr,
        },
    );
    try root.writeFile(io, .{ .sub_path = meta_path, .data = meta });
    std.debug.print("{s}: {s}, {d:.3} usd, {d} turns\n", .{
        job, state, parsed.total_cost_usd, parsed.num_turns,
    });
    return parsed;
}

pub const crew_dir = "agent/crew";

/// One line per job under `root_path` whose meta.txt still says running: alive with its
/// minutes since the start, or lost (its process gone, no end reported). Nothing when all
/// ended.
pub fn check(io: Io, gpa: std.mem.Allocator, root_path: []const u8, out: *Io.Writer) !void {
    var dir = Io.Dir.cwd().openDir(io, root_path, .{ .iterate = true }) catch return;
    defer dir.close(io);
    var walker = try dir.walk(gpa);
    defer walker.deinit();
    const now = Io.Timestamp.now(io, .real);
    while (try walker.next(io)) |e| {
        if (e.kind != .file or !std.mem.eql(u8, e.basename, "meta.txt")) continue;
        var buf: [512]u8 = undefined;
        const text = e.dir.readFile(io, e.basename, &buf) catch continue;
        if (!std.mem.startsWith(u8, text, "state running")) continue;
        const pid = running_pid(text) orelse 0;
        const job = std.fs.path.dirname(e.path) orelse ".";
        var proc_buf: [32]u8 = undefined;
        const proc = try std.fmt.bufPrint(&proc_buf, "/proc/{d}", .{pid});
        const alive = pid > 0 and if (Io.Dir.accessAbsolute(io, proc, .{})) true else |_| false;
        if (!alive) {
            try out.print("crew {s}/{s}: lost, no end reported (pid {d} gone)\n", .{
                root_path, job, pid,
            });
            continue;
        }
        const started = (try e.dir.statFile(io, e.basename, .{})).mtime;
        const minutes = @divTrunc(started.durationTo(now).toSeconds(), 60);
        try out.print("crew {s}/{s}: running {d} min (pid {d})\n", .{
            root_path, job, minutes, pid,
        });
    }
}

fn running_pid(meta: []const u8) ?i32 {
    var lines = std.mem.splitScalar(u8, meta, '\n');
    while (lines.next()) |line| {
        if (!std.mem.startsWith(u8, line, "pid ")) continue;
        return std.fmt.parseInt(i32, line["pid ".len..], 10) catch null;
    }
    return null;
}

test "running_pid reads the pid line of a running meta" {
    const meta = "state running\nmodel sonnet\npid 42\n";
    try std.testing.expectEqual(@as(?i32, 42), running_pid(meta));
    try std.testing.expectEqual(@as(?i32, null), running_pid("state done\ncost_usd 0.5\n"));
}

fn usage() noreturn {
    std.debug.print(
        "usage: crew <job dir> [--opus] [--usd n] [--turns n] [--tools a,b] [--sealed]\n",
        .{},
    );
    std.process.exit(2);
}

pub fn parse(args: []const []const u8) !Opts {
    var o: Opts = .{};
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
            o.usd = args[i];
        } else if (std.mem.eql(u8, a, "--turns")) {
            o.turns = args[i];
        } else if (std.mem.eql(u8, a, "--tools")) {
            o.tools = args[i];
        } else return error.UnknownOption;
    }
    return o;
}

// --tools takes tool names, --allowedTools the rules: "Read,Bash(zig fmt:*),Bash(git diff:*)"
// gives the names "Read,Bash" (each once) and the rules as written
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
        "--output-format",      "json",
        "--max-turns",          o.turns,
        "--max-budget-usd",     o.usd,
        "--tools",              try tool_names(gpa, o.tools),
        "--allowedTools",       o.tools,
        "--permission-prompts", "none",
    });
    try out.appendSlice(gpa, &.{ "--permission-mode", "auto" });
    try out.appendSlice(gpa, &.{
        "--no-session-persistence",
        "--append-system-prompt",
        rules,
        prompt,
    });
    return out.toOwnedSlice(gpa);
}

test "options: sonnet and read only by default, opus and caps on request" {
    const d = try parse(&.{});
    try std.testing.expectEqualStrings("sonnet", d.model);
    try std.testing.expectEqualStrings("Read,Grep,Glob", d.tools);
    const o = try parse(&.{ "--opus", "--usd", "3", "--tools", "Read,Write", "--sealed" });
    try std.testing.expectEqualStrings("opus", o.model);
    try std.testing.expect(o.sealed and !d.sealed);
    try std.testing.expectEqualStrings("3", o.usd);
    try std.testing.expectError(error.MissingValue, parse(&.{"--usd"}));
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const a = try argv(arena.allocator(), o, "p");
    try std.testing.expectEqualStrings("p", a[a.len - 1]);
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
