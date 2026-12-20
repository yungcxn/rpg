//! work lint: open.json, pending.jsonl, debt.json and budgets.json against their rules, the docs

const std = @import("std");
const work = @import("../work.zig");
const debt = @import("../debt.zig");
const store = @import("../store.zig");
const doc = @import("doc.zig");
const history = @import("history.zig");
const shell = @import("../shell.zig");

const open_path = work.open_path;
const pages_path = work.pages_path;
const max_title = work.max_title;
const max_sub_title = work.max_sub_title;
const max_note = work.max_note;
const max_notes = work.max_notes;

/// prints one line per problem (file and entry id), returns their count
pub fn all(
    gpa: std.mem.Allocator,
    io: std.Io,
    root: std.Io.Dir,
    pages: ?std.Io.Dir,
    out: *std.Io.Writer,
) !usize {
    var hits: usize = 0;
    const open_text = root.readFileAlloc(io, open_path, gpa, .unlimited) catch |err| {
        try out.print("{s}: {s}\n", .{ open_path, @errorName(err) });
        return 1;
    };
    if (std.json.parseFromSliceLeaky(work.Open, gpa, open_text, .{})) |open| {
        hits += try lint_jobs(gpa, open, pages, io, out);
    } else |err| {
        try out.print("{s}: {s}\n", .{ open_path, @errorName(err) });
        hits += 1;
    }
    hits += try lint_pretty(work.Open, gpa, open_text, open_path, true, out);
    hits += try lint_file(debt.Entries, io, gpa, root, debt.path, out);
    hits += try lint_file(debt.Budgets, io, gpa, root, debt.budgets_path, out);
    hits += try lint_pending(io, gpa, root, out);
    hits += try lint_history(io, gpa, root, out);
    hits += try doc.lint(gpa, io, root, out);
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
    const text = root.readFileAlloc(io, path, gpa, .unlimited) catch |err| {
        try out.print("{s}: {s}\n", .{ path, @errorName(err) });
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
    var value = std.json.parseFromSliceLeaky(T, gpa, text, .{}) catch |err| {
        try out.print("{s}: {s}\n", .{ path, @errorName(err) });
        return 1;
    };
    if (sort) value = work.sorted(gpa, value) catch return 0; // lint_jobs names the cycle
    if (std.mem.eql(u8, text, try store.render(gpa, value))) return 0;
    try out.print("{s}: not pretty printed or sorted (work fmt)\n", .{path});
    return 1;
}

// each step parses, its plain sentence 1 to max_plain chars (work done checks it as it writes)
fn lint_pending(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, out: *std.Io.Writer) !usize {
    const path = history.pending_path;
    const text = root.readFileAlloc(io, path, gpa, .unlimited) catch return 0;
    var hits: usize = 0;
    var n: usize = 0;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        n += 1;
        const step = std.json.parseFromSliceLeaky(history.Pending, gpa, line, .{}) catch |err| {
            try out.print("{s}:{d}: {s}\n", .{ path, n, @errorName(err) });
            hits += 1;
            continue;
        };
        const length = std.unicode.utf8CountCodepoints(step.plain) catch 0;
        if (length != 0 and length <= history.max_plain) continue;
        try out.print("{s}:{d}: plain 1 to {d} chars\n", .{ path, n, history.max_plain });
        hits += 1;
    }
    return hits;
}

// every image in agent/history: named for its step, frames native, no bigger than a step's share
fn lint_history(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, out: *std.Io.Writer) !usize {
    var dir = root.openDir(io, history.history_dir, .{ .iterate = true }) catch return 0;
    defer dir.close(io);
    var hits: usize = 0;
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| {
        const bytes = try dir.readFileAlloc(io, entry.name, gpa, .unlimited);
        const said = file_problem(entry.name, bytes) orelse continue;
        try out.print("{s}/{s}: {s}\n", .{ history.history_dir, entry.name, said });
        hits += 1;
    }
    return hits;
}

fn file_problem(name: []const u8, bytes: []const u8) ?[]const u8 {
    if (bytes.len > history.max_step_bytes) return "past a step's 100 KB";
    const size = shell.png_size(bytes) catch return "not a png";
    return history.image_problem(name, size);
}

fn lint_jobs(
    gpa: std.mem.Allocator,
    open: work.Open,
    reviews: ?std.Io.Dir,
    io: std.Io,
    out: *std.Io.Writer,
) !usize {
    var hits: usize = 0;
    const Problem = struct {
        out: *std.Io.Writer,
        id: []const u8,
        hits: *usize,
        fn say(self: @This(), comptime fmt: []const u8, args: anytype) !void {
            try self.out.print(open_path ++ ": {s}: " ++ fmt ++ "\n", .{self.id} ++ args);
            self.hits.* += 1;
        }
    };
    for (open.topics, 0..) |topic, i| {
        const problem: Problem = .{ .out = out, .id = topic, .hits = &hits };
        if (!kebab(topic)) try problem.say("topic is not kebab case", .{});
        for (open.topics[0..i]) |o| {
            if (std.mem.eql(u8, o, topic)) try problem.say("duplicate topic", .{});
        }
    }
    for (open.jobs, 0..) |job, i| {
        const problem: Problem = .{ .out = out, .id = job.id, .hits = &hits };
        try lint_id(open.jobs, job.id, i, null, problem);
        if (job.title.len == 0 or chars(job.title) > max_title)
            try problem.say("title empty or over {d} chars", .{max_title});
        if (work.topic_rank(open.topics, job.topic) == open.topics.len)
            try problem.say("topic {s} is not in topics", .{job.topic});
        if (!stamp(job.at)) try problem.say("at is not YYYY-MM-DD HH:MM", .{});
        try lint_notes(job.notes, max_notes, problem);
        for (job.after) |a| {
            if (std.mem.eql(u8, a, job.id)) try problem.say("after itself", .{});
            if (work.index_of(open.jobs, a) == null) {
                try problem.say("after {s} is not a job", .{a});
            }
        }
        if (job.postponed) |why| if (why.len == 0) try problem.say("postponed with no reason", .{});
        if (job.state == .done) try problem.say("a job is never done: work done closes it", .{});
        // what waits on the user is always in next, and work blocked on the user lists the
        // question job in its after list
        if (work.on_user(work.derived(job)) and job.after.len != 0)
            try problem.say("a {s} job waits on the user alone: its after stays empty, work " ++
                "that needs the answer lists this job instead", .{@tagName(work.derived(job))});
        if (job.subs != null and job.page != null)
            try problem.say("a job with subs keeps its pages on the subs", .{});
        if (job.subs == null) try lint_page(job.state, job.page, reviews, io, problem);
        for (work.subs_of(job), 0..) |s, k| {
            const q: Problem = .{ .out = out, .id = s.id, .hits = &hits };
            try lint_id(open.jobs, s.id, i, k, q);
            if (s.title.len == 0 or chars(s.title) > max_sub_title)
                try q.say("title empty or over {d} chars", .{max_sub_title});
            try lint_notes(s.notes orelse &.{}, max_notes, q);
            try lint_page(s.state, s.page, reviews, io, q);
        }
    }
    if ((try work.levels(gpa, open.jobs)).cyclic) |c| {
        try out.print("{s}: {s}: in or behind a cycle of after lists\n", .{
            open_path, open.jobs[c].id,
        });
        hits += 1;
    }
    return hits;
}

// ids are kebab case and unique over jobs and subs alike (work done takes either)
fn lint_id(
    jobs: []const work.Job,
    id: []const u8,
    job: usize,
    sub: ?usize,
    problem: anytype,
) !void {
    if (!kebab(id)) try problem.say("id is not kebab case", .{});
    const first = work.find(jobs, id) orelse return;
    if (first.job != job or !std.meta.eql(first.sub, sub)) try problem.say("duplicate id", .{});
}

fn lint_notes(notes: []const []const u8, most: usize, problem: anytype) !void {
    if (notes.len > most) try problem.say("more than {d} notes", .{most});
    for (notes) |note| {
        if (chars(note) > max_note) try problem.say("a note over {d} chars", .{max_note});
    }
}

fn lint_page(
    state: work.State,
    page: ?[]const u8,
    reviews: ?std.Io.Dir,
    io: std.Io,
    problem: anytype,
) !void {
    if ((state == .review) != (page != null))
        try problem.say("a page goes with state review, and only there", .{});
    const name = page orelse return;
    if (std.mem.indexOfScalar(u8, name, '/') != null)
        try problem.say("page {s} is a path: the dir name alone (the hook matches it)", .{name});
    if (reviews) |dir| _ = dir.statFile(io, name, .{}) catch
        try problem.say("page {s} is not in " ++ pages_path, .{name});
}

fn chars(text: []const u8) usize {
    return std.unicode.utf8CountCodepoints(text) catch text.len;
}

fn kebab(id: []const u8) bool {
    if (id.len == 0) return false;
    for (id) |char| switch (char) {
        'a'...'z', '0'...'9', '-' => {},
        else => return false,
    };
    return true;
}

fn stamp(at: []const u8) bool {
    if (at.len != 16) return false;
    for (at, 0..) |char, i| switch (i) {
        4, 7 => if (char != '-') return false,
        10 => if (char != ' ') return false,
        13 => if (char != ':') return false,
        else => if (!std.ascii.isDigit(char)) return false,
    };
    return true;
}

const t = std.testing;

fn lint_text(
    gpa: std.mem.Allocator,
    dir: std.Io.Dir,
    pages: ?std.Io.Dir,
    open: work.Open,
) ![]const u8 {
    const io = t.io;
    try dir.writeFile(io, .{ .sub_path = open_path, .data = try store.render(gpa, open) });
    const buf = try gpa.alloc(u8, 4096);
    var w: std.Io.Writer = .fixed(buf);
    _ = try all(gpa, io, dir, pages, &w);
    return w.buffered();
}

fn tmp_agent(io: std.Io) !std.testing.TmpDir {
    var tmp = t.tmpDir(.{});
    try tmp.dir.createDirPath(io, "agent");
    try tmp.dir.writeFile(io, .{ .sub_path = debt.path, .data = "{\n  \"entries\": []\n}\n" });
    const no_budgets = "{\n  \"budgets\": []\n}\n";
    try tmp.dir.writeFile(io, .{ .sub_path = debt.budgets_path, .data = no_budgets });
    return tmp;
}

test "lint names the job or sub and the problem" {
    const io = t.io;
    var tmp = try tmp_agent(io);
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var bad = [_]work.Job{ work.job_of("a", &.{"nope"}), work.job_of("b", &.{}) };
    const long: [work.max_title + 1]u8 = @splat('x');
    bad[1].title = &long;
    bad[1].topic = "zz";
    bad[1].subs = &.{ work.sub_of("a", .ready), work.sub_of("c", .review) };
    const text = try lint_text(gpa, tmp.dir, null, .{ .topics = &.{"a"}, .jobs = &bad });
    for ([_][]const u8{
        "a: after nope is not a job",
        "a: duplicate id",
        "b: title empty or over 70",
        "b: topic zz is not in topics",
        "c: a page goes with state review",
    }) |want| try t.expect(std.mem.indexOf(u8, text, want) != null);
    var blocked = [_]work.Job{ work.job_of("w", &.{"x"}), work.job_of("x", &.{}) };
    blocked[0].state = .waits;
    const said = try lint_text(gpa, tmp.dir, null, .{ .topics = &.{"a"}, .jobs = &blocked });
    try t.expect(std.mem.indexOf(u8, said, "w: a waits job waits on the user") != null);
    var pathed = [_]work.Job{work.job_of("r", &.{})};
    pathed[0].state = .review;
    pathed[0].page = "agent/pages/2026-12-08-x";
    const found = try lint_text(gpa, tmp.dir, null, .{ .topics = &.{"a"}, .jobs = &pathed });
    try t.expect(std.mem.indexOf(u8, found, "r: page agent/pages/2026-12-08-x is a path") != null);
    var good = [_]work.Job{ work.job_of("a", &.{}), work.job_of("b", &.{"a"}) };
    good[0].subs = &.{work.sub_of("a1", .ready)};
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
    var paged = [_]work.Job{work.job_of("a", &.{})};
    var sub = work.sub_of("a1", .review);
    sub.page = "gone";
    paged[0].subs = &.{sub};
    paged[0].state = .review;
    const text = try lint_text(arena.allocator(), tmp.dir, reviews.dir, .{
        .topics = &.{"a"},
        .jobs = &paged,
    });
    try t.expect(std.mem.indexOf(u8, text, "a1: page gone is not in agent/pages") != null);
}

test "lint_history names a bad image name, a frame past 320x180 and a non png" {
    const io = t.io;
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    try tmp.dir.createDirPath(io, history.history_dir);
    const head = "\x89PNG\r\n\x1a\n\x00\x00\x00\x0dIHDR";
    const native = head ++ "\x00\x00\x01\x40\x00\x00\x00\xb4";
    const wide = head ++ "\x00\x00\x05\x00\x00\x00\x02\xd0";
    const files = [_][2][]const u8{
        .{ "a-1.png", native }, .{ "a.png", native }, .{ "a-2.png", wide }, .{ "a-3.png", "text" },
    };
    for (files) |file| {
        const path = try std.fs.path.join(arena.allocator(), &.{ history.history_dir, file[0] });
        try tmp.dir.writeFile(io, .{ .sub_path = path, .data = file[1] });
    }
    var buf: [1024]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try t.expectEqual(3, try lint_history(io, arena.allocator(), tmp.dir, &w));
}

test "stamps and ids" {
    try t.expect(stamp("2026-12-05 00:00") and !stamp("2026-12-05T00:00") and !stamp("x"));
    try t.expect(kebab("tree-seam-2") and !kebab("Tree") and !kebab(""));
}

test {
    _ = doc;
}
