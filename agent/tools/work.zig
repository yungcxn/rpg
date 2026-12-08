//! work: the worklog as json, entries, levels, done history and debt

// work: the worklog as json. open.json holds the entries (id, state, after, notes) whose
// levels are computed from their after lists; done.jsonl is the finished history (100 lines);
// debt.json and budgets.json are the slow runtimes. Pretty printed, one field a line, so
// lane merges stay three way text merges. The board computes the same levels in js
// (tools/work_levels.json is the test vector both read).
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
const review_root = "Documents/rpg-review";

pub const State = enum { idea, ready, running, review, waits };

pub const Entry = struct {
    id: []const u8,
    title: []const u8,
    state: State,
    at: []const u8,
    after: []const []const u8 = &.{},
    notes: []const []const u8 = &.{},
    page: ?[]const u8 = null,
    job: ?[]const u8 = null,
    lane: ?[]const u8 = null,
    postponed: ?[]const u8 = null,
    est: ?u16 = null,
    // the topic order (the user 2026-12-08: weapons and leveling, then the morphs, then magic):
    // lower first, unset last
    prio: ?u8 = null,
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
    } else if (std.mem.eql(u8, cmd, "watch")) {
        try watch(io, arena, root, out);
    } else if (std.mem.eql(u8, cmd, "lint")) {
        var reviews: ?Io.Dir = null;
        if (init.environ_map.get("HOME")) |h| {
            const path = try std.fmt.allocPrint(arena, "{s}/{s}", .{ h, review_root });
            reviews = Io.Dir.openDirAbsolute(io, path, .{}) catch null;
        }
        if (try lint(arena, io, root, reviews, out) != 0) {
            try out.flush();
            std.process.exit(1);
        }
    } else {
        const usage = "usage: work lint | fmt | tree [--short] | done <id> <how> | now | watch\n";
        std.debug.print(usage, .{});
        std.process.exit(2);
    }
}

const watch_ms = 1000;

/// Polls open.json once a second and prints a line per entry added, gone or changed (state,
/// after, notes, page), flushed at once: a session streams it to act on the user's edits.
fn watch(io: Io, gpa: std.mem.Allocator, root: Io.Dir, out: *Io.Writer) !void {
    var arenas = [2]std.heap.ArenaAllocator{ .init(gpa), .init(gpa) };
    var side: u1 = 0;
    var text = try root.readFileAlloc(io, open_path, arenas[side].allocator(), .unlimited);
    var before = try std.json.parseFromSliceLeaky(Open, arenas[side].allocator(), text, .{});
    var bad: u64 = 0;
    while (true) {
        try io.sleep(.fromMilliseconds(watch_ms), .awake);
        const next = &arenas[side +% 1];
        _ = next.reset(.retain_capacity);
        const fresh = root.readFileAlloc(io, open_path, next.allocator(), .unlimited) catch
            continue;
        if (std.mem.eql(u8, fresh, text)) continue;
        const after = std.json.parseFromSliceLeaky(Open, next.allocator(), fresh, .{}) catch {
            const hash = std.hash.Wyhash.hash(0, fresh);
            if (hash != bad) try out.print("open.json: not valid json (mid edit?)\n", .{});
            bad = hash;
            try out.flush();
            continue;
        };
        try changes(before, after, out);
        try out.flush();
        side +%= 1;
        text = fresh;
        before = after;
    }
}

pub fn changes(before: Open, after: Open, out: *Io.Writer) !void {
    for (after.entries) |e| {
        const old = before.entries[
            index_of(before.entries, e.id) orelse {
                try out.print("added {s} ({t}): {s}\n", .{ e.id, e.state, e.title });
                continue;
            }
        ];
        if (old.state != e.state) try out.print("{s}: {t} -> {t}\n", .{ e.id, old.state, e.state });
        if (!same_list(old.after, e.after)) try out.print("{s}: after changed\n", .{e.id});
        if (!same_list(old.notes, e.notes)) try out.print("{s}: notes changed\n", .{e.id});
        if (!std.mem.eql(u8, old.page orelse "", e.page orelse "")) {
            try out.print("{s}: page {s}\n", .{ e.id, e.page orelse "removed" });
        }
    }
    for (before.entries) |e| {
        if (index_of(after.entries, e.id) == null) try out.print("gone {s}\n", .{e.id});
    }
}

fn same_list(a: []const []const u8, b: []const []const u8) bool {
    if (a.len != b.len) return false;
    for (a, b) |x, y| if (!std.mem.eql(u8, x, y)) return false;
    return true;
}

test "watch: added, gone, state, notes and after changes, one line each" {
    const e: Entry = .{ .id = "a", .title = "t", .state = .ready, .at = "2026-12-06 00:00" };
    var moved = e;
    moved.state = .waits;
    moved.notes = &.{"q"};
    const g: Entry = .{ .id = "g", .title = "gone", .state = .idea, .at = e.at };
    const n: Entry = .{ .id = "n", .title = "new", .state = .ready, .at = e.at };
    var buf: [256]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    try changes(.{ .entries = &.{ e, g } }, .{ .entries = &.{ moved, n } }, &w);
    try std.testing.expectEqualStrings(
        "a: ready -> waits\na: notes changed\nadded n (ready): new\ngone g\n",
        w.buffered(),
    );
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

/// Dependency depth per entry: 0 (level A) when its after list is empty, else one more than
/// its deepest after entry. Unknown ids are skipped (lint names them). cyclic is the first
/// entry in or behind a cycle.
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

/// The entries in board order: postponed last, then level, state rank, time stamp, id.
pub fn sorted(gpa: std.mem.Allocator, open: Open) !Open {
    const lv = try levels(gpa, open.entries);
    if (lv.cyclic != null) return error.Cycle;
    const idx = try gpa.alloc(usize, open.entries.len);
    for (idx, 0..) |*x, i| x.* = i;
    const Ctx = struct {
        entries: []const Entry,
        level: []const u8,
        fn less(c: @This(), a: usize, b: usize) bool {
            const ea = c.entries[a];
            const eb = c.entries[b];
            const pa = ea.postponed != null;
            const pb = eb.postponed != null;
            if (pa != pb) return pb;
            if (c.level[a] != c.level[b]) return c.level[a] < c.level[b];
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
    std.mem.sort(usize, idx, Ctx{ .entries = open.entries, .level = lv.level }, Ctx.less);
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

/// One line an entry: level (P postponed), time stamp, state, id, title; short prints only
/// what waits on the user or runs, then level A's ready ids on one line (the start hook).
pub fn tree(gpa: std.mem.Allocator, open: Open, short: bool, out: *Io.Writer) !void {
    const sort = try sorted(gpa, open);
    const lv = try levels(gpa, sort.entries);
    var ready: std.ArrayList([]const u8) = .empty;
    for (sort.entries, lv.level) |e, l| {
        const live = e.postponed == null;
        if (short) {
            if (!live or e.state == .idea) continue;
            if (e.state == .ready) {
                if (l == 0) try ready.append(gpa, e.id);
                continue;
            }
        }
        const letter: u8 = if (live) 'A' + l else 'P';
        try out.print("{c} {s} {s:<7} {s}: {s}\n", .{
            letter, e.at, @tagName(e.state), e.id, e.title,
        });
    }
    if (ready.items.len == 0) return;
    try out.print("A ready: {s}\n", .{try std.mem.join(gpa, ", ", ready.items)});
}

fn format(io: Io, gpa: std.mem.Allocator, root: Io.Dir) !void {
    const open = try sorted(gpa, try load(Open, io, gpa, root, open_path));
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
    var keep: std.ArrayList(Entry) = .empty;
    for (open.entries, 0..) |e, i| {
        if (i == at) continue;
        var copy = e;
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

/// A review or waits entry, or any close by answer, names its follow up: "next: <id>"
/// with an open entry other than itself, or "nothing to build"; a lane merge needs neither.
pub fn follow_up_named(entries: []const Entry, judged: Entry, how: []const u8) bool {
    const by_answer = std.mem.startsWith(u8, how, "answered");
    const judged_state = judged.state == .review or judged.state == .waits;
    if (!by_answer and !judged_state) return true;
    if (std.mem.indexOf(u8, how, "nothing to build") != null) return true;
    const marker = "next: ";
    const start = (std.mem.indexOf(u8, how, marker) orelse return false) + marker.len;
    var ids = std.mem.tokenizeAny(u8, how[start..], ", );");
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

// the review pages live in main's home, a lane's entry names a page only main has yet
fn linked_worktree(io: Io, root: Io.Dir) bool {
    const st = root.statFile(io, ".git", .{}) catch return false;
    return st.kind == .file;
}

/// Prints one line per problem (file and entry id), returns their count. A linked worktree
/// skips the page check.
pub fn lint(
    gpa: std.mem.Allocator,
    io: Io,
    root: Io.Dir,
    reviews: ?Io.Dir,
    out: *Io.Writer,
) !usize {
    var hits: usize = 0;
    const pages = if (linked_worktree(io, root)) null else reviews;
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
        // every level holds only startable work: what waits on the user is always level A,
        // and work blocked on the user lists the question entry in its after list
        const on_user = e.state == .review or e.state == .waits;
        if (on_user and e.after.len != 0)
            try p.say("a {s} entry waits on the user alone: its after stays empty, work that " ++
                "needs the answer lists this entry instead", .{@tagName(e.state)});
        if ((e.state == .review) != (e.page != null))
            try p.say("a page goes with state review, and only there", .{});
        if (e.job != null and e.state != .running) try p.say("a job goes with state running", .{});
        if (e.page) |page| if (std.mem.indexOfScalar(u8, page, '/') != null)
            try p.say("page {s} is a path: the dir name alone (the hook matches it)", .{page});
        if (e.page) |page| if (reviews) |dir| {
            _ = dir.statFile(io, page, .{}) catch
                try p.say("page {s} is not in the review dir", .{page});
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

test "levels: the shared vector the board's js reads too" {
    const Case = struct {
        entries: []const struct { id: []const u8, after: []const []const u8 },
        levels: []const u8,
    };
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const vector = try std.json.parseFromSliceLeaky(
        struct { cases: []const Case },
        gpa,
        @embedFile("work_levels.json"),
        .{},
    );
    for (vector.cases) |c| {
        const es = try gpa.alloc(Entry, c.entries.len);
        for (c.entries, es) |src, *dst| dst.* = entry(src.id, src.after);
        try t.expectEqualSlices(u8, c.levels, (try levels(gpa, es)).level);
    }
}

test "sorted: postponed last, then level, then time, and tree prints it" {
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
        "A 2026-12-04 09:00 idea    z: t\nA 2026-12-05 00:00 idea    a: t\n" ++
        "B 2026-12-05 00:00 review  b: t\nP 2026-12-05 00:00 idea    p: t\n";
    try t.expectEqualStrings(want, w.buffered());
    w = .fixed(&buf);
    es[0].after = &.{"a"};
    es[0].state = .idea;
    try tree(gpa, .{ .entries = &es }, true, &w);
    try t.expect(std.mem.indexOf(u8, w.buffered(), " b: ") == null);
    w = .fixed(&buf);
    es[3].state = .ready;
    try tree(gpa, .{ .entries = &es }, true, &w);
    try t.expectEqualStrings("A ready: z\n", w.buffered());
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
    pathed[0].page = "../rpg-review/2026-12-08-x";
    const pathed_text = try render(gpa, Open{ .entries = &pathed });
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = pathed_text });
    w = .fixed(&buf);
    _ = try lint(gpa, io, tmp.dir, null, &w);
    const said = w.buffered();
    try t.expect(std.mem.indexOf(u8, said, "r: page ../rpg-review/2026-12-08-x is a path") != null);
    var good = [_]Entry{ entry("a", &.{}), entry("b", &.{"a"}) };
    const good_text = try render(gpa, Open{ .entries = &good });
    try tmp.dir.writeFile(io, .{ .sub_path = open_path, .data = good_text });
    w = .fixed(&buf);
    try t.expectEqual(0, try lint(gpa, io, tmp.dir, null, &w));
}

test "lint checks a page in the review dir, a linked worktree skips the check" {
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
    try t.expect(std.mem.indexOf(u8, w.buffered(), "page gone is not in the review dir") != null);
    try tmp.dir.writeFile(io, .{ .sub_path = ".git", .data = "gitdir: elsewhere\n" });
    w = .fixed(&buf);
    _ = try lint(gpa, io, tmp.dir, reviews.dir, &w);
    try t.expect(std.mem.indexOf(u8, w.buffered(), "review dir") == null);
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
    try finish(io, gpa, tmp.dir, "a", "merged lane x");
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
    const es = [_]Entry{ review, entry("build", &.{}), entry("lane", &.{}) };
    try t.expect(!follow_up_named(&es, review, "answered: nice"));
    try t.expect(!follow_up_named(&es, review, "merged lane x"));
    try t.expect(!follow_up_named(&es, review, "answered: nice; next: gone"));
    try t.expect(!follow_up_named(&es, review, "answered: nice; next: page"));
    try t.expect(follow_up_named(&es, review, "answered: nice; next: build"));
    try t.expect(follow_up_named(&es, review, "merged lane x; next: build, lane"));
    try t.expect(follow_up_named(&es, review, "answered: nothing to build"));
    try t.expect(!follow_up_named(&es, es[1], "answered: q settled"));
    try t.expect(follow_up_named(&es, es[1], "merged lane x"));
}

test "stamps and ids" {
    try t.expect(stamp("2026-12-05 00:00") and !stamp("2026-12-05T00:00") and !stamp("x"));
    try t.expect(kebab("tree-seam-2") and !kebab("Tree") and !kebab(""));
}
