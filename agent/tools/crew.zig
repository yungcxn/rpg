// crew: a headless claude for one job, capped in turns and money, when a subagent's context
// share or a tool-started job (critic, research, proof loop) pays. The job is a dir:
// task.txt in (the whole brief: the crew member knows nothing else), result.txt and meta.txt
// out. Sonnet by default; --opus only for hard, quality critical work sonnet failed at.
// usage: zig run agent/tools/crew.zig -- <job dir> [--opus] [--usd n] [--turns n]
//        [--tools Read,Grep,Glob] [--sealed]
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
    \\the prompt. Write files only inside the job dir named in it. Your final message is
    \\the result file: terse plain text, no markdown, findings first, then what you did not
    \\check. Say when you are unsure instead of guessing. Answer in English.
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
    const parsed = try runJob(io, arena, &env, args[1], try parse(args[2..]));
    if (parsed.is_error) std.process.exit(1);
}

/// One job: task.txt in, result.txt and meta.txt out.
pub fn runJob(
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
    const meta = try std.fmt.allocPrint(
        arena,
        "model {s}\nerror {}\ncost_usd {d:.3}\nturns {d}\nsecs {d}\nstderr {s}\n",
        .{
            opts.model,       parsed.is_error,           parsed.total_cost_usd,
            parsed.num_turns, parsed.duration_ms / 1000, std.mem.trim(u8, r.stderr, "\n"),
        },
    );
    const meta_path = try std.fs.path.join(arena, &.{ job, "meta.txt" });
    try root.writeFile(io, .{ .sub_path = meta_path, .data = meta });
    std.debug.print("{s}: {s}, {d:.3} usd, {d} turns\n", .{
        job, if (parsed.is_error) "error" else "done", parsed.total_cost_usd, parsed.num_turns,
    });
    return parsed;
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

fn argv(gpa: std.mem.Allocator, o: Opts, prompt: []const u8) ![]const []const u8 {
    return gpa.dupe([]const u8, &.{
        "claude",                   "-p",
        "--model",                  o.model,
        "--output-format",          "json",
        "--max-turns",              o.turns,
        "--max-budget-usd",         o.usd,
        "--tools",                  o.tools,
        "--allowedTools",           o.tools,
        "--permission-prompts",     "none",
        "--no-session-persistence", "--append-system-prompt",
        rules,                      prompt,
    });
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
    const a = try argv(std.testing.allocator, o, "p");
    defer std.testing.allocator.free(a);
    try std.testing.expectEqualStrings("p", a[a.len - 1]);
}

test {
    std.testing.refAllDecls(@This());
}
