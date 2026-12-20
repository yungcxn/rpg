//! board git: the work history read live from git, for agent/web/history.html

// kb/design/dev.txt work history: git by argv, never a shell; a hash is 40 hex chars or "work"
// (the work tree), a path must stand in that commit's own list, a search text is one argument;
// read only, never a whole commit's diff at once
const std = @import("std");
const history = @import("../work/history.zig");

const max_out = 64 << 20;
const max_search = 200;
const max_context = 100_000;
const work_tree = "work";

/// the log as json, rebuilt when HEAD moves; readers copy it under the lock
pub const Cache = struct {
    mutex: std.Io.Mutex = .init,
    head: []u8 = &.{},
    json: []u8 = &.{},
};

pub const Reply = struct { status: std.http.Status = .ok, body: []const u8, kind: []const u8 };

/// the reply to a /git/ target
pub fn answer(io: std.Io, arena: std.mem.Allocator, cache: *Cache, target: []const u8) !Reply {
    const route = target[0 .. std.mem.indexOfScalar(u8, target, '?') orelse target.len];
    if (std.mem.eql(u8, route, "/git/log")) {
        return .{ .body = try log(io, arena, cache), .kind = json };
    }
    if (std.mem.eql(u8, route, "/git/search")) {
        const text = try query(arena, target, "q") orelse return refused("no q");
        if (text.len == 0 or text.len > max_search) return refused("q: 1 to 200 chars");
        return .{ .body = try search(io, arena, text), .kind = json };
    }
    const is_diff = std.mem.eql(u8, route, "/git/diff");
    if (!is_diff and !std.mem.eql(u8, route, "/git/file")) return .{
        .status = .not_found,
        .body = "",
        .kind = plain,
    };
    const commit = try query(arena, target, "c") orelse return refused("no c");
    const path = try query(arena, target, "f") orelse return refused("no f");
    if (!is_hash(commit) and !std.mem.eql(u8, commit, work_tree)) return refused("c: a hash");
    if (!try listed(io, arena, commit, path)) return refused("f: not in that commit");
    if (is_diff) {
        const lines = try query(arena, target, "u") orelse "3";
        const context = std.fmt.parseInt(u32, lines, 10) catch return refused("u: a number");
        const text = try diff(io, arena, commit, path, @min(context, max_context));
        return .{ .body = text, .kind = plain };
    }
    const old = std.mem.eql(u8, try query(arena, target, "side") orelse "new", "old");
    const bytes = file(io, arena, commit, path, old) catch return .{
        .status = .not_found,
        .body = "",
        .kind = plain,
    };
    return .{ .body = bytes, .kind = kind_of(path) };
}

const json = "application/json";
const plain = "text/plain; charset=utf-8";

fn refused(why: []const u8) Reply {
    return .{ .status = .bad_request, .body = why, .kind = plain };
}

fn kind_of(path: []const u8) []const u8 {
    return if (std.mem.endsWith(u8, path, ".png")) "image/png" else plain;
}

pub fn is_hash(text: []const u8) bool {
    if (text.len != 40) return false;
    for (text) |char| switch (char) {
        '0'...'9', 'a'...'f' => {},
        else => return false,
    };
    return true;
}

/// a query value, percent and plus decoded; null when the key is missing
pub fn query(gpa: std.mem.Allocator, target: []const u8, key: []const u8) !?[]const u8 {
    const start = std.mem.indexOfScalar(u8, target, '?') orelse return null;
    var pairs = std.mem.splitScalar(u8, target[start + 1 ..], '&');
    while (pairs.next()) |pair| {
        const eq = std.mem.indexOfScalar(u8, pair, '=') orelse pair.len;
        if (!std.mem.eql(u8, pair[0..eq], key)) continue;
        const raw = if (eq == pair.len) "" else pair[eq + 1 ..];
        const out = try gpa.alloc(u8, raw.len);
        var n: usize = 0;
        var i: usize = 0;
        while (i < raw.len) : (i += 1) {
            out[n] = switch (raw[i]) {
                '+' => ' ',
                '%' => byte: {
                    if (i + 2 >= raw.len) return error.BadQuery;
                    const byte = std.fmt.parseInt(u8, raw[i + 1 ..][0..2], 16) catch
                        return error.BadQuery;
                    i += 2;
                    break :byte byte;
                },
                else => raw[i],
            };
            n += 1;
        }
        return out[0..n];
    }
    return null;
}

/// git's stdout; a code past ok_up_to fails (git diff --no-index ends 1 on a difference)
fn git(io: std.Io, gpa: std.mem.Allocator, args: []const []const u8, ok_up_to: u8) ![]u8 {
    const argv = try std.mem.concat(gpa, []const u8, &.{ &.{"git"}, args });
    const limit: std.Io.Limit = .limited(max_out);
    const result = try std.process.run(gpa, io, .{ .argv = argv, .stdout_limit = limit });
    if (result.term != .exited or result.term.exited > ok_up_to) {
        std.debug.print("board: git {s}: {s}", .{ args[0], result.stderr });
        return error.Git;
    }
    return result.stdout;
}

// the paths a commit (or the work tree against HEAD) changed
fn changed(io: std.Io, gpa: std.mem.Allocator, commit: []const u8) ![]const []const u8 {
    var paths: std.ArrayList([]const u8) = .empty;
    if (std.mem.eql(u8, commit, work_tree)) {
        for (try work_files(io, gpa)) |entry| try paths.append(gpa, entry[1]);
        return paths.items;
    }
    const names = try git(io, gpa, &.{
        "diff-tree", "--root", "-r", "--name-only", "--no-renames", "--no-commit-id", commit,
    }, 0);
    var lines = std.mem.tokenizeScalar(u8, names, '\n');
    while (lines.next()) |path| try paths.append(gpa, path);
    return paths.items;
}

fn listed(io: std.Io, gpa: std.mem.Allocator, commit: []const u8, path: []const u8) !bool {
    for (try changed(io, gpa, commit)) |known| if (std.mem.eql(u8, known, path)) return true;
    return false;
}

// the work tree against HEAD: tracked changes, then untracked files as added
fn work_files(io: std.Io, gpa: std.mem.Allocator) ![]const [2][]const u8 {
    var out: std.ArrayList([2][]const u8) = .empty;
    const tracked = try git(io, gpa, &.{ "diff", "--name-status", "--no-renames", "HEAD" }, 0);
    try statuses(gpa, tracked, &out);
    const fresh = try git(io, gpa, &.{ "ls-files", "--others", "--exclude-standard" }, 0);
    var lines = std.mem.tokenizeScalar(u8, fresh, '\n');
    while (lines.next()) |path| try out.append(gpa, .{ "A", path });
    return out.items;
}

// name-status lines: a status letter, a tab, the path
fn statuses(gpa: std.mem.Allocator, text: []const u8, out: *std.ArrayList([2][]const u8)) !void {
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        const tab = std.mem.indexOfScalar(u8, line, '\t') orelse continue;
        try out.append(gpa, .{ line[0..1], line[tab + 1 ..] });
    }
}

fn diff(
    io: std.Io,
    gpa: std.mem.Allocator,
    commit: []const u8,
    path: []const u8,
    context: u32,
) ![]const u8 {
    const unified = try std.fmt.allocPrint(gpa, "-U{d}", .{context});
    if (!std.mem.eql(u8, commit, work_tree)) return git(io, gpa, &.{
        "show", "--no-color", "--format=", "--no-renames", unified, commit, "--", path,
    }, 0);
    const known = try git(io, gpa, &.{ "ls-files", "--", path }, 0);
    if (known.len != 0) {
        return git(io, gpa, &.{ "diff", "--no-color", unified, "HEAD", "--", path }, 0);
    }
    const untracked = [_][]const u8{ "--no-index", unified, "--", "/dev/null", path };
    return git(io, gpa, &(.{ "diff", "--no-color" } ++ untracked), 1);
}

// a file's bytes at the commit (old: before it); the work tree's new side is the file on disk
fn file(io: std.Io, gpa: std.mem.Allocator, commit: []const u8, path: []const u8, old: bool) ![]u8 {
    const is_work = std.mem.eql(u8, commit, work_tree);
    if (is_work and !old) return std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .limited(max_out));
    const base = if (is_work) "HEAD" else commit;
    const parent = if (old and !is_work) "^" else "";
    const spec = try std.fmt.allocPrint(gpa, "{s}{s}:{s}", .{ base, parent, path });
    return git(io, gpa, &.{ "cat-file", "blob", spec }, 0);
}

// the text as a literal extended regex (git -G)
fn literal(gpa: std.mem.Allocator, text: []const u8) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    for (text) |char| {
        if (std.mem.indexOfScalar(u8, "\\.[](){}*+?|^$", char) != null) try out.append(gpa, '\\');
        try out.append(gpa, char);
    }
    return out.items;
}

const Hit = struct { hash: []const u8, files: []const []const u8 };

/// the commits (and the work tree, as "work") whose changed lines hold the text, with the files
fn search(io: std.Io, gpa: std.mem.Allocator, text: []const u8) ![]u8 {
    const pattern = try std.mem.concat(gpa, u8, &.{ "-G", try literal(gpa, text) });
    var hits: std.ArrayList(Hit) = .empty;
    const work = try git(io, gpa, &.{ "diff", "--name-only", "--no-renames", pattern, "HEAD" }, 0);
    try add_hit(gpa, &hits, work_tree, work);
    const found = try git(io, gpa, &.{
        "log", "--format=%x1e%H", "--name-only", "--no-renames", pattern,
    }, 0);
    var records = std.mem.tokenizeScalar(u8, found, 0x1e);
    while (records.next()) |record| {
        const trimmed = std.mem.trim(u8, record, "\n");
        const end = std.mem.indexOfScalar(u8, trimmed, '\n') orelse trimmed.len;
        try add_hit(gpa, &hits, trimmed[0..end], trimmed[end..]);
    }
    return std.json.Stringify.valueAlloc(gpa, hits.items, .{});
}

fn add_hit(
    gpa: std.mem.Allocator,
    hits: *std.ArrayList(Hit),
    hash: []const u8,
    names: []const u8,
) !void {
    var files: std.ArrayList([]const u8) = .empty;
    var lines = std.mem.tokenizeScalar(u8, names, '\n');
    while (lines.next()) |path| try files.append(gpa, path);
    if (files.items.len != 0) try hits.append(gpa, .{ .hash = hash, .files = files.items });
}

/// a step as the page reads it: the job's title and topic from open.json beside the step
const Shown = struct {
    at: ?[]const u8 = null,
    id: []const u8,
    job: ?[]const u8,
    job_title: ?[]const u8 = null,
    topic: ?[]const u8 = null,
    closes: bool,
    plain: []const u8,
    note: []const u8,
    files: []const []const u8,
    no_shot: ?[]const u8,
};

const Commit = struct {
    hash: []const u8,
    at: []const u8,
    title: []const u8,
    steps: []const Shown,
    files: []const [2][]const u8,
};

const Pending = struct { steps: []const Shown, files: []const [2][]const u8 };

const JobRef = struct { id: []const u8, title: []const u8, topic: []const u8 };
const Jobs = std.StringHashMapUnmanaged(JobRef);

// every job and sub id of an open.json to its job; any older form that does not parse is empty
fn jobs_of(gpa: std.mem.Allocator, text: []const u8) !Jobs {
    var map: Jobs = .empty;
    const root = std.json.parseFromSliceLeaky(std.json.Value, gpa, text, .{}) catch return map;
    if (root != .object) return map;
    const list = root.object.get("jobs") orelse return map;
    if (list != .array) return map;
    for (list.array.items) |job| {
        if (job != .object) continue;
        const ref: JobRef = .{
            .id = string(job, "id") orelse continue,
            .title = string(job, "title") orelse "",
            .topic = string(job, "topic") orelse "",
        };
        try map.put(gpa, ref.id, ref);
        const subs = job.object.get("subs") orelse continue;
        if (subs != .array) continue;
        for (subs.array.items) |sub| {
            if (sub != .object) continue;
            try map.put(gpa, string(sub, "id") orelse continue, ref);
        }
    }
    return map;
}

// the ids more knows that jobs does not
fn merge(gpa: std.mem.Allocator, jobs: *Jobs, more: Jobs) !void {
    var entries = more.iterator();
    while (entries.next()) |entry| if (!jobs.contains(entry.key_ptr.*)) {
        try jobs.put(gpa, entry.key_ptr.*, entry.value_ptr.*);
    };
}

fn string(value: std.json.Value, key: []const u8) ?[]const u8 {
    const field = value.object.get(key) orelse return null;
    return if (field == .string) field.string else null;
}

fn shown(step: history.Step, jobs: Jobs) Shown {
    const ref = jobs.get(step.job orelse step.id);
    const found_job: ?[]const u8 = if (ref) |found| found.id else null;
    return .{
        .id = step.id,
        .job = step.job orelse found_job,
        .job_title = if (ref) |found| found.title else null,
        .topic = if (ref) |found| found.topic else null,
        .closes = step.closes or std.mem.eql(u8, step.note, "subs done"),
        .plain = step.plain,
        .note = step.note,
        .files = step.files,
        .no_shot = step.no_shot,
    };
}

/// {"head", "pending": {steps, files}, "commits": [...]}: the commits from the cache, the pending
/// part fresh each time
fn log(io: std.Io, arena: std.mem.Allocator, cache: *Cache) ![]const u8 {
    const head = std.mem.trimEnd(u8, try git(io, arena, &.{ "rev-parse", "HEAD" }, 0), "\n");
    try cache.mutex.lock(io);
    const commits = commits: {
        defer cache.mutex.unlock(io);
        if (!std.mem.eql(u8, cache.head, head)) try rebuild(io, cache, head);
        break :commits try arena.dupe(u8, cache.json);
    };
    const pending = try pending_part(io, arena);
    const form = "{{\"head\":\"{s}\",\"pending\":{s},\"commits\":{s}}}";
    return std.fmt.allocPrint(arena, form, .{ head, pending, commits });
}

fn rebuild(io: std.Io, cache: *Cache, head: []const u8) !void {
    var arena_state: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const text = try commits_json(io, arena);
    const keep = std.heap.page_allocator;
    const json_copy = try keep.dupe(u8, text);
    const head_copy = try keep.dupe(u8, head);
    keep.free(cache.json);
    keep.free(cache.head);
    cache.json = json_copy;
    cache.head = head_copy;
}

fn commits_json(io: std.Io, arena: std.mem.Allocator) ![]u8 {
    const raw = try git(io, arena, &.{
        "log",                              "--date=format:%Y-%m-%d %H:%M",
        "--name-status",                    "--no-renames",
        "--format=%x1e%H%x1f%ad%x1f%B%x1f",
    }, 0);
    var commits: std.ArrayList(Commit) = .empty;
    var records = std.mem.tokenizeScalar(u8, raw, 0x1e);
    while (records.next()) |record| {
        var fields = std.mem.splitScalar(u8, record, 0x1f);
        const hash = fields.next() orelse continue;
        const at = fields.next() orelse continue;
        const body = fields.next() orelse continue;
        var files: std.ArrayList([2][]const u8) = .empty;
        try statuses(arena, fields.rest(), &files);
        const steps = try history.parse(arena, body);
        // the parent's open.json, then the commit's own for a step opened and closed between
        // two commits (its job still lists it ticked)
        var jobs: Jobs = .empty;
        if (steps.len != 0) for ([_][]const u8{ "^", "" }) |parent| {
            const spec = try std.fmt.allocPrint(arena, "{s}{s}:agent/open.json", .{ hash, parent });
            const open = git(io, arena, &.{ "cat-file", "blob", spec }, 0) catch "";
            try merge(arena, &jobs, try jobs_of(arena, open));
        };
        const out = try arena.alloc(Shown, steps.len);
        for (steps, out) |step, *show| show.* = shown(step, jobs);
        try commits.append(arena, .{
            .hash = hash,
            .at = at,
            .title = std.mem.sliceTo(std.mem.trim(u8, body, "\n"), '\n'),
            .steps = out,
            .files = files.items,
        });
    }
    return std.json.Stringify.valueAlloc(arena, commits.items, .{});
}

fn pending_part(io: std.Io, arena: std.mem.Allocator) ![]u8 {
    const root = std.Io.Dir.cwd();
    const lines = try history.load_pending(io, arena, root);
    const open = root.readFileAlloc(io, "agent/open.json", arena, .limited(max_out)) catch "";
    var jobs = try jobs_of(arena, open);
    const before = git(io, arena, &.{ "cat-file", "blob", "HEAD:agent/open.json" }, 0) catch "";
    try merge(arena, &jobs, try jobs_of(arena, before));
    const steps = try arena.alloc(Shown, lines.len);
    for (lines, steps) |line, *show| {
        show.* = shown(history.step_of(line), jobs);
        show.at = line.at;
        show.job_title = line.job_title;
    }
    const part: Pending = .{ .steps = steps, .files = try work_files(io, arena) };
    return std.json.Stringify.valueAlloc(arena, part, .{});
}

/// the Host header names the loopback (a page elsewhere cannot rebind its name to this port)
pub fn loopback(host: ?[]const u8, port: u16) bool {
    const value = host orelse return false;
    const colon = std.mem.lastIndexOfScalar(u8, value, ':') orelse return false;
    const name = value[0..colon];
    const given = std.fmt.parseInt(u16, value[colon + 1 ..], 10) catch return false;
    const local = std.mem.eql(u8, name, "127.0.0.1") or std.mem.eql(u8, name, "localhost");
    return local and given == port;
}

const t = std.testing;

test "refusals: a bad hash, a path outside the commit, a missing or long query, a foreign host" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const io = t.io;
    var cache: Cache = .{};
    const bad_hash = try answer(io, gpa, &cache, "/git/diff?c=HEAD&f=build.zig");
    try t.expectEqual(.bad_request, bad_hash.status);
    const dash = try answer(io, gpa, &cache, "/git/file?c=--output=x&f=build.zig");
    try t.expectEqual(.bad_request, dash.status);
    const first = try git(io, gpa, &.{ "rev-list", "--max-parents=0", "HEAD" }, 0);
    const head = std.mem.trimEnd(u8, first, "\n");
    const outside = try std.fmt.allocPrint(gpa, "/git/file?c={s}&f=/etc/passwd", .{head});
    try t.expectEqual(.bad_request, (try answer(io, gpa, &cache, outside)).status);
    try t.expectEqual(.bad_request, (try answer(io, gpa, &cache, "/git/search?q=")).status);
    try t.expectEqual(.bad_request, (try answer(io, gpa, &cache, "/git/search")).status);
    const too_long: [max_search + 1]u8 = @splat('a');
    const long = try std.mem.concat(gpa, u8, &.{ "/git/search?q=", &too_long });
    try t.expectEqual(.bad_request, (try answer(io, gpa, &cache, long)).status);
    try t.expectEqual(.not_found, (try answer(io, gpa, &cache, "/git/other")).status);
    try t.expect(loopback("127.0.0.1:47320", 47320) and loopback("localhost:47320", 47320));
    try t.expect(!loopback("evil.example:47320", 47320) and !loopback(null, 47320));
    try t.expect(!loopback("127.0.0.1:80", 47320) and !loopback("127.0.0.1", 47320));
}

test "query decodes percent and plus; a literal regex escapes every meta char" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try t.expectEqualStrings("a b/c", (try query(gpa, "/x?q=a+b%2Fc&f=1", "q")).?);
    try t.expectEqualStrings("1", (try query(gpa, "/x?q=a&f=1", "f")).?);
    try t.expect(try query(gpa, "/x?q=a", "f") == null);
    try t.expectError(error.BadQuery, query(gpa, "/x?q=a%2", "q"));
    try t.expectError(error.BadQuery, query(gpa, "/x?q=%zz", "q"));
    try t.expectEqualStrings("fn \\(a\\.b\\)\\*", try literal(gpa, "fn (a.b)*"));
    try t.expect(is_hash("0123456789abcdef0123456789abcdef01234567"));
    try t.expect(!is_hash("0123456789ABCDEF0123456789abcdef01234567") and !is_hash("work"));
}

test "jobs_of maps subs to their job; an older or broken open.json maps nothing" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const open =
        \\{"jobs": [{"id": "j", "title": "J", "topic": "w", "subs": [{"id": "s"}]}]}
    ;
    const jobs = try jobs_of(gpa, open);
    try t.expectEqualStrings("j", jobs.get("s").?.id);
    try t.expectEqualStrings("w", jobs.get("j").?.topic);
    try t.expectEqual(0, (try jobs_of(gpa, "[1, 2]")).count());
    try t.expectEqual(0, (try jobs_of(gpa, "{\"entries\": []}")).count());
    const old: history.Step = .{ .id = "s", .plain = "p", .note = "subs done" };
    const step = shown(old, jobs);
    try t.expectEqualStrings("j", step.job.?);
    try t.expect(step.closes);
}

test "the log of this repo: every commit, steps with their jobs, the pending part" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var cache: Cache = .{};
    defer {
        std.heap.page_allocator.free(cache.json);
        std.heap.page_allocator.free(cache.head);
    }
    const reply = try answer(t.io, gpa, &cache, "/git/log");
    const Log = struct { head: []const u8, commits: []const Commit, pending: Pending };
    const parsed = try std.json.parseFromSliceLeaky(Log, gpa, reply.body, .{});
    try t.expect(is_hash(parsed.head));
    const count = try git(t.io, gpa, &.{ "rev-list", "--count", "HEAD" }, 0);
    const commits = try std.fmt.parseInt(usize, std.mem.trimEnd(u8, count, "\n"), 10);
    try t.expectEqual(commits, parsed.commits.len);
    try t.expectEqualStrings(parsed.head, parsed.commits[0].hash);
}
