//! work: the worklog as json, jobs and their subs, sections, closing steps; lint in work/

// the fields and sections: agent/README.txt status; fmt keeps open.json in board order, so the
// board only groups it
const std = @import("std");
const debt = @import("debt.zig");
const store = @import("store.zig");
const shell = @import("shell.zig");
const hold = @import("session/hold.zig");
const lint = @import("work/lint.zig");
const history = @import("work/history.zig");

pub const open_path = "agent/open.json";
pub const max_title = 70;
pub const max_sub_title = 90;
pub const max_note = 90;
pub const max_notes = 3;
pub const pages_path = "agent/pages";

/// in urgency order: what waits on the user first, then what runs, then what is ready
pub const State = enum { review, waits, running, ready, idea, done };

/// a step of a job (the user 2026-12-09: follow ups are subjobs, worked in the same run); done
/// ones stay ticked until the job closes
pub const Sub = struct {
    id: []const u8,
    title: []const u8,
    state: State,
    notes: ?[]const []const u8 = null,
    page: ?[]const u8 = null,
};

/// one feature with every part it must reach; with subs its state is theirs (fmt derives it)
pub const Job = struct {
    id: []const u8,
    title: []const u8,
    topic: []const u8,
    state: State,
    at: []const u8,
    after: []const []const u8 = &.{},
    notes: []const []const u8 = &.{},
    page: ?[]const u8 = null,
    postponed: ?[]const u8 = null,
    est: ?u16 = null,
    // when the job began (the user 2026-12-09: "finishing first what was started - fully"):
    // set as it first runs or ticks a sub, handed on to the jobs a close names after "next: "
    begun: ?[]const u8 = null,
    subs: ?[]const Sub = null,
};

/// topics: their order is the priority (the user 2026-12-09: similar features sit together)
pub const Open = struct { topics: []const []const u8 = &.{}, jobs: []const Job = &.{} };

pub fn subs_of(job: Job) []const Sub {
    return job.subs orelse &.{};
}

/// a job's state: its own without subs, else the most urgent open sub's
pub fn derived(job: Job) State {
    const subs = subs_of(job);
    if (subs.len == 0) return job.state;
    var best: ?State = null;
    for (subs) |sub| {
        if (sub.state == .done) continue;
        if (best == null or @backingInt(sub.state) < @backingInt(best.?)) best = sub.state;
    }
    return best orelse .running;
}

fn ticked(job: Job) usize {
    var n: usize = 0;
    for (subs_of(job)) |sub| n += @intFromBool(sub.state == .done);
    return n;
}

const usage =
    \\usage: zig run agent/tool/work.zig -- lint | fmt | tree [--short] | now
    \\         | show [<id>]
    \\         | done <id> "<plain>" "<note>" (--shot <png>.. | --no-shot "<reason>")
    \\         | body <file> | committed
    \\  lint: the worklog and the agent docs (work/lint.zig, work/doc.zig); exit 1 on a problem
    \\  fmt: open.json in board order, debt.json and budgets.json pretty, one field a line
    \\  tree: the work tree (--short: the hook's view); now: the local time stamp
    \\  show: a job, or the job of a sub (that sub marked >), with its notes and page, its open
    \\        subs with theirs, the done ones as a count; no id: the job to work on, the first
    \\        of next with a step that does not wait on the user
    \\  done: ticks a sub or job off; the step waits in agent/pending.jsonl with the files
    \\        changed since the last step until the commit. plain: one sentence (120 chars) on
    \\        what changed for a reader who does not know the code; note: built in main,
    \\        answered, dropped, measurements; a judged step names "next: <id>" or "nothing to
    \\        build"; --shot: the step's images from zig build shot (agent/history/<id>-*,
    \\        100 KB at most); --no-shot: why none (nothing seen in game: perf, refactors, tools)
    \\  body: appends the pending steps to a commit message file (prepare-commit-msg)
    \\  committed: drops the pending steps HEAD's message holds (post-commit)
    \\
;

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    var buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &stdout.interface;
    defer out.flush() catch {};
    const root = std.Io.Dir.cwd();
    const cmd = if (args.len > 1) args[1] else "";
    const turn = if (writes(cmd)) try store.lock(io, root, "worklog") else null;
    defer if (turn) |file| file.close(io);
    if (std.mem.eql(u8, cmd, "now")) {
        try out.print("{s}\n", .{try store.now(io, arena)});
    } else if (std.mem.eql(u8, cmd, "tree")) {
        const short = args.len > 2 and std.mem.eql(u8, args[2], "--short");
        try tree(arena, try store.load(Open, io, arena, root, open_path), short, out);
    } else if (std.mem.eql(u8, cmd, "show") and args.len <= 3) {
        const open = try store.load(Open, io, arena, root, open_path);
        const id = if (args.len == 3) args[2] else null;
        show(arena, open, id, out) catch |err| switch (err) {
            error.UnknownId => {
                std.debug.print("work show: no open job or sub has the id {s}\n", .{id.?});
                return error.Failed;
            },
            else => return err,
        };
    } else if (std.mem.eql(u8, cmd, "fmt")) {
        try format(io, arena, root);
    } else if (std.mem.eql(u8, cmd, "done") and args.len >= 7) {
        const id = args[2];
        const flag = args[5];
        const no_shot = std.mem.eql(u8, flag, "--no-shot");
        if (no_shot and args.len != 7) return error.Usage;
        if (!no_shot and !std.mem.eql(u8, flag, "--shot")) return error.Usage;
        if (!no_shot) try check_shots(io, arena, root, id, args[6..]);
        var step = try finish(io, arena, root, id, args[3], args[4]);
        if (no_shot) step.no_shot = args[6];
        try record(io, arena, root, init.environ_map, step);
    } else if (std.mem.eql(u8, cmd, "body") and args.len == 3) {
        try history.append_body(io, arena, root, args[2]);
    } else if (std.mem.eql(u8, cmd, "committed")) {
        try history.drop_committed(io, arena, root);
    } else if (std.mem.eql(u8, cmd, "lint")) {
        const pages = root.openDir(io, pages_path, .{}) catch null;
        if (try lint.all(arena, io, root, pages, out) != 0) return error.Failed;
    } else return error.Usage;
}

/// the commands that read, change and write the worklog or the pending steps
fn writes(cmd: []const u8) bool {
    for ([_][]const u8{ "fmt", "done", "body", "committed" }) |name|
        if (std.mem.eql(u8, cmd, name)) return true;
    return false;
}

/// an after edge: the job, the job it waits on; unknown ids are skipped (lint names them)
const Edge = struct { job: usize, on: usize };

fn edges_of(gpa: std.mem.Allocator, jobs: []const Job) ![]Edge {
    var edges: std.ArrayList(Edge) = .empty;
    for (jobs, 0..) |job, i| for (job.after) |after| {
        try edges.append(gpa, .{ .job = i, .on = index_of(jobs, after) orelse continue });
    };
    return edges.items;
}

/// relaxes every edge until nothing changes; false when it never settles (a cycle) within
/// one pass more than there are jobs
fn propagate(edges: []const Edge, jobs: usize, relax: anytype) bool {
    for (0..jobs + 1) |_| {
        var changed = false;
        for (edges) |link| changed = relax.edge(link) or changed;
        if (!changed) return true;
    }
    return false;
}

const Levels = struct { level: []u8, cyclic: ?usize };

/// dependency depth per job: 0 (next) when its after list is empty, else one more than its
/// deepest after job; future work sorts by it. cyclic is the first job in or behind a cycle
pub fn levels(gpa: std.mem.Allocator, jobs: []const Job) !Levels {
    const level = try gpa.alloc(u8, jobs.len);
    @memset(level, 0);
    const Deeper = struct {
        level: []u8,
        fn edge(self: @This(), link: Edge) bool {
            if (self.level[link.on] + 1 <= self.level[link.job]) return false;
            self.level[link.job] = self.level[link.on] + 1;
            return true;
        }
    };
    const settles = propagate(try edges_of(gpa, jobs), jobs.len, Deeper{ .level = level });
    var cyclic: ?usize = null;
    if (!settles) for (level, 0..) |l, i| if (l > jobs.len) {
        cyclic = i;
        break;
    };
    return .{ .level = level, .cyclic = cyclic };
}

pub fn index_of(jobs: []const Job, id: []const u8) ?usize {
    for (jobs, 0..) |job, i| if (std.mem.eql(u8, job.id, id)) return i;
    return null;
}

/// where an id lives: a job, or a sub of a job
const Place = struct { job: usize, sub: ?usize };

pub fn find(jobs: []const Job, id: []const u8) ?Place {
    for (jobs, 0..) |job, i| {
        if (std.mem.eql(u8, job.id, id)) return .{ .job = i, .sub = null };
        for (subs_of(job), 0..) |sub, k| if (std.mem.eql(u8, sub.id, id))
            return .{ .job = i, .sub = k };
    }
    return null;
}

/// each job's line of work: its own begun, or the earliest begun of the jobs waiting on it, so
/// what a started job needs first sorts with it
fn work_lines(gpa: std.mem.Allocator, jobs: []const Job) ![]?[]const u8 {
    const begun = try gpa.alloc(?[]const u8, jobs.len);
    for (jobs, begun) |job, *b| b.* = job.begun;
    const Earlier = struct {
        begun: []?[]const u8,
        fn edge(self: @This(), link: Edge) bool {
            const mine = self.begun[link.job] orelse return false;
            const theirs = self.begun[link.on];
            if (theirs != null and std.mem.order(u8, mine, theirs.?) != .lt) return false;
            self.begun[link.on] = mine;
            return true;
        }
    };
    _ = propagate(try edges_of(gpa, jobs), jobs.len, Earlier{ .begun = begun });
    return begun;
}

/// the jobs settled (state derived from the subs, begun stamped, empty subs dropped) and in
/// board order: postponed last, then depth, begun jobs oldest first, what waits on the user,
/// topic order, state rank, time stamp, id; the estimate never sorts (the user 2026-12-09:
/// "dont prio with estimated time, prio with what was started")
pub fn sorted(gpa: std.mem.Allocator, open: Open) !Open {
    const jobs = try settled(gpa, open.jobs);
    const depth = try levels(gpa, jobs);
    if (depth.cyclic != null) return error.Cycle;
    const line = try work_lines(gpa, jobs);
    const idx = try gpa.alloc(usize, jobs.len);
    for (idx, 0..) |*x, i| x.* = i;
    const Ctx = struct {
        jobs: []const Job,
        topics: []const []const u8,
        level: []const u8,
        line: []const ?[]const u8,
        fn less(self: @This(), a: usize, b: usize) bool {
            const ja = self.jobs[a];
            const jb = self.jobs[b];
            const pa = ja.postponed != null;
            const pb = jb.postponed != null;
            if (pa != pb) return pb;
            if (self.level[a] != self.level[b]) return self.level[a] < self.level[b];
            const la = self.line[a];
            const lb = self.line[b];
            if ((la == null) != (lb == null)) return la != null;
            if (la != null) {
                const order = std.mem.order(u8, la.?, lb.?);
                if (order != .eq) return order == .lt;
            }
            const ua = on_user(ja.state);
            const ub = on_user(jb.state);
            if (ua != ub) return ua;
            const ta = topic_rank(self.topics, ja.topic);
            const tb = topic_rank(self.topics, jb.topic);
            if (ta != tb) return ta < tb;
            if (ja.state != jb.state) return @backingInt(ja.state) < @backingInt(jb.state);
            const order = std.mem.order(u8, ja.at, jb.at);
            if (order != .eq) return order == .lt;
            return std.mem.order(u8, ja.id, jb.id) == .lt;
        }
    };
    const ctx: Ctx = .{ .jobs = jobs, .topics = open.topics, .level = depth.level, .line = line };
    std.mem.sort(usize, idx, ctx, Ctx.less);
    const out = try gpa.alloc(Job, idx.len);
    for (idx, out) |i, *job| job.* = jobs[i];
    return .{ .topics = open.topics, .jobs = out };
}

pub fn on_user(state: State) bool {
    return state == .review or state == .waits;
}

pub fn topic_rank(topics: []const []const u8, topic: []const u8) usize {
    for (topics, 0..) |t_, i| if (std.mem.eql(u8, t_, topic)) return i;
    return topics.len;
}

/// a job with subs takes their state; a job begins (begun) as it first runs or ticks a sub
fn settled(gpa: std.mem.Allocator, jobs: []const Job) ![]Job {
    const out = try gpa.dupe(Job, jobs);
    for (out) |*job| {
        if (job.subs) |subs| if (subs.len == 0) {
            job.subs = null;
        };
        job.state = derived(job.*);
        if (job.begun == null and (job.state == .running or ticked(job.*) > 0)) job.begun = job.at;
    }
    return out;
}

// agent/web/board.html groups by the same rule in its section()
const Section = enum { next, future, postponed };

fn section(job: Job) Section {
    if (job.postponed != null) return .postponed;
    return if (job.after.len == 0) .next else .future;
}

/// one line a job: section, time stamp, state, topic, id, ticked/subs, title. short prints only
/// next jobs that wait on the user, run or have begun, each with its open subs that wait or
/// run, else its first open sub; then the first ready ids of next in order on one line (the
/// start hook)
pub fn tree(gpa: std.mem.Allocator, open: Open, short: bool, out: *std.Io.Writer) !void {
    const sort = try sorted(gpa, open);
    var ready: std.ArrayList([]const u8) = .empty;
    for (sort.jobs) |job| {
        const job_section = section(job);
        if (short) {
            if (job_section != .next or job.state == .idea) continue;
            if (job.state == .ready and job.begun == null) {
                if (ready.items.len < short_ready) try ready.append(gpa, job.id);
                continue;
            }
        }
        const subs = subs_of(job);
        try out.print("{s:<9} {s} {s:<7} {s} {s}", .{
            @tagName(job_section), job.at, @tagName(job.state), job.topic, job.id,
        });
        if (subs.len != 0) try out.print(" {d}/{d}", .{ ticked(job), subs.len });
        try out.print(": {s}\n", .{job.title});
        if (!short) continue;
        var said = false;
        for (subs) |sub| if (sub.state == .running or on_user(sub.state)) {
            try print_sub(out, sub);
            said = true;
        };
        if (!said) for (subs) |sub| if (sub.state != .done) {
            try print_sub(out, sub);
            break;
        };
    }
    if (ready.items.len == 0) return;
    try out.print("next ready: {s}\n", .{try std.mem.join(gpa, ", ", ready.items)});
}

fn print_sub(out: *std.Io.Writer, sub: Sub) !void {
    try out.print("  > {s:<7} {s}: {s}\n", .{ @tagName(sub.state), sub.id, sub.title });
}

const short_ready = 8;

/// one job in a few lines: its own fields, then every open sub with its notes and page; the sub
/// asked for is marked, a done one only then shown
fn show(gpa: std.mem.Allocator, open: Open, id: ?[]const u8, out: *std.Io.Writer) !void {
    const sort = try sorted(gpa, open);
    const place = if (id) |asked|
        find(sort.jobs, asked) orelse return error.UnknownId
    else
        Place{ .job = to_work_on(sort.jobs) orelse {
            try out.writeAll("no job of next to work on\n");
            return;
        }, .sub = null };
    const job = sort.jobs[place.job];
    const subs = subs_of(job);

    try out.print("{s} {s} {s} {s}, {s}: {s}\n", .{
        @tagName(section(job)), @tagName(job.state), job.topic, job.id, job.at, job.title,
    });
    for (job.after) |after| try out.print("    after {s}\n", .{after});
    if (job.postponed) |reason| try out.print("    postponed: {s}\n", .{reason});
    try print_notes(out, job.notes, job.page);
    if (subs.len == 0) return;

    try out.print("subs: {d} done, {d} open\n", .{ ticked(job), subs.len - ticked(job) });
    for (subs, 0..) |sub, i| {
        const asked = place.sub == i;
        if (sub.state == .done and !asked) continue;
        const mark: u8 = if (asked) '>' else '-';
        try out.print("{c} {s} {s}: {s}\n", .{ mark, @tagName(sub.state), sub.id, sub.title });
        try print_notes(out, sub.notes orelse &.{}, sub.page);
    }
}

fn print_notes(out: *std.Io.Writer, notes: []const []const u8, page: ?[]const u8) !void {
    for (notes) |note| try out.print("    {s}\n", .{note});
    if (page) |dir| try out.print("    page {s}/{s}\n", .{ pages_path, dir });
}

/// the first job of next, in board order, with a step that is no idea and not the user's turn
fn to_work_on(jobs: []const Job) ?usize {
    for (jobs, 0..) |job, i| {
        if (section(job) != .next) continue;
        if (job.subs == null and can_start(job.state)) return i;
        for (subs_of(job)) |sub| if (can_start(sub.state)) return i;
    }
    return null;
}

fn can_start(state: State) bool {
    return switch (state) {
        .running, .ready => true,
        .review, .waits, .idea, .done => false,
    };
}

fn format(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) !void {
    const open = try sorted(gpa, try store.load(Open, io, gpa, root, open_path));
    try root.writeFile(io, .{ .sub_path = open_path, .data = try store.render(gpa, open) });
    const turn = try store.lock(io, root, "debt");
    defer turn.close(io);
    const slow = try store.load(debt.Entries, io, gpa, root, debt.path);
    try root.writeFile(io, .{ .sub_path = debt.path, .data = try store.render(gpa, slow) });
    const budgets = try store.load(debt.Budgets, io, gpa, root, debt.budgets_path);
    try root.writeFile(io, .{
        .sub_path = debt.budgets_path,
        .data = try store.render(gpa, budgets),
    });
}

/// a sub is ticked done; the last open one closes its job; a job closes whole only when no sub
/// is open, or dropped with them; a closed job leaves open.json and every after list; returns
/// the step for record, its files and image still unset
pub fn finish(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    id: []const u8,
    plain: []const u8,
    how: []const u8,
) !history.Pending {
    const open = try store.load(Open, io, gpa, root, open_path);
    const place = find(open.jobs, id) orelse return error.UnknownId;
    const job = open.jobs[place.job];
    const state = if (place.sub) |k| subs_of(job)[k].state else job.state;
    const page = if (place.sub) |k| subs_of(job)[k].page else job.page;
    const plain_length = try std.unicode.utf8CountCodepoints(plain);
    if (plain_length == 0 or plain_length > history.max_plain) {
        const say = "work done {s}: the plain sentence has {d} chars, 1 to {d}\n";
        std.debug.print(say, .{ id, plain_length, history.max_plain });
        return error.PlainLength;
    }
    // a body holds a step's sentence and note one line each
    if (std.mem.indexOfScalar(u8, plain, '\n') != null or
        std.mem.indexOfScalar(u8, how, '\n') != null) return error.Newline;
    if (!follow_up_named(open.jobs, id, state, how)) {
        std.debug.print(
            "work done {s}: a judged job or sub names what gets built next: \"... next: <id>\" " ++
                "(an open job or sub) or \"nothing to build\" (the user 2026-12-07: never lose " ++
                "work)\n",
            .{id},
        );
        return error.FollowUpMissing;
    }
    const jobs = try gpa.dupe(Job, open.jobs);
    var closing = place.sub == null;
    if (place.sub) |k| {
        const subs = try gpa.dupe(Sub, subs_of(job));
        subs[k].state = .done;
        // an answered page leaves with its review (the lint keeps a page only on review)
        subs[k].page = null;
        jobs[place.job].subs = subs;
        if (jobs[place.job].begun == null) jobs[place.job].begun = job.at;
        closing = ticked(jobs[place.job]) == subs.len;
    } else if (ticked(job) != subs_of(job).len and !std.mem.startsWith(u8, how, "dropped")) {
        const say = "work done {s}: open subs left; tick them or close \"dropped ...\"\n";
        std.debug.print(say, .{id});
        return error.OpenSubs;
    }
    const began = job.begun orelse job.at;
    var keep: std.ArrayList(Job) = .empty;
    for (jobs, 0..) |other, i| {
        if (closing and i == place.job) continue;
        var copy = other;
        if (copy.begun == null and names_next(how, other.id)) copy.begun = began;
        var after: std.ArrayList([]const u8) = .empty;
        for (other.after) |waits_on| {
            if (!closing or !std.mem.eql(u8, waits_on, job.id)) try after.append(gpa, waits_on);
        }
        copy.after = after.items;
        try keep.append(gpa, copy);
    }
    const updated = try sorted(gpa, .{ .topics = open.topics, .jobs = keep.items });
    try root.writeFile(io, .{ .sub_path = open_path, .data = try store.render(gpa, updated) });
    // pages stay out of the history: answered steps go now, the dir once its pick is built
    if (page) |dir| {
        const say = "work done {s}: its page {s}/{s}: trash the answered steps now, the whole " ++
            "dir once its pick is built (playbooks/review.txt)\n";
        std.debug.print(say, .{ id, pages_path, dir });
    }
    return .{
        .at = try store.now(io, gpa),
        .id = id,
        .job = job.id,
        .job_title = job.title,
        .plain = plain,
        .note = how,
        .closes = closing,
    };
}

/// the step's images: in agent/history, named for the step, frames native, 100 KB together
fn check_shots(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    id: []const u8,
    paths: []const []const u8,
) !void {
    var bytes: usize = 0;
    for (paths) |path| {
        const name = std.fs.path.basename(path);
        const folder = std.fs.path.dirname(path) orelse "";
        const image = history.image_of(name);
        const named = image != null and std.mem.eql(u8, image.?.id, id);
        if (!named or !std.mem.eql(u8, folder, history.history_dir)) {
            const say = "work done {s}: {s} is no image of this step (zig build shot -- {s})\n";
            std.debug.print(say, .{ id, path, id });
            return error.Failed;
        }
        const png = try root.readFileAlloc(io, path, gpa, .unlimited);
        if (history.image_problem(name, try shell.png_size(png))) |problem| {
            std.debug.print("work done {s}: {s}: {s}\n", .{ id, path, problem });
            return error.Failed;
        }
        bytes += png.len;
    }
    if (bytes > history.max_step_bytes) {
        const say = "work done {s}: the images are {d} KB, at most {d}: crop or fewer frames\n";
        std.debug.print(say, .{ id, bytes / 1024, history.max_step_bytes / 1024 });
        return error.Failed;
    }
}

/// the step joins agent/pending.jsonl with the files this session changed since its step before
/// (or HEAD); a closed job's claims go
fn record(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    env: *const std.process.Environ.Map,
    step: history.Pending,
) !void {
    const lines = try history.load_pending(io, gpa, root);
    const me = try hold.current(io, gpa);
    var line = step;
    if (me) |id| line.by = try std.fmt.allocPrint(gpa, "{d}-{d}", .{ id.pid, id.born });
    const before = history.last_tree(lines, line.by);
    // open.json is ticked already: a failed snapshot keeps the step, without its files
    if (history.snapshot(io, gpa, root, env, before)) |snap| {
        line.tree = snap.tree;
        const others = try hold.others(io, gpa, root, me);
        line.files = try history.own_files(gpa, snap.files, lines, line.by, others);
    } else |err| {
        std.debug.print("work done {s}: no file list ({s})\n", .{ step.id, @errorName(err) });
    }
    const all = try std.mem.concat(gpa, history.Pending, &.{ lines, &.{line} });
    try history.save_pending(io, gpa, root, all);
    const id = me orelse return;
    const state = try hold.state_of(io, gpa, root, id);
    if (step.closes and std.mem.eql(u8, state.job, step.job)) try hold.drop(io, gpa, root, id);
}

/// the ids a close names after "next: "
fn next_ids(how: []const u8) std.mem.TokenIterator(u8, .any) {
    const marker = "next: ";
    const start = if (std.mem.indexOf(u8, how, marker)) |i| i + marker.len else how.len;
    return std.mem.tokenizeAny(u8, how[start..], ", );");
}

fn names_next(how: []const u8, id: []const u8) bool {
    var ids = next_ids(how);
    while (ids.next()) |named| if (std.mem.eql(u8, named, id)) return true;
    return false;
}

/// a review or waits job or sub, or any close by answer, names its follow up: "next: <id>"
/// with an open job or sub other than itself, or "nothing to build"; built work needs neither
fn follow_up_named(jobs: []const Job, id: []const u8, state: State, how: []const u8) bool {
    const by_answer = std.mem.startsWith(u8, how, "answered");
    if (!by_answer and !on_user(state)) return true;
    if (std.mem.indexOf(u8, how, "nothing to build") != null) return true;
    if (std.mem.indexOf(u8, how, "next: ") == null) return false;
    var ids = next_ids(how);
    var named = false;
    while (ids.next()) |next_id| {
        if (std.mem.eql(u8, next_id, id)) return false;
        if (find(jobs, next_id) == null) return false;
        named = true;
    }
    return named;
}

const t = std.testing;

/// a job for the tests here and in work/lint.zig
pub fn job_of(id: []const u8, after: []const []const u8) Job {
    return .{
        .id = id,
        .title = "t",
        .topic = "a",
        .state = .idea,
        .at = "2026-12-05 00:00",
        .after = after,
    };
}

pub fn sub_of(id: []const u8, state: State) Sub {
    return .{ .id = id, .title = "s", .state = state };
}

fn expect_ids(jobs: []const Job, want: []const []const u8) !void {
    try t.expectEqual(want.len, jobs.len);
    for (want, jobs) |id, job| try t.expectEqualStrings(id, job.id);
}

test "levels: a dependency is one level deeper than its deepest after" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const jobs = [_]Job{
        job_of("c", &.{ "a", "b" }), job_of("a", &.{}), job_of("b", &.{"a"}), job_of("d", &.{}),
    };
    const depths = try levels(arena.allocator(), &jobs);
    try t.expectEqualSlices(u8, &.{ 2, 0, 1, 0 }, depths.level);
    try t.expect(depths.cyclic == null);
    const cyc = [_]Job{ job_of("a", &.{"b"}), job_of("b", &.{"a"}), job_of("c", &.{"zz"}) };
    const cyclic_depths = try levels(arena.allocator(), &cyc);
    try t.expect(cyclic_depths.cyclic != null and cyclic_depths.cyclic.? < 2);
    try t.expectEqual(0, cyclic_depths.level[2]);
}

test "sorted: begun first, then the user's waits, topic order, state; never the estimate" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var jobs = [_]Job{
        job_of("late-topic", &.{}), job_of("early", &.{}),  job_of("asks", &.{}),
        job_of("begun", &.{}),      job_of("needed", &.{}), job_of("rest", &.{"needed"}),
    };
    jobs[0].topic = "b";
    jobs[0].state = .ready;
    jobs[1].est = 300;
    jobs[2].topic = "b";
    jobs[2].state = .waits;
    jobs[3].topic = "b";
    jobs[3].begun = "2";
    jobs[4].topic = "b";
    jobs[5].begun = "1";
    const out = try sorted(arena.allocator(), .{ .topics = &.{ "a", "b" }, .jobs = &jobs });
    try expect_ids(out.jobs, &.{ "needed", "begun", "asks", "early", "late-topic", "rest" });
}

test "settled: subs set the job's state, a tick begins it, empty subs go" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var jobs = [_]Job{ job_of("a", &.{}), job_of("b", &.{}), job_of("c", &.{}) };
    jobs[0].subs = &.{ sub_of("a1", .done), sub_of("a2", .review), sub_of("a3", .running) };
    jobs[1].state = .running;
    jobs[2].subs = &.{};
    const out = try settled(arena.allocator(), &jobs);
    try t.expectEqual(.review, out[0].state);
    try t.expectEqualStrings(jobs[0].at, out[0].begun.?);
    try t.expectEqualStrings(jobs[1].at, out[1].begun.?);
    try t.expect(out[2].subs == null and out[2].begun == null);
}

test "tree: one line a job with its ticks; short shows the open sub of what runs" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var jobs = [_]Job{
        job_of("b", &.{"a"}), job_of("p", &.{}), job_of("a", &.{}), job_of("z", &.{}),
    };
    jobs[1].postponed = "later";
    jobs[3].at = "2026-12-04 09:00";
    jobs[2].subs = &.{ sub_of("a1", .done), sub_of("a2", .ready) };
    var buf: [1024]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const open: Open = .{ .topics = &.{"a"}, .jobs = &jobs };
    try tree(gpa, open, false, &w);
    const want =
        "next      2026-12-05 00:00 ready   a a 1/2: t\n" ++
        "next      2026-12-04 09:00 idea    a z: t\n" ++
        "future    2026-12-05 00:00 idea    a b: t\n" ++
        "postponed 2026-12-05 00:00 idea    a p: t\n";
    try t.expectEqualStrings(want, w.buffered());
    w = .fixed(&buf);
    jobs[3].state = .ready;
    try tree(gpa, open, true, &w);
    const short =
        "next      2026-12-05 00:00 ready   a a 1/2: t\n" ++
        "  > ready   a2: s\n" ++
        "next ready: z\n";
    try t.expectEqualStrings(short, w.buffered());
}

test "show: a job with its open subs, a sub marked in its job, no id the job to work on" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var jobs = [_]Job{ job_of("a", &.{}), job_of("b", &.{}), job_of("c", &.{"b"}) };
    jobs[0].state = .waits;
    jobs[1].notes = &.{"why b"};
    var page = sub_of("b2", .review);
    page.page = "2026-12-05-bow-1";
    var noted = sub_of("b3", .ready);
    noted.notes = &.{ "one", "two" };
    jobs[1].subs = &.{ sub_of("b1", .done), page, noted };
    const open: Open = .{ .topics = &.{"a"}, .jobs = &jobs };
    var buf: [1024]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const head =
        "next review a b, 2026-12-05 00:00: t\n" ++
        "    why b\n" ++
        "subs: 1 done, 2 open\n";
    const second = " review b2: s\n    page agent/pages/2026-12-05-bow-1\n";
    const third = " ready b3: s\n    one\n    two\n";
    try show(gpa, open, null, &w);
    try t.expectEqualStrings(head ++ "-" ++ second ++ "-" ++ third, w.buffered());
    w = .fixed(&buf);
    try show(gpa, open, "b3", &w);
    try t.expectEqualStrings(head ++ "-" ++ second ++ ">" ++ third, w.buffered());
    w = .fixed(&buf);
    try show(gpa, open, "b1", &w);
    try t.expectEqualStrings(head ++ "> done b1: s\n-" ++ second ++ "-" ++ third, w.buffered());
    w = .fixed(&buf);
    try show(gpa, open, "c", &w);
    try t.expectEqualStrings("future idea a c, 2026-12-05 00:00: t\n    after b\n", w.buffered());
    try t.expectError(error.UnknownId, show(gpa, open, "gone", &w));
}

test "render: one field a line, null fields left out, round trip" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var j = job_of("a", &.{});
    j.notes = &.{"n"};
    j.subs = &.{sub_of("a1", .ready)};
    const text = try store.render(gpa, Open{ .topics = &.{"a"}, .jobs = &.{j} });
    const want =
        \\{
        \\  "topics": [
        \\    "a"
        \\  ],
        \\  "jobs": [
        \\    {
        \\      "id": "a",
        \\      "title": "t",
        \\      "topic": "a",
        \\      "state": "idea",
        \\      "at": "2026-12-05 00:00",
        \\      "after": [],
        \\      "notes": [
        \\        "n"
        \\      ],
        \\      "subs": [
        \\        {
        \\          "id": "a1",
        \\          "title": "s",
        \\          "state": "ready"
        \\        }
        \\      ]
        \\    }
        \\  ]
        \\}
        \\
    ;
    try t.expectEqualStrings(want, text);
    const back = try std.json.parseFromSliceLeaky(Open, gpa, text, .{});
    try t.expectEqualStrings("a1", subs_of(back.jobs[0])[0].id);
}

test "done ticks a sub, the last tick closes the job and frees the after lists" {
    const io = t.io;
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent");
    var jobs = [_]Job{ job_of("a", &.{}), job_of("b", &.{"a"}) };
    jobs[0].subs = &.{ sub_of("a1", .ready), sub_of("a2", .ready) };
    const open: Open = .{ .topics = &.{"a"}, .jobs = &jobs };
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = try store.render(gpa, open) });
    const said = "the bow shines";
    try t.expectError(error.OpenSubs, finish(io, gpa, tmp.dir, "a", said, "built in main"));
    try t.expectError(error.PlainLength, finish(io, gpa, tmp.dir, "a1", "", "built in main"));
    try t.expectError(error.Newline, finish(io, gpa, tmp.dir, "a1", said, "built\nin main"));
    const first = try finish(io, gpa, tmp.dir, "a1", said, "built in main");
    try t.expect(!first.closes and std.mem.eql(u8, first.job, "a"));
    var now_open = try store.load(Open, io, gpa, tmp.dir, open_path);
    try t.expectEqual(.done, subs_of(now_open.jobs[0])[0].state);
    try t.expect(now_open.jobs[0].begun != null);
    const last = try finish(io, gpa, tmp.dir, "a2", said, "built in main");
    try t.expect(last.closes);
    now_open = try store.load(Open, io, gpa, tmp.dir, open_path);
    try expect_ids(now_open.jobs, &.{"b"});
    try t.expectEqual(0, now_open.jobs[0].after.len);
    try t.expectError(error.UnknownId, finish(io, gpa, tmp.dir, "a", said, "x"));
    const job = try finish(io, gpa, tmp.dir, "b", said, "dropped: gone");
    try t.expect(job.closes and std.mem.eql(u8, job.job, "b"));
}

test "done: a judged job or sub names its follow up or says nothing to build" {
    var jobs = [_]Job{ job_of("job", &.{}), job_of("build", &.{}) };
    jobs[0].subs = &.{ sub_of("page", .review), sub_of("sound", .ready) };
    try t.expect(!follow_up_named(&jobs, "page", .review, "answered: nice"));
    try t.expect(!follow_up_named(&jobs, "page", .review, "built in main"));
    try t.expect(!follow_up_named(&jobs, "page", .review, "answered: nice; next: gone"));
    try t.expect(!follow_up_named(&jobs, "page", .review, "answered: nice; next: page"));
    try t.expect(follow_up_named(&jobs, "page", .review, "answered: nice; next: sound"));
    try t.expect(follow_up_named(&jobs, "page", .review, "built in main; next: build, sound"));
    try t.expect(follow_up_named(&jobs, "page", .review, "answered: nothing to build"));
    try t.expect(!follow_up_named(&jobs, "build", .ready, "answered: q settled"));
    try t.expect(follow_up_named(&jobs, "build", .ready, "built in main"));
    try t.expect(names_next("answered: yes; next: a, b", "b"));
    try t.expect(!names_next("answered; next: ab", "b"));
}

test {
    _ = lint;
    _ = history;
}
