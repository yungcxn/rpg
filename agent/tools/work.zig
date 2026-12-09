//! work: the worklog as json, entries, sections, done history and debt

// work: the worklog as json. open.json holds the entries (id, state, after, notes) in three
// sections: next (after empty), future work (waits on another entry), postponed; fmt keeps
// the file in board order, so the board only groups it. done.jsonl is the finished history
// (100 lines); debt.json and budgets.json are the slow runtimes. Pretty printed, one field a
// line, so diffs stay small.
// usage: zig run agent/tools/work.zig -- lint | fmt | tree [--short] | done <id> <how> | now
const std = @import("std");
const Io = std.Io;

pub const open_path = "agent/open.json";
pub const done_path = "agent/done.jsonl";
pub const debt_path = "agent/debt.json";
pub const budgets_path = "agent/budgets.json";
pub const max_done = 100;
pub const max_title = 70;
const max_note = 90;
const max_notes = 3;
pub const pages_path = "agent/pages";

pub const State = enum { idea, ready, running, review, waits };

pub const Entry = struct {
    id: []const u8,
    title: []const u8,
    state: State,
    at: []const u8,
    after: []const []const u8 = &.{},
    notes: []const []const u8 = &.{},
    page: ?[]const u8 = null,
    postponed: ?[]const u8 = null,
    est: ?u16 = null,
    // the topic order (the user 2026-12-08: weapons and leveling, then the morphs, then magic):
    // lower first, unset last
    prio: ?u8 = null,
    // when the line of work it belongs to began (the user 2026-12-09: "finishing first what was
    // started - fully"): set as it starts running, handed on to its follow ups
    begun: ?[]const u8 = null,
};
pub const Open = struct { entries: []const Entry = &.{} };

pub const Done = struct { at: []const u8, id: []const u8, title: []const u8, how: []const u8 };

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
    var fw = Io.File.stdout().writer(io, &buf);
    const out = &fw.interface;
    defer out.flush() catch {};
    const root = Io.Dir.cwd();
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
pub fn now(io: Io, gpa: std.mem.Allocator) ![]const u8 {
    const r = try std.process.run(gpa, io, .{ .argv = &.{ "date", "+%Y-%m-%d %H:%M" } });
    return std.mem.trimEnd(u8, r.stdout, "\n");
}

pub fn load(comptime T: type, io: Io, gpa: std.mem.Allocator, root: Io.Dir, path: []const u8) !T {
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

/// Dependency depth per entry: 0 (next) when its after list is empty, else one more than its
/// deepest after entry; future work sorts by it. Unknown ids are skipped (lint names them).
/// cyclic is the first entry in or behind a cycle.
pub const Levels = struct { level: []u8, cyclic: ?usize };

pub fn levels(gpa: std.mem.Allocator, entries: []const Entry) !Levels {
    const lv = try gpa.alloc(u8, entries.len);
    @memset(lv, 0);
    var changed = true;
    var pass: usize = 0;
    while (changed and pass <= entries.len) : (pass += 1) {
        changed = false;
        for (entries, 0..) |e, i| for (e.after) |a| {
            const j = index_of(entries, a) orelse continue;
            if (lv[j] + 1 > lv[i]) {
                lv[i] = lv[j] + 1;
                changed = true;
            }
        };
    }
    var cyclic: ?usize = null;
    if (changed) for (lv, 0..) |l, i| if (l > entries.len) {
        cyclic = i;
        break;
    };
    return .{ .level = lv, .cyclic = cyclic };
}

fn index_of(entries: []const Entry, id: []const u8) ?usize {
    for (entries, 0..) |e, i| if (std.mem.eql(u8, e.id, id)) return i;
    return null;
}

/// Each entry's line of work: its own begun, or the earliest begun of the entries waiting on it,
/// so what a started line needs first sorts with it.
pub fn work_lines(gpa: std.mem.Allocator, entries: []const Entry) ![]?[]const u8 {
    const begun = try gpa.alloc(?[]const u8, entries.len);
    for (entries, begun) |e, *b| b.* = e.begun;
    var changed = true;
    var pass: usize = 0;
    while (changed and pass <= entries.len) : (pass += 1) {
        changed = false;
        for (entries, 0..) |e, i| {
            const mine = begun[i] orelse continue;
            for (e.after) |a| {
                const j = index_of(entries, a) orelse continue;
                if (begun[j] == null or std.mem.order(u8, mine, begun[j].?) == .lt) {
                    begun[j] = mine;
                    changed = true;
                }
            }
        }
    }
    return begun;
}

/// The entries in board order: postponed last, then depth, begun lines oldest first, prio,
/// estimate, state rank, time stamp, id.
pub fn sorted(gpa: std.mem.Allocator, open: Open) !Open {
    const lv = try levels(gpa, open.entries);
    if (lv.cyclic != null) return error.Cycle;
    const line = try work_lines(gpa, open.entries);
    const idx = try gpa.alloc(usize, open.entries.len);
    for (idx, 0..) |*x, i| x.* = i;
    const Ctx = struct {
        entries: []const Entry,
        level: []const u8,
        line: []const ?[]const u8,
        fn less(c: @This(), a: usize, b: usize) bool {
            const ea = c.entries[a];
            const eb = c.entries[b];
            const pa = ea.postponed != null;
            const pb = eb.postponed != null;
            if (pa != pb) return pb;
            if (c.level[a] != c.level[b]) return c.level[a] < c.level[b];
            const la = c.line[a];
            const lb = c.line[b];
            if ((la == null) != (lb == null)) return la != null;
            if (la != null) {
                const o = std.mem.order(u8, la.?, lb.?);
                if (o != .eq) return o == .lt;
            }
            if (startable(ea.state) and startable(eb.state)) {
                const qa = ea.prio orelse std.math.maxInt(u8);
                const qb = eb.prio orelse std.math.maxInt(u8);
                if (qa != qb) return qa < qb;
                const ma = ea.est orelse std.math.maxInt(u16);
                const mb = eb.est orelse std.math.maxInt(u16);
                if (ma != mb) return ma < mb;
            }
            if (ea.state != eb.state) return rank(ea.state) < rank(eb.state);
            const o = std.mem.order(u8, ea.at, eb.at);
            if (o != .eq) return o == .lt;
            return std.mem.order(u8, ea.id, eb.id) == .lt;
        }
    };
    const ctx: Ctx = .{ .entries = open.entries, .level = lv.level, .line = line };
    std.mem.sort(usize, idx, ctx, Ctx.less);
    const out = try gpa.alloc(Entry, idx.len);
    for (idx, out) |i, *e| e.* = open.entries[i];
    return .{ .entries = out };
}

/// ready and idea entries sort by their estimated minutes first (the user 2026-12-07: the
/// shortest first, so the most gets done), unestimated last
fn startable(state: State) bool {
    return state == .ready or state == .idea;
}

test "sorted: ready and idea by estimate, shortest first, unestimated last" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const open: Open = .{ .entries = &.{
        .{ .id = "none", .title = "t", .state = .ready, .at = "1" },
        .{ .id = "long", .title = "t", .state = .ready, .at = "1", .est = 90 },
        .{ .id = "short", .title = "t", .state = .idea, .at = "2", .est = 10 },
        .{ .id = "run", .title = "t", .state = .running, .at = "3", .est = 5 },
    } };
    const out = try sorted(arena.allocator(), open);
    const want = [_][]const u8{ "run", "short", "long", "none" };
    for (want, out.entries) |id, e| try std.testing.expectEqualStrings(id, e.id);
}

test "sorted: prio before estimate, unset prio last" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const open: Open = .{ .entries = &.{
        .{ .id = "short", .title = "t", .state = .ready, .at = "1", .est = 10 },
        .{ .id = "morph", .title = "t", .state = .ready, .at = "1", .est = 30, .prio = 2 },
        .{ .id = "weapon", .title = "t", .state = .idea, .at = "1", .est = 90, .prio = 1 },
    } };
    const out = try sorted(arena.allocator(), open);
    const want = [_][]const u8{ "weapon", "morph", "short" };
    for (want, out.entries) |id, e| try std.testing.expectEqualStrings(id, e.id);
}

test "sorted: a begun line first, the oldest line first, and what it waits on with it" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const open: Open = .{ .entries = &.{
        .{ .id = "top", .title = "t", .state = .ready, .at = "1", .est = 10, .prio = 0 },
        .{ .id = "later", .title = "t", .state = .ready, .at = "1", .est = 90, .begun = "3" },
        .{ .id = "first", .title = "t", .state = .ready, .at = "1", .est = 90, .begun = "2" },
        .{ .id = "needed", .title = "t", .state = .ready, .at = "1", .est = 300, .prio = 9 },
        .{
            .id = "rest",
            .title = "t",
            .state = .ready,
            .at = "1",
            .after = &.{"needed"},
            .begun = "1",
        },
    } };
    const out = try sorted(arena.allocator(), open);
    const want = [_][]const u8{ "needed", "first", "later", "top", "rest" };
    for (want, out.entries) |id, e| try std.testing.expectEqualStrings(id, e.id);
}

test "begin_running stamps a running entry once; next names hand the line on" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const open: Open = .{ .entries = &.{
        .{ .id = "run", .title = "t", .state = .running, .at = "5" },
        .{ .id = "kept", .title = "t", .state = .running, .at = "6", .begun = "2" },
        .{ .id = "idle", .title = "t", .state = .ready, .at = "7" },
    } };
    const out = try begin_running(arena.allocator(), open);
    try std.testing.expectEqualStrings("5", out.entries[0].begun.?);
    try std.testing.expectEqualStrings("2", out.entries[1].begun.?);
    try std.testing.expect(out.entries[2].begun == null);
    try std.testing.expect(names_next("answered: yes; next: a, b", "b"));
    try std.testing.expect(!names_next("built in main", "b"));
    try std.testing.expect(!names_next("answered; next: ab", "b"));
}

// what waits on the user first, then what runs, then what is ready
fn rank(state: State) u8 {
    return switch (state) {
        .review => 0,
        .waits => 1,
        .running => 2,
        .ready => 3,
        .idea => 4,
    };
}

pub const Section = enum { next, future, postponed };

pub fn section(e: Entry) Section {
    if (e.postponed != null) return .postponed;
    return if (e.after.len == 0) .next else .future;
}

/// One line an entry: section, time stamp, state, id, title; short prints only what waits on
/// the user or runs, then the first ready ids of next in order on one line (the start hook).
pub fn tree(gpa: std.mem.Allocator, open: Open, short: bool, out: *Io.Writer) !void {
    const sort = try sorted(gpa, open);
    var ready: std.ArrayList([]const u8) = .empty;
    for (sort.entries) |e| {
        const in = section(e);
        if (short) {
            if (in != .next or e.state == .idea) continue;
            if (e.state == .ready) {
                if (ready.items.len < short_ready) try ready.append(gpa, e.id);
                continue;
            }
        }
        try out.print("{s:<9} {s} {s:<7} {s}: {s}\n", .{
            @tagName(in), e.at, @tagName(e.state), e.id, e.title,
        });
    }
    if (ready.items.len == 0) return;
    try out.print("next ready: {s}\n", .{try std.mem.join(gpa, ", ", ready.items)});
}

const short_ready = 8;

fn format(io: Io, gpa: std.mem.Allocator, root: Io.Dir) !void {
    const open = try sorted(gpa, try begin_running(gpa, try load(Open, io, gpa, root, open_path)));
    try root.writeFile(io, .{ .sub_path = open_path, .data = try render(gpa, open) });
    const debt = try load(Debt, io, gpa, root, debt_path);
    try root.writeFile(io, .{ .sub_path = debt_path, .data = try render(gpa, debt) });
    const budgets = try load(Budgets, io, gpa, root, budgets_path);
    try root.writeFile(io, .{ .sub_path = budgets_path, .data = try render(gpa, budgets) });
}

/// The entry leaves open.json (its id from every after list), a line joins done.jsonl.
pub fn finish(io: Io, gpa: std.mem.Allocator, root: Io.Dir, id: []const u8, how: []const u8) !void {
    const open = try load(Open, io, gpa, root, open_path);
    const at = index_of(open.entries, id) orelse return error.UnknownId;
    if (!follow_up_named(open.entries, open.entries[at], how)) {
        std.debug.print(
            "work done {s}: a judged entry names what gets built next: \"... next: <id>\" " ++
                "(an open entry) or \"nothing to build\" (the user 2026-12-07: never lose work)\n",
            .{id},
        );
        return error.FollowUpMissing;
    }
    const closed = open.entries[at];
    const began = closed.begun orelse closed.at;
    var keep: std.ArrayList(Entry) = .empty;
    for (open.entries, 0..) |e, i| {
        if (i == at) continue;
        var copy = e;
        if (copy.begun == null and names_next(how, e.id)) copy.begun = began;
        var after: std.ArrayList([]const u8) = .empty;
        for (e.after) |a| if (!std.mem.eql(u8, a, id)) try after.append(gpa, a);
        copy.after = after.items;
        try keep.append(gpa, copy);
    }
    const text = root.readFileAlloc(io, done_path, gpa, .unlimited) catch "";
    const line = try std.json.Stringify.valueAlloc(gpa, Done{
        .at = try now(io, gpa),
        .id = id,
        .title = open.entries[at].title,
        .how = how,
    }, .{});
    const updated = try sorted(gpa, .{ .entries = keep.items });
    try root.writeFile(io, .{ .sub_path = done_path, .data = try appended(gpa, text, line) });
    try root.writeFile(io, .{ .sub_path = open_path, .data = try render(gpa, updated) });
}

/// A running entry without a begun takes its time stamp: its line of work began then.
pub fn begin_running(gpa: std.mem.Allocator, open: Open) !Open {
    const out = try gpa.dupe(Entry, open.entries);
    for (out) |*e| {
        if (e.state == .running and e.begun == null) e.begun = e.at;
    }
    return .{ .entries = out };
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

/// A review or waits entry, or any close by answer, names its follow up: "next: <id>"
/// with an open entry other than itself, or "nothing to build"; built work needs neither.
pub fn follow_up_named(entries: []const Entry, judged: Entry, how: []const u8) bool {
    const by_answer = std.mem.startsWith(u8, how, "answered");
    const judged_state = judged.state == .review or judged.state == .waits;
    if (!by_answer and !judged_state) return true;
    if (std.mem.indexOf(u8, how, "nothing to build") != null) return true;
    if (std.mem.indexOf(u8, how, "next: ") == null) return false;
    var ids = next_ids(how);
    var named = false;
    while (ids.next()) |next_id| {
        if (std.mem.eql(u8, next_id, judged.id)) return false;
        if (index_of(entries, next_id) == null) return false;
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
    io: Io,
    root: Io.Dir,
    pages: ?Io.Dir,
    out: *Io.Writer,
) !usize {
    var hits: usize = 0;
    const open_text = root.readFileAlloc(io, open_path, gpa, .unlimited) catch |e| {
        try out.print("{s}: {s}\n", .{ open_path, @errorName(e) });
        return 1;
    };
    if (std.json.parseFromSliceLeaky(Open, gpa, open_text, .{})) |open| {
        hits += try lint_entries(gpa, open, pages, io, out);
    } else |e| {
        try out.print("{s}: {s}\n", .{ open_path, @errorName(e) });
        hits += 1;
    }
    hits += try lint_pretty(Open, gpa, open_text, open_path, true, out);
    hits += try lint_file(Debt, io, gpa, root, debt_path, out);
    hits += try lint_file(Budgets, io, gpa, root, budgets_path, out);
    hits += try lint_done(io, gpa, root, out);
    return hits;
}

fn lint_file(
    comptime T: type,
    io: Io,
    gpa: std.mem.Allocator,
    root: Io.Dir,
    path: []const u8,
    out: *Io.Writer,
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
    out: *Io.Writer,
) !usize {
    var value = std.json.parseFromSliceLeaky(T, gpa, text, .{}) catch |e| {
        try out.print("{s}: {s}\n", .{ path, @errorName(e) });
        return 1;
    };
    if (sort) value = sorted(gpa, value) catch return 0; // lint_entries names the cycle
    if (std.mem.eql(u8, text, try render(gpa, value))) return 0;
    try out.print("{s}: not pretty printed or sorted (work fmt)\n", .{path});
    return 1;
}

fn lint_done(io: Io, gpa: std.mem.Allocator, root: Io.Dir, out: *Io.Writer) !usize {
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

fn lint_entries(
    gpa: std.mem.Allocator,
    open: Open,
    reviews: ?Io.Dir,
    io: Io,
    out: *Io.Writer,
) !usize {
    var hits: usize = 0;
    for (open.entries, 0..) |e, i| {
        const Problem = struct {
            out: *Io.Writer,
            id: []const u8,
            hits: *usize,
            fn say(p: @This(), comptime fmt: []const u8, args: anytype) !void {
                try p.out.print(open_path ++ ": {s}: " ++ fmt ++ "\n", .{p.id} ++ args);
                p.hits.* += 1;
            }
        };
        const p: Problem = .{ .out = out, .id = e.id, .hits = &hits };
        if (!kebab(e.id)) try p.say("id is not kebab case", .{});
        for (open.entries[0..i]) |o| if (std.mem.eql(u8, o.id, e.id))
            try p.say("duplicate id", .{});
        if (e.title.len == 0 or chars(e.title) > max_title)
            try p.say("title empty or over {d} chars", .{max_title});
        if (!stamp(e.at)) try p.say("at is not YYYY-MM-DD HH:MM", .{});
        if (e.notes.len > max_notes) try p.say("more than {d} notes", .{max_notes});
        for (e.notes) |n| if (chars(n) > max_note) try p.say("a note over {d} chars", .{max_note});
        for (e.after) |a| {
            if (std.mem.eql(u8, a, e.id)) try p.say("after itself", .{});
            if (index_of(open.entries, a) == null) try p.say("after {s} does not exist", .{a});
        }
        if (e.postponed) |why| if (why.len == 0) try p.say("postponed with no reason", .{});
        // what waits on the user is always in next, and work blocked on the user lists the
        // question entry in its after list
        const on_user = e.state == .review or e.state == .waits;
        if (on_user and e.after.len != 0)
            try p.say("a {s} entry waits on the user alone: its after stays empty, work that " ++
                "needs the answer lists this entry instead", .{@tagName(e.state)});
        if ((e.state == .review) != (e.page != null))
            try p.say("a page goes with state review, and only there", .{});
        if (e.page) |page| if (std.mem.indexOfScalar(u8, page, '/') != null)
            try p.say("page {s} is a path: the dir name alone (the hook matches it)", .{page});
        if (e.page) |page| if (reviews) |dir| {
            _ = dir.statFile(io, page, .{}) catch
                try p.say("page {s} is not in " ++ pages_path, .{page});
        };
    }
    if ((try levels(gpa, open.entries)).cyclic) |c| {
        try out.print("{s}: {s}: in or behind a cycle of after lists\n", .{
            open_path, open.entries[c].id,
        });
        hits += 1;
    }
    return hits;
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

fn entry(id: []const u8, after: []const []const u8) Entry {
    return .{ .id = id, .title = "t", .state = .idea, .at = "2026-12-05 00:00", .after = after };
}

test "levels: a dependency is one level deeper than its deepest after" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const es = [_]Entry{
        entry("c", &.{ "a", "b" }), entry("a", &.{}), entry("b", &.{"a"}), entry("d", &.{}),
    };
    const lv = try levels(arena.allocator(), &es);
    try t.expectEqualSlices(u8, &.{ 2, 0, 1, 0 }, lv.level);
    try t.expect(lv.cyclic == null);
}

test "levels: a cycle is found, unknown ids are skipped" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const es = [_]Entry{ entry("a", &.{"b"}), entry("b", &.{"a"}), entry("c", &.{"zz"}) };
    const lv = try levels(arena.allocator(), &es);
    try t.expect(lv.cyclic != null and lv.cyclic.? < 2);
    try t.expectEqual(0, lv.level[2]);
}

test "sorted: postponed last, then depth, then time, and tree prints it" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var es = [_]Entry{ entry("b", &.{"a"}), entry("p", &.{}), entry("a", &.{}), entry("z", &.{}) };
    es[1].postponed = "later";
    es[3].at = "2026-12-04 09:00";
    es[0].state = .review;
    es[0].page = "pg";
    var buf: [512]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    try tree(gpa, .{ .entries = &es }, false, &w);
    const want =
        "next      2026-12-04 09:00 idea    z: t\nnext      2026-12-05 00:00 idea    a: t\n" ++
        "future    2026-12-05 00:00 review  b: t\npostponed 2026-12-05 00:00 idea    p: t\n";
    try t.expectEqualStrings(want, w.buffered());
    w = .fixed(&buf);
    es[0].after = &.{"a"};
    es[0].state = .idea;
    try tree(gpa, .{ .entries = &es }, true, &w);
    try t.expect(std.mem.indexOf(u8, w.buffered(), " b: ") == null);
    w = .fixed(&buf);
    es[3].state = .ready;
    try tree(gpa, .{ .entries = &es }, true, &w);
    try t.expectEqualStrings("next ready: z\n", w.buffered());
}

test "render: one field a line, null fields left out, round trip" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var e = entry("a", &.{});
    e.notes = &.{"n"};
    const text = try render(gpa, Open{ .entries = &.{e} });
    const want =
        \\{
        \\  "entries": [
        \\    {
        \\      "id": "a",
        \\      "title": "t",
        \\      "state": "idea",
        \\      "at": "2026-12-05 00:00",
        \\      "after": [],
        \\      "notes": [
        \\        "n"
        \\      ]
        \\    }
        \\  ]
        \\}
        \\
    ;
    try t.expectEqualStrings(want, text);
    const back = try std.json.parseFromSliceLeaky(Open, gpa, text, .{});
    try t.expectEqualStrings("a", back.entries[0].id);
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

test "lint names the entry and the problem" {
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    const io = t.io;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent");
    try tmp.dir.writeFile(io, .{ .sub_path = debt_path, .data = "{\n  \"entries\": []\n}\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = budgets_path, .data = "{\n  \"budgets\": []\n}\n" });
    var bad = [_]Entry{ entry("a", &.{"nope"}), entry("a", &.{}) };
    const long: [71]u8 = @splat('x');
    bad[1].title = &long;
    bad[1].state = .review;
    const bad_text = try render(gpa, Open{ .entries = &bad });
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = bad_text });
    var buf: [2048]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    try t.expect(try lint(gpa, io, tmp.dir, null, &w) >= 4);
    const text = w.buffered();
    try t.expect(std.mem.indexOf(u8, text, "a: after nope does not exist") != null);
    try t.expect(std.mem.indexOf(u8, text, "a: duplicate id") != null);
    try t.expect(std.mem.indexOf(u8, text, "a: title empty or over 70") != null);
    try t.expect(std.mem.indexOf(u8, text, "a: a page goes with state review") != null);
    var blocked = [_]Entry{ entry("w", &.{"x"}), entry("x", &.{}) };
    blocked[0].state = .waits;
    const blocked_text = try render(gpa, Open{ .entries = &blocked });
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = blocked_text });
    w = .fixed(&buf);
    _ = try lint(gpa, io, tmp.dir, null, &w);
    try t.expect(std.mem.indexOf(u8, w.buffered(), "w: a waits entry waits on the user") != null);
    var pathed = [_]Entry{entry("r", &.{})};
    pathed[0].state = .review;
    pathed[0].page = "agent/pages/2026-12-08-x";
    const pathed_text = try render(gpa, Open{ .entries = &pathed });
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = pathed_text });
    w = .fixed(&buf);
    _ = try lint(gpa, io, tmp.dir, null, &w);
    const said = w.buffered();
    try t.expect(std.mem.indexOf(u8, said, "r: page agent/pages/2026-12-08-x is a path") != null);
    var good = [_]Entry{ entry("a", &.{}), entry("b", &.{"a"}) };
    const good_text = try render(gpa, Open{ .entries = &good });
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = good_text });
    w = .fixed(&buf);
    try t.expectEqual(0, try lint(gpa, io, tmp.dir, null, &w));
}

test "lint checks a page in the pages dir" {
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    var reviews = t.tmpDir(.{});
    defer reviews.cleanup();
    const io = t.io;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent");
    try tmp.dir.writeFile(io, .{ .sub_path = debt_path, .data = "{\n  \"entries\": []\n}\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = budgets_path, .data = "{\n  \"budgets\": []\n}\n" });
    var paged = [_]Entry{entry("a", &.{})};
    paged[0].state = .review;
    paged[0].page = "gone";
    const text = try render(gpa, Open{ .entries = &paged });
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = text });
    var buf: [2048]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    _ = try lint(gpa, io, tmp.dir, reviews.dir, &w);
    try t.expect(std.mem.indexOf(u8, w.buffered(), "page gone is not in agent/pages") != null);
}

test "done removes the entry, its id from after lists, and stamps the history" {
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    const io = t.io;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "agent");
    const es = [_]Entry{ entry("a", &.{}), entry("b", &.{"a"}) };
    const text = try render(gpa, Open{ .entries = &es });
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = text });
    try finish(io, gpa, tmp.dir, "a", "built in main");
    const open = try load(Open, io, gpa, tmp.dir, open_path);
    try t.expectEqual(1, open.entries.len);
    try t.expectEqual(0, open.entries[0].after.len);
    const done = try tmp.dir.readFileAlloc(io, done_path, gpa, .unlimited);
    try t.expect(std.mem.indexOf(u8, done, "\"id\":\"a\"") != null);
    try t.expectError(error.UnknownId, finish(io, gpa, tmp.dir, "a", "x"));
}

test "done: a judged entry names its follow up or says nothing to build" {
    var review = entry("page", &.{});
    review.state = .review;
    const es = [_]Entry{ review, entry("build", &.{}), entry("sound", &.{}) };
    try t.expect(!follow_up_named(&es, review, "answered: nice"));
    try t.expect(!follow_up_named(&es, review, "built in main"));
    try t.expect(!follow_up_named(&es, review, "answered: nice; next: gone"));
    try t.expect(!follow_up_named(&es, review, "answered: nice; next: page"));
    try t.expect(follow_up_named(&es, review, "answered: nice; next: build"));
    try t.expect(follow_up_named(&es, review, "built in main; next: build, sound"));
    try t.expect(follow_up_named(&es, review, "answered: nothing to build"));
    try t.expect(!follow_up_named(&es, es[1], "answered: q settled"));
    try t.expect(follow_up_named(&es, es[1], "built in main"));
}

test "stamps and ids" {
    try t.expect(stamp("2026-12-05 00:00") and !stamp("2026-12-05T00:00") and !stamp("x"));
    try t.expect(kebab("tree-seam-2") and !kebab("Tree") and !kebab(""));
}
