//! work: the worklog as json, jobs and their subs, sections, done history and debt
// FIXME: 936 lines of four things: the worklog model (types, derived, sorted, levels), its
// commands (tree, fmt, done), lint (~180 lines) and ~280 lines of tests; per the x/ rule
// work.zig + work/ (lint.zig at least)

// open.json holds the topics (their order the priority) and the
// jobs (id, topic, state, after, notes, subs) in three sections: next (after empty), future
// work (waits on another job), postponed; fmt keeps the file in board order, so the board only
// groups it. done.jsonl is the finished history
// (100 lines); debt.json and budgets.json are the slow runtimes. Pretty printed, one field a
// line, so diffs stay small.
// usage: zig run agent/tools/work.zig -- lint | fmt | tree [--short] | done <id> <how> | now
const std = @import("std");
const docs = @import("work/docs.zig");

pub const open_path = "agent/open.json";
pub const done_path = "agent/done.jsonl";
pub const debt_path = "agent/debt.json";
pub const budgets_path = "agent/budgets.json";
pub const max_done = 100;
pub const max_title = 70;
const max_note = 90;
const max_notes = 3;
pub const pages_path = "agent/pages";

pub const State = enum { idea, ready, running, review, waits, done };

/// A step of a job (the user 2026-12-09: follow ups are subjobs, worked in the same run); done
/// ones stay ticked until the job closes.
pub const Sub = struct {
    id: []const u8,
    title: []const u8,
    state: State,
    notes: ?[]const []const u8 = null,
    page: ?[]const u8 = null,
};

/// One feature with every part it must reach; with subs its state is theirs (fmt derives it).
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

/// A job's state: its own without subs, else the most urgent open sub's.
pub fn derived(job: Job) State {
    const subs = subs_of(job);
    if (subs.len == 0) return job.state;
    var best: ?State = null;
    for (subs) |s| {
        if (s.state == .done) continue;
        if (best == null or rank(s.state) < rank(best.?)) best = s.state;
    }
    return best orelse .running;
}

pub fn ticked(job: Job) usize {
    var n: usize = 0;
    for (subs_of(job)) |s| n += @intFromBool(s.state == .done);
    return n;
}

pub const Done = struct { at: []const u8, id: []const u8, title: []const u8, how: []const u8 };

// FIXME: debt.json and budgets.json types (and load, render, now) live in the worklog tool so
// debt.zig and hook.zig import work.zig for them: the debt types into debt.zig, the json load
// and render into a small store file all three share
pub const DebtEntry = struct {
    at: []const u8,
    secs: ?f64 = null,
    budget: ?f64 = null,
    cmd: ?[]const u8 = null,
    what: ?[]const u8 = null,
    note: []const u8 = "",
};
pub const Debt = struct { entries: []const DebtEntry = &.{} };

pub const BudgetLine = struct { prefix: []const u8, secs: u32 };
pub const Budgets = struct { budgets: []const BudgetLine = &.{} };

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    var buf: [4096]u8 = undefined;
    var fw = std.Io.File.stdout().writer(io, &buf);
    const out = &fw.interface;
    defer out.flush() catch {};
    const root = std.Io.Dir.cwd();
    const cmd = if (args.len > 1) args[1] else "";
    if (std.mem.eql(u8, cmd, "now")) {
        try out.print("{s}\n", .{try now(io, arena)});
    } else if (std.mem.eql(u8, cmd, "tree")) {
        const short = args.len > 2 and std.mem.eql(u8, args[2], "--short");
        try tree(arena, try load(Open, io, arena, root, open_path), short, out);
    } else if (std.mem.eql(u8, cmd, "fmt")) {
        try format(io, arena, root);
    } else if (std.mem.eql(u8, cmd, "done") and args.len == 4) {
        try finish(io, arena, root, args[2], args[3]);
    } else if (std.mem.eql(u8, cmd, "lint")) {
        const pages = root.openDir(io, pages_path, .{}) catch null;
        if (try lint(arena, io, root, pages, out) != 0) {
            try out.flush();
            std.process.exit(1);
        }
    } else {
        const usage = "usage: work lint | fmt | tree [--short] | done <id> <how> | now\n";
        std.debug.print(usage, .{});
        std.process.exit(2);
    }
}

/// The local time stamp "YYYY-MM-DD HH:MM" (std has no time zones: the date tool knows).
pub fn now(io: std.Io, gpa: std.mem.Allocator) ![]const u8 {
    const r = try std.process.run(gpa, io, .{ .argv = &.{ "date", "+%Y-%m-%d %H:%M" } });
    return std.mem.trimEnd(u8, r.stdout, "\n");
}

pub fn load(
    comptime T: type,
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    path: []const u8,
) !T {
    const text = try root.readFileAlloc(io, path, gpa, .unlimited);
    return std.json.parseFromSliceLeaky(T, gpa, text, .{});
}

/// Pretty json, one field a line, a final newline.
pub fn render(gpa: std.mem.Allocator, value: anytype) ![]u8 {
    const body = try std.json.Stringify.valueAlloc(gpa, value, .{
        .whitespace = .indent_2,
        .emit_null_optional_fields = false,
    });
    return std.mem.concat(gpa, u8, &.{ body, "\n" });
}

/// Dependency depth per job: 0 (next) when its after list is empty, else one more than its
/// deepest after job; future work sorts by it. Unknown ids are skipped (lint names them).
/// cyclic is the first job in or behind a cycle.
// FIXME: levels, Levels, Place, find, work_lines, sorted, settled, section, follow_up_named,
// appended, derived and ticked are pub with no reader outside this file: private
pub const Levels = struct { level: []u8, cyclic: ?usize };

pub fn levels(gpa: std.mem.Allocator, jobs: []const Job) !Levels {
    const lv = try gpa.alloc(u8, jobs.len);
    @memset(lv, 0);
    var changed = true;
    var pass: usize = 0;
    while (changed and pass <= jobs.len) : (pass += 1) {
        changed = false;
        for (jobs, 0..) |job, i| for (job.after) |a| {
            const j = index_of(jobs, a) orelse continue;
            if (lv[j] + 1 > lv[i]) {
                lv[i] = lv[j] + 1;
                changed = true;
            }
        };
    }
    var cyclic: ?usize = null;
    if (changed) for (lv, 0..) |l, i| if (l > jobs.len) {
        cyclic = i;
        break;
    };
    return .{ .level = lv, .cyclic = cyclic };
}

fn index_of(jobs: []const Job, id: []const u8) ?usize {
    for (jobs, 0..) |job, i| if (std.mem.eql(u8, job.id, id)) return i;
    return null;
}

/// Where an id lives: a job, or a sub of a job.
pub const Place = struct { job: usize, sub: ?usize };

pub fn find(jobs: []const Job, id: []const u8) ?Place {
    for (jobs, 0..) |job, i| {
        if (std.mem.eql(u8, job.id, id)) return .{ .job = i, .sub = null };
        for (subs_of(job), 0..) |s, k| if (std.mem.eql(u8, s.id, id))
            return .{ .job = i, .sub = k };
    }
    return null;
}

// FIXME: the same fixed point loop over the after lists as levels above (passes up to
// jobs.len, index_of per edge): one propagate over the after graph both use
/// Each job's line of work: its own begun, or the earliest begun of the jobs waiting on it, so
/// what a started job needs first sorts with it.
pub fn work_lines(gpa: std.mem.Allocator, jobs: []const Job) ![]?[]const u8 {
    const begun = try gpa.alloc(?[]const u8, jobs.len);
    for (jobs, begun) |job, *b| b.* = job.begun;
    var changed = true;
    var pass: usize = 0;
    while (changed and pass <= jobs.len) : (pass += 1) {
        changed = false;
        for (jobs, 0..) |job, i| {
            const mine = begun[i] orelse continue;
            for (job.after) |a| {
                const j = index_of(jobs, a) orelse continue;
                if (begun[j] == null or std.mem.order(u8, mine, begun[j].?) == .lt) {
                    begun[j] = mine;
                    changed = true;
                }
            }
        }
    }
    return begun;
}

/// The jobs settled (state derived from the subs, begun stamped, empty subs dropped) and in
/// board order: postponed last, then depth, begun jobs oldest first, what waits on the user,
/// topic order, state rank, time stamp, id; the estimate never sorts (the user 2026-12-09:
/// "dont prio with estimated time, prio with what was started")
pub fn sorted(gpa: std.mem.Allocator, open: Open) !Open {
    const jobs = try settled(gpa, open.jobs);
    const lv = try levels(gpa, jobs);
    if (lv.cyclic != null) return error.Cycle;
    const line = try work_lines(gpa, jobs);
    const idx = try gpa.alloc(usize, jobs.len);
    for (idx, 0..) |*x, i| x.* = i;
    const Ctx = struct {
        jobs: []const Job,
        topics: []const []const u8,
        level: []const u8,
        line: []const ?[]const u8,
        fn less(c: @This(), a: usize, b: usize) bool {
            const ja = c.jobs[a];
            const jb = c.jobs[b];
            const pa = ja.postponed != null;
            const pb = jb.postponed != null;
            if (pa != pb) return pb;
            if (c.level[a] != c.level[b]) return c.level[a] < c.level[b];
            const la = c.line[a];
            const lb = c.line[b];
            if ((la == null) != (lb == null)) return la != null;
            if (la != null) {
                const o = std.mem.order(u8, la.?, lb.?);
                if (o != .eq) return o == .lt;
            }
            const ua = on_user(ja.state);
            const ub = on_user(jb.state);
            if (ua != ub) return ua;
            const ta = topic_rank(c.topics, ja.topic);
            const tb = topic_rank(c.topics, jb.topic);
            if (ta != tb) return ta < tb;
            if (ja.state != jb.state) return rank(ja.state) < rank(jb.state);
            const o = std.mem.order(u8, ja.at, jb.at);
            if (o != .eq) return o == .lt;
            return std.mem.order(u8, ja.id, jb.id) == .lt;
        }
    };
    const ctx: Ctx = .{ .jobs = jobs, .topics = open.topics, .level = lv.level, .line = line };
    std.mem.sort(usize, idx, ctx, Ctx.less);
    const out = try gpa.alloc(Job, idx.len);
    for (idx, out) |i, *job| job.* = jobs[i];
    return .{ .topics = open.topics, .jobs = out };
}

fn on_user(state: State) bool {
    return state == .review or state == .waits;
}

fn topic_rank(topics: []const []const u8, topic: []const u8) usize {
    for (topics, 0..) |t_, i| if (std.mem.eql(u8, t_, topic)) return i;
    return topics.len;
}

/// A job with subs takes their state; a job begins (begun) as it first runs or ticks a sub.
pub fn settled(gpa: std.mem.Allocator, jobs: []const Job) ![]Job {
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

// FIXME: rank restates State in another order: declare State in urgency order and compare the
// tags, the table goes
// what waits on the user first, then what runs, then what is ready
fn rank(state: State) u8 {
    return switch (state) {
        .review => 0,
        .waits => 1,
        .running => 2,
        .ready => 3,
        .idea => 4,
        .done => 5,
    };
}

// FIXME: agent/web/board.html derives the sections again in js (section, ticked, the user's
// states): fmt already writes board order; the board reads a section field fmt writes, or
// one place says the rule
pub const Section = enum { next, future, postponed };

pub fn section(job: Job) Section {
    if (job.postponed != null) return .postponed;
    return if (job.after.len == 0) .next else .future;
}

/// One line a job: section, time stamp, state, topic, id, ticked/subs, title. short prints only
/// next jobs that wait on the user, run or have begun, each with its open subs that wait or
/// run, else its first open sub; then the first ready ids of next in order on one line (the
/// start hook).
pub fn tree(gpa: std.mem.Allocator, open: Open, short: bool, out: *std.Io.Writer) !void {
    const sort = try sorted(gpa, open);
    var ready: std.ArrayList([]const u8) = .empty;
    for (sort.jobs) |job| {
        const in = section(job);
        if (short) {
            if (in != .next or job.state == .idea) continue;
            if (job.state == .ready and job.begun == null) {
                if (ready.items.len < short_ready) try ready.append(gpa, job.id);
                continue;
            }
        }
        const subs = subs_of(job);
        try out.print("{s:<9} {s} {s:<7} {s} {s}", .{
            @tagName(in), job.at, @tagName(job.state), job.topic, job.id,
        });
        if (subs.len != 0) try out.print(" {d}/{d}", .{ ticked(job), subs.len });
        try out.print(": {s}\n", .{job.title});
        if (!short) continue;
        var said = false;
        for (subs) |s| if (s.state == .running or on_user(s.state)) {
            try print_sub(out, s);
            said = true;
        };
        if (!said) for (subs) |s| if (s.state != .done) {
            try print_sub(out, s);
            break;
        };
    }
    if (ready.items.len == 0) return;
    try out.print("next ready: {s}\n", .{try std.mem.join(gpa, ", ", ready.items)});
}

fn print_sub(out: *std.Io.Writer, s: Sub) !void {
    try out.print("  > {s:<7} {s}: {s}\n", .{ @tagName(s.state), s.id, s.title });
}

const short_ready = 8;

fn format(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) !void {
    const open = try sorted(gpa, try load(Open, io, gpa, root, open_path));
    try root.writeFile(io, .{ .sub_path = open_path, .data = try render(gpa, open) });
    const debt = try load(Debt, io, gpa, root, debt_path);
    try root.writeFile(io, .{ .sub_path = debt_path, .data = try render(gpa, debt) });
    const budgets = try load(Budgets, io, gpa, root, budgets_path);
    try root.writeFile(io, .{ .sub_path = budgets_path, .data = try render(gpa, budgets) });
}

/// A sub is ticked done (its line joins done.jsonl); the last open one closes its job. A job
/// closes whole only when no sub is open, or dropped with them. A closed job leaves open.json
/// and every after list.
pub fn finish(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    id: []const u8,
    how: []const u8,
) !void {
    const open = try load(Open, io, gpa, root, open_path);
    const place = find(open.jobs, id) orelse return error.UnknownId;
    const job = open.jobs[place.job];
    const state, const title = if (place.sub) |k|
        .{ subs_of(job)[k].state, subs_of(job)[k].title }
    else
        .{ job.state, job.title };
    if (!follow_up_named(open.jobs, id, state, how)) {
        std.debug.print(
            "work done {s}: a judged job or sub names what gets built next: \"... next: <id>\" " ++
                "(an open job or sub) or \"nothing to build\" (the user 2026-12-07: never lose " ++
                "work)\n",
            .{id},
        );
        return error.FollowUpMissing;
    }
    var lines: std.ArrayList([]const u8) = .empty;
    const at = try now(io, gpa);
    try lines.append(gpa, try done_line(gpa, at, id, title, how));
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
        const closed = try done_line(gpa, at, job.id, job.title, "subs done");
        if (closing) try lines.append(gpa, closed);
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
        for (other.after) |a| {
            if (!closing or !std.mem.eql(u8, a, job.id)) try after.append(gpa, a);
        }
        copy.after = after.items;
        try keep.append(gpa, copy);
    }
    var text: []const u8 = root.readFileAlloc(io, done_path, gpa, .unlimited) catch "";
    for (lines.items) |l| text = try appended(gpa, text, l);
    const updated = try sorted(gpa, .{ .topics = open.topics, .jobs = keep.items });
    try root.writeFile(io, .{ .sub_path = done_path, .data = text });
    try root.writeFile(io, .{ .sub_path = open_path, .data = try render(gpa, updated) });
}

fn done_line(
    gpa: std.mem.Allocator,
    at: []const u8,
    id: []const u8,
    title: []const u8,
    how: []const u8,
) ![]const u8 {
    const line: Done = .{ .at = at, .id = id, .title = title, .how = how };
    return std.json.Stringify.valueAlloc(gpa, line, .{});
}

/// The ids a close names after "next: ".
fn next_ids(how: []const u8) std.mem.TokenIterator(u8, .any) {
    const marker = "next: ";
    const start = if (std.mem.indexOf(u8, how, marker)) |i| i + marker.len else how.len;
    return std.mem.tokenizeAny(u8, how[start..], ", );");
}

fn names_next(how: []const u8, id: []const u8) bool {
    var ids = next_ids(how);
    while (ids.next()) |n| if (std.mem.eql(u8, n, id)) return true;
    return false;
}

/// A review or waits job or sub, or any close by answer, names its follow up: "next: <id>"
/// with an open job or sub other than itself, or "nothing to build"; built work needs neither.
pub fn follow_up_named(jobs: []const Job, id: []const u8, state: State, how: []const u8) bool {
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

/// The lines plus one more, the newest last, only the last max_done kept.
pub fn appended(gpa: std.mem.Allocator, text: []const u8, line: []const u8) ![]u8 {
    var lines: std.ArrayList([]const u8) = .empty;
    var it = std.mem.tokenizeScalar(u8, text, '\n');
    while (it.next()) |l| try lines.append(gpa, l);
    try lines.append(gpa, line);
    const from = lines.items.len -| max_done;
    var out: std.ArrayList(u8) = .empty;
    for (lines.items[from..]) |l| {
        try out.appendSlice(gpa, l);
        try out.append(gpa, '\n');
    }
    return out.items;
}

/// Prints one line per problem (file and entry id), returns their count.
pub fn lint(
    gpa: std.mem.Allocator,
    io: std.Io,
    root: std.Io.Dir,
    pages: ?std.Io.Dir,
    out: *std.Io.Writer,
) !usize {
    var hits: usize = 0;
    const open_text = root.readFileAlloc(io, open_path, gpa, .unlimited) catch |e| {
        try out.print("{s}: {s}\n", .{ open_path, @errorName(e) });
        return 1;
    };
    if (std.json.parseFromSliceLeaky(Open, gpa, open_text, .{})) |open| {
        hits += try lint_jobs(gpa, open, pages, io, out);
    } else |e| {
        try out.print("{s}: {s}\n", .{ open_path, @errorName(e) });
        hits += 1;
    }
    hits += try lint_pretty(Open, gpa, open_text, open_path, true, out);
    hits += try lint_file(Debt, io, gpa, root, debt_path, out);
    hits += try lint_file(Budgets, io, gpa, root, budgets_path, out);
    hits += try lint_done(io, gpa, root, out);
    hits += try docs.lint(gpa, io, root, out);
    return hits;
}

fn lint_file(
    comptime T: type,
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    path: []const u8,
    out: *std.Io.Writer,
) !usize {
    const text = root.readFileAlloc(io, path, gpa, .unlimited) catch |e| {
        try out.print("{s}: {s}\n", .{ path, @errorName(e) });
        return 1;
    };
    return lint_pretty(T, gpa, text, path, false, out);
}

// the text equals its canonical pretty print (open.json sorted too)
fn lint_pretty(
    comptime T: type,
    gpa: std.mem.Allocator,
    text: []const u8,
    path: []const u8,
    comptime sort: bool,
    out: *std.Io.Writer,
) !usize {
    var value = std.json.parseFromSliceLeaky(T, gpa, text, .{}) catch |e| {
        try out.print("{s}: {s}\n", .{ path, @errorName(e) });
        return 1;
    };
    if (sort) value = sorted(gpa, value) catch return 0; // lint_jobs names the cycle
    if (std.mem.eql(u8, text, try render(gpa, value))) return 0;
    try out.print("{s}: not pretty printed or sorted (work fmt)\n", .{path});
    return 1;
}

fn lint_done(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, out: *std.Io.Writer) !usize {
    const text = root.readFileAlloc(io, done_path, gpa, .unlimited) catch return 0;
    var hits: usize = 0;
    var n: usize = 0;
    var it = std.mem.tokenizeScalar(u8, text, '\n');
    while (it.next()) |l| {
        n += 1;
        _ = std.json.parseFromSliceLeaky(Done, gpa, l, .{}) catch |e| {
            try out.print("{s}:{d}: {s}\n", .{ done_path, n, @errorName(e) });
            hits += 1;
        };
    }
    if (n > max_done) {
        try out.print("{s}: {d} lines, at most {d}\n", .{ done_path, n, max_done });
        hits += 1;
    }
    return hits;
}

fn lint_jobs(
    gpa: std.mem.Allocator,
    open: Open,
    reviews: ?std.Io.Dir,
    io: std.Io,
    out: *std.Io.Writer,
) !usize {
    var hits: usize = 0;
    const Problem = struct {
        out: *std.Io.Writer,
        id: []const u8,
        hits: *usize,
        fn say(p: @This(), comptime fmt: []const u8, args: anytype) !void {
            try p.out.print(open_path ++ ": {s}: " ++ fmt ++ "\n", .{p.id} ++ args);
            p.hits.* += 1;
        }
    };
    for (open.topics, 0..) |topic, i| {
        const p: Problem = .{ .out = out, .id = topic, .hits = &hits };
        if (!kebab(topic)) try p.say("topic is not kebab case", .{});
        for (open.topics[0..i]) |o| {
            if (std.mem.eql(u8, o, topic)) try p.say("duplicate topic", .{});
        }
    }
    for (open.jobs, 0..) |job, i| {
        const p: Problem = .{ .out = out, .id = job.id, .hits = &hits };
        try lint_id(open.jobs, job.id, i, null, p);
        if (job.title.len == 0 or chars(job.title) > max_title)
            try p.say("title empty or over {d} chars", .{max_title});
        if (topic_rank(open.topics, job.topic) == open.topics.len)
            try p.say("topic {s} is not in topics", .{job.topic});
        if (!stamp(job.at)) try p.say("at is not YYYY-MM-DD HH:MM", .{});
        try lint_notes(job.notes, max_notes, p);
        for (job.after) |a| {
            if (std.mem.eql(u8, a, job.id)) try p.say("after itself", .{});
            if (index_of(open.jobs, a) == null) try p.say("after {s} is not a job", .{a});
        }
        if (job.postponed) |why| if (why.len == 0) try p.say("postponed with no reason", .{});
        if (job.state == .done) try p.say("a job is never done: work done closes it", .{});
        // what waits on the user is always in next, and work blocked on the user lists the
        // question job in its after list
        if (on_user(derived(job)) and job.after.len != 0)
            try p.say("a {s} job waits on the user alone: its after stays empty, work that " ++
                "needs the answer lists this job instead", .{@tagName(derived(job))});
        if (job.subs != null and job.page != null)
            try p.say("a job with subs keeps its pages on the subs", .{});
        if (job.subs == null) try lint_page(job.state, job.page, reviews, io, p);
        for (subs_of(job), 0..) |s, k| {
            const q: Problem = .{ .out = out, .id = s.id, .hits = &hits };
            try lint_id(open.jobs, s.id, i, k, q);
            // FIXME: a sub's title is held to max_note: its own max_sub_title says what it is
            if (s.title.len == 0 or chars(s.title) > max_note)
                try q.say("title empty or over {d} chars", .{max_note});
            try lint_notes(s.notes orelse &.{}, max_notes, q);
            try lint_page(s.state, s.page, reviews, io, q);
        }
    }
    if ((try levels(gpa, open.jobs)).cyclic) |c| {
        try out.print("{s}: {s}: in or behind a cycle of after lists\n", .{
            open_path, open.jobs[c].id,
        });
        hits += 1;
    }
    return hits;
}

// ids are kebab case and unique over jobs and subs alike (work done takes either)
fn lint_id(jobs: []const Job, id: []const u8, job: usize, sub: ?usize, p: anytype) !void {
    if (!kebab(id)) try p.say("id is not kebab case", .{});
    const first = find(jobs, id) orelse return;
    if (first.job != job or !std.meta.eql(first.sub, sub)) try p.say("duplicate id", .{});
}

fn lint_notes(notes: []const []const u8, most: usize, p: anytype) !void {
    if (notes.len > most) try p.say("more than {d} notes", .{most});
    for (notes) |n| if (chars(n) > max_note) try p.say("a note over {d} chars", .{max_note});
}

fn lint_page(state: State, page: ?[]const u8, reviews: ?std.Io.Dir, io: std.Io, p: anytype) !void {
    if ((state == .review) != (page != null))
        try p.say("a page goes with state review, and only there", .{});
    const name = page orelse return;
    if (std.mem.indexOfScalar(u8, name, '/') != null)
        try p.say("page {s} is a path: the dir name alone (the hook matches it)", .{name});
    if (reviews) |dir| _ = dir.statFile(io, name, .{}) catch
        try p.say("page {s} is not in " ++ pages_path, .{name});
}

fn chars(s: []const u8) usize {
    return std.unicode.utf8CountCodepoints(s) catch s.len;
}

fn kebab(id: []const u8) bool {
    if (id.len == 0) return false;
    for (id) |c| switch (c) {
        'a'...'z', '0'...'9', '-' => {},
        else => return false,
    };
    return true;
}

fn stamp(at: []const u8) bool {
    if (at.len != 16) return false;
    for (at, 0..) |c, i| switch (i) {
        4, 7 => if (c != '-') return false,
        10 => if (c != ' ') return false,
        13 => if (c != ':') return false,
        else => if (!std.ascii.isDigit(c)) return false,
    };
    return true;
}

const t = std.testing;

fn job_of(id: []const u8, after: []const []const u8) Job {
    return .{
        .id = id,
        .title = "t",
        .topic = "a",
        .state = .idea,
        .at = "2026-12-05 00:00",
        .after = after,
    };
}

fn sub_of(id: []const u8, state: State) Sub {
    return .{ .id = id, .title = "s", .state = state };
}

fn expect_ids(jobs: []const Job, want: []const []const u8) !void {
    try t.expectEqual(want.len, jobs.len);
    for (want, jobs) |id, job| try t.expectEqualStrings(id, job.id);
}

test "levels: a dependency is one level deeper than its deepest after" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const js = [_]Job{
        job_of("c", &.{ "a", "b" }), job_of("a", &.{}), job_of("b", &.{"a"}), job_of("d", &.{}),
    };
    const lv = try levels(arena.allocator(), &js);
    try t.expectEqualSlices(u8, &.{ 2, 0, 1, 0 }, lv.level);
    try t.expect(lv.cyclic == null);
    const cyc = [_]Job{ job_of("a", &.{"b"}), job_of("b", &.{"a"}), job_of("c", &.{"zz"}) };
    const lc = try levels(arena.allocator(), &cyc);
    try t.expect(lc.cyclic != null and lc.cyclic.? < 2);
    try t.expectEqual(0, lc.level[2]);
}

test "sorted: begun first, then the user's waits, topic order, state; never the estimate" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var js = [_]Job{
        job_of("late-topic", &.{}), job_of("early", &.{}),  job_of("asks", &.{}),
        job_of("begun", &.{}),      job_of("needed", &.{}), job_of("rest", &.{"needed"}),
    };
    js[0].topic = "b";
    js[0].state = .ready;
    js[1].est = 300;
    js[2].topic = "b";
    js[2].state = .waits;
    js[3].topic = "b";
    js[3].begun = "2";
    js[4].topic = "b";
    js[5].begun = "1";
    const out = try sorted(arena.allocator(), .{ .topics = &.{ "a", "b" }, .jobs = &js });
    try expect_ids(out.jobs, &.{ "needed", "begun", "asks", "early", "late-topic", "rest" });
}

test "settled: subs set the job's state, a tick begins it, empty subs go" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var js = [_]Job{ job_of("a", &.{}), job_of("b", &.{}), job_of("c", &.{}) };
    js[0].subs = &.{ sub_of("a1", .done), sub_of("a2", .review), sub_of("a3", .running) };
    js[1].state = .running;
    js[2].subs = &.{};
    const out = try settled(arena.allocator(), &js);
    try t.expectEqual(.review, out[0].state);
    try t.expectEqualStrings(js[0].at, out[0].begun.?);
    try t.expectEqualStrings(js[1].at, out[1].begun.?);
    try t.expect(out[2].subs == null and out[2].begun == null);
}

test "tree: one line a job with its ticks; short shows the open sub of what runs" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var js = [_]Job{
        job_of("b", &.{"a"}), job_of("p", &.{}), job_of("a", &.{}), job_of("z", &.{}),
    };
    js[1].postponed = "later";
    js[3].at = "2026-12-04 09:00";
    js[2].subs = &.{ sub_of("a1", .done), sub_of("a2", .ready) };
    var buf: [1024]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const open: Open = .{ .topics = &.{"a"}, .jobs = &js };
    try tree(gpa, open, false, &w);
    const want =
        "next      2026-12-05 00:00 ready   a a 1/2: t\n" ++
        "next      2026-12-04 09:00 idea    a z: t\n" ++
        "future    2026-12-05 00:00 idea    a b: t\n" ++
        "postponed 2026-12-05 00:00 idea    a p: t\n";
    try t.expectEqualStrings(want, w.buffered());
    w = .fixed(&buf);
    js[3].state = .ready;
    try tree(gpa, open, true, &w);
    const short =
        "next      2026-12-05 00:00 ready   a a 1/2: t\n" ++
        "  > ready   a2: s\n" ++
        "next ready: z\n";
    try t.expectEqualStrings(short, w.buffered());
}

test "render: one field a line, null fields left out, round trip" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var j = job_of("a", &.{});
    j.notes = &.{"n"};
    j.subs = &.{sub_of("a1", .ready)};
    const text = try render(gpa, Open{ .topics = &.{"a"}, .jobs = &.{j} });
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
    const d = try render(gpa, Debt{ .entries = &.{.{ .at = "x", .secs = 7.2, .cmd = "c" }} });
    try t.expect(std.mem.indexOf(u8, d, "\"secs\": 7.2,") != null);
}

test "done history keeps the newest 100 lines" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var text: []const u8 = "";
    for (0..103) |i| text = try appended(gpa, text, try std.fmt.allocPrint(gpa, "{{{d}}}", .{i}));
    try t.expectEqual(100, std.mem.count(u8, text, "\n"));
    try t.expect(std.mem.startsWith(u8, text, "{3}\n") and std.mem.endsWith(u8, text, "{102}\n"));
}

fn lint_text(gpa: std.mem.Allocator, dir: std.Io.Dir, pages: ?std.Io.Dir, open: Open) ![]const u8 {
    const io = t.io;
    try dir.writeFile(io, .{ .sub_path = open_path, .data = try render(gpa, open) });
    const buf = try gpa.alloc(u8, 4096);
    var w: std.Io.Writer = .fixed(buf);
    _ = try lint(gpa, io, dir, pages, &w);
    return w.buffered();
}

fn tmp_agent(io: std.Io) !std.testing.TmpDir {
    var tmp = t.tmpDir(.{});
    try tmp.dir.createDirPath(io, "agent");
    try tmp.dir.writeFile(io, .{ .sub_path = debt_path, .data = "{\n  \"entries\": []\n}\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = budgets_path, .data = "{\n  \"budgets\": []\n}\n" });
    return tmp;
}

test "lint names the job or sub and the problem" {
    const io = t.io;
    var tmp = try tmp_agent(io);
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var bad = [_]Job{ job_of("a", &.{"nope"}), job_of("b", &.{}) };
    const long: [71]u8 = @splat('x');
    bad[1].title = &long;
    bad[1].topic = "zz";
    bad[1].subs = &.{ sub_of("a", .ready), sub_of("c", .review) };
    const text = try lint_text(gpa, tmp.dir, null, .{ .topics = &.{"a"}, .jobs = &bad });
    for ([_][]const u8{
        "a: after nope is not a job",
        "a: duplicate id",
        "b: title empty or over 70",
        "b: topic zz is not in topics",
        "c: a page goes with state review",
    }) |want| try t.expect(std.mem.indexOf(u8, text, want) != null);
    var blocked = [_]Job{ job_of("w", &.{"x"}), job_of("x", &.{}) };
    blocked[0].state = .waits;
    const said = try lint_text(gpa, tmp.dir, null, .{ .topics = &.{"a"}, .jobs = &blocked });
    try t.expect(std.mem.indexOf(u8, said, "w: a waits job waits on the user") != null);
    var pathed = [_]Job{job_of("r", &.{})};
    pathed[0].state = .review;
    pathed[0].page = "agent/pages/2026-12-08-x";
    const p = try lint_text(gpa, tmp.dir, null, .{ .topics = &.{"a"}, .jobs = &pathed });
    try t.expect(std.mem.indexOf(u8, p, "r: page agent/pages/2026-12-08-x is a path") != null);
    var good = [_]Job{ job_of("a", &.{}), job_of("b", &.{"a"}) };
    good[0].subs = &.{sub_of("a1", .ready)};
    good[0].state = .ready;
    const ok = try lint_text(gpa, tmp.dir, null, .{ .topics = &.{"a"}, .jobs = &good });
    try t.expectEqualStrings("", ok);
}

test "lint checks a sub's page in the pages dir" {
    const io = t.io;
    var tmp = try tmp_agent(io);
    defer tmp.cleanup();
    var reviews = t.tmpDir(.{});
    defer reviews.cleanup();
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    var paged = [_]Job{job_of("a", &.{})};
    var sub = sub_of("a1", .review);
    sub.page = "gone";
    paged[0].subs = &.{sub};
    paged[0].state = .review;
    const text = try lint_text(arena.allocator(), tmp.dir, reviews.dir, .{
        .topics = &.{"a"},
        .jobs = &paged,
    });
    try t.expect(std.mem.indexOf(u8, text, "a1: page gone is not in agent/pages") != null);
}

test "done ticks a sub, the last tick closes the job and frees the after lists" {
    const io = t.io;
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent");
    var js = [_]Job{ job_of("a", &.{}), job_of("b", &.{"a"}) };
    js[0].subs = &.{ sub_of("a1", .ready), sub_of("a2", .ready) };
    const open: Open = .{ .topics = &.{"a"}, .jobs = &js };
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = try render(gpa, open) });
    try t.expectError(error.OpenSubs, finish(io, gpa, tmp.dir, "a", "built in main"));
    try finish(io, gpa, tmp.dir, "a1", "built in main");
    var now_open = try load(Open, io, gpa, tmp.dir, open_path);
    try t.expectEqual(.done, subs_of(now_open.jobs[0])[0].state);
    try t.expect(now_open.jobs[0].begun != null);
    try finish(io, gpa, tmp.dir, "a2", "built in main");
    now_open = try load(Open, io, gpa, tmp.dir, open_path);
    try expect_ids(now_open.jobs, &.{"b"});
    try t.expectEqual(0, now_open.jobs[0].after.len);
    const done = try tmp.dir.readFileAlloc(io, done_path, gpa, .unlimited);
    try t.expectEqual(3, std.mem.count(u8, done, "\n"));
    const closed = "\"id\":\"a\",\"title\":\"t\",\"how\":\"subs done\"";
    try t.expect(std.mem.indexOf(u8, done, closed) != null);
    try t.expectError(error.UnknownId, finish(io, gpa, tmp.dir, "a", "x"));
    try finish(io, gpa, tmp.dir, "b", "dropped: gone");
}

test "done: a judged job or sub names its follow up or says nothing to build" {
    var js = [_]Job{ job_of("job", &.{}), job_of("build", &.{}) };
    js[0].subs = &.{ sub_of("page", .review), sub_of("sound", .ready) };
    try t.expect(!follow_up_named(&js, "page", .review, "answered: nice"));
    try t.expect(!follow_up_named(&js, "page", .review, "built in main"));
    try t.expect(!follow_up_named(&js, "page", .review, "answered: nice; next: gone"));
    try t.expect(!follow_up_named(&js, "page", .review, "answered: nice; next: page"));
    try t.expect(follow_up_named(&js, "page", .review, "answered: nice; next: sound"));
    try t.expect(follow_up_named(&js, "page", .review, "built in main; next: build, sound"));
    try t.expect(follow_up_named(&js, "page", .review, "answered: nothing to build"));
    try t.expect(!follow_up_named(&js, "build", .ready, "answered: q settled"));
    try t.expect(follow_up_named(&js, "build", .ready, "built in main"));
    try t.expect(names_next("answered: yes; next: a, b", "b"));
    try t.expect(!names_next("answered; next: ab", "b"));
}

test "stamps and ids" {
    try t.expect(stamp("2026-12-05 00:00") and !stamp("2026-12-05T00:00") and !stamp("x"));
    try t.expect(kebab("tree-seam-2") and !kebab("Tree") and !kebab(""));
}
