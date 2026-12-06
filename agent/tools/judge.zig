//! crew judge: the art judge over cases from a template

// crew judge: the art judge (playbooks/art.txt) over cases, from a template. A case is two
// sides as the user sees them on a review page (agent/crew/calibrate/cases.txt has the format);
// every case is judged twice, as written (ab) and with left and right swapped (ba), its
// pictures made by px pair in a cpu slot (heavy.zig). A case's verdict is the side both orders
// pick, a tie when they differ. Cases with the user's answer are scored: agreement, each order
// alone, how often the left side won (position bias), and the spend.
// usage: zig run agent/tools/crew.zig -- judge <cases.txt> <template> <run dir> [--set s]
//        [--ids a,b] [--order ab|ba|both] [--batch k] [--par n] [--opus] [--usd n]
//        [--score] (only score the run dir's results)
// template: first line `images pair` (one picture per tab, both sides, base gold, a diff row)
// or `images film` (one picture per side, all tabs: today's critic films); then the prompt
// with {dir}, {file:<path>}, {taste:<path>} (agent/taste.txt's verdicts without those of
// the run's cases: no answer leaks) and one block between lines {each} and {end} per case:
// {id} {q} {left} {right} {base} {images}. The judge ends with a line
// `verdict <id> left|right|tie` per case.
const std = @import("std");
const Io = std.Io;
const crew = @import("crew.zig");
const heavy = @import("heavy.zig");

pub const Side = enum { left, right, tie };
pub const Base = enum { none, left, right };
pub const Tab = struct { cell: []const u8, l: []const u8, r: []const u8 };

pub const Case = struct {
    id: []const u8,
    set: []const u8,
    q: []const u8 = "",
    left: []const u8 = "",
    right: []const u8 = "",
    base: Base = .none,
    tabs: []const Tab = &.{},
    answer: ?Side = null,
    // the user rejected both sides (uncanny, broken): scored by the judge's reject line
    rejected: bool = false,
    // the starts of the taste.txt entries that hold this case's verdict
    taste: []const []const u8 = &.{},

    fn swapped(c: Case, gpa: std.mem.Allocator) !Case {
        const tabs = try gpa.alloc(Tab, c.tabs.len);
        for (tabs, c.tabs) |*t, o| t.* = .{ .cell = o.cell, .l = o.r, .r = o.l };
        return .{
            .id = c.id,
            .set = c.set,
            .q = c.q,
            .left = c.right,
            .right = c.left,
            .base = switch (c.base) {
                .none => .none,
                .left => .right,
                .right => .left,
            },
            .tabs = tabs,
            .answer = if (c.answer) |a| flip(a) else null,
            .rejected = c.rejected,
            .taste = c.taste,
        };
    }
};

fn flip(s: Side) Side {
    return switch (s) {
        .left => .right,
        .right => .left,
        .tie => .tie,
    };
}

fn rest(line: []const u8, key: []const u8) ?[]const u8 {
    if (!std.mem.startsWith(u8, line, key) or line.len <= key.len or line[key.len] != ' ')
        return null;
    return std.mem.trim(u8, line[key.len + 1 ..], " ");
}

/// Cases from text: `root <dir>` (~ is home) once, then per case `case <id> <set>`, `q`,
/// `left`, `right`, `base left|right|none`, `tab <w>x<h> <left png> <right png>` lines,
/// `answer left|right`, `taste <start of a taste.txt entry>` lines; other lines (said, from,
/// notes) are for people.
pub fn parse_cases(gpa: std.mem.Allocator, text: []const u8, home: []const u8) ![]Case {
    var cases: std.ArrayList(Case) = .empty;
    var tabs: std.ArrayList(Tab) = .empty;
    var taste: std.ArrayList([]const u8) = .empty;
    var root: []const u8 = "";
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r");
        if (rest(line, "root")) |r| {
            root = if (std.mem.startsWith(u8, r, "~/"))
                try std.fs.path.join(gpa, &.{ home, r[2..] })
            else
                r;
        } else if (rest(line, "case")) |r| {
            try close_last(gpa, cases.items, &tabs, &taste);
            var it = std.mem.tokenizeScalar(u8, r, ' ');
            const id = it.next() orelse return error.Case;
            try cases.append(gpa, .{ .id = id, .set = it.next() orelse return error.Case });
        } else if (cases.items.len > 0) {
            const c = &cases.items[cases.items.len - 1];
            if (rest(line, "q")) |v| c.q = v;
            if (rest(line, "left")) |v| c.left = v;
            if (rest(line, "right")) |v| c.right = v;
            if (rest(line, "base")) |v| c.base = std.meta.stringToEnum(Base, v) orelse
                return error.Case;
            if (rest(line, "answer")) |v| c.answer = std.meta.stringToEnum(Side, v) orelse
                return error.Case;
            if (rest(line, "reject")) |v| c.rejected = std.mem.eql(u8, v, "both");
            if (rest(line, "taste")) |v| try taste.append(gpa, v);
            if (rest(line, "tab")) |v| {
                var it = std.mem.tokenizeScalar(u8, v, ' ');
                const cell = it.next() orelse return error.Case;
                const l = it.next() orelse return error.Case;
                const r = it.next() orelse return error.Case;
                try tabs.append(gpa, .{
                    .cell = cell,
                    .l = try std.fs.path.join(gpa, &.{ root, l }),
                    .r = try std.fs.path.join(gpa, &.{ root, r }),
                });
            }
        }
    }
    try close_last(gpa, cases.items, &tabs, &taste);
    for (cases.items) |c| if (c.tabs.len == 0) return error.Case;
    return cases.items;
}

fn close_last(
    gpa: std.mem.Allocator,
    cases: []Case,
    tabs: *std.ArrayList(Tab),
    taste: *std.ArrayList([]const u8),
) !void {
    if (cases.len == 0) return;
    cases[cases.len - 1].tabs = try tabs.toOwnedSlice(gpa);
    cases[cases.len - 1].taste = try taste.toOwnedSlice(gpa);
}

const Style = enum { pair, film };

/// The pictures of one case in one order (pair: one with both sides and every tab; film: one
/// per side): their paths for the prompt, px pair list lines.
fn pictures(gpa: std.mem.Allocator, style: Style, c: Case, job: []const u8) ![2][]const u8 {
    var names: std.ArrayList(u8) = .empty;
    var list: std.ArrayList(u8) = .empty;
    switch (style) {
        .pair => {
            const out = try std.fmt.allocPrint(gpa, "{s}/{s}.png", .{ job, c.id });
            try names.appendSlice(gpa, out);
            try list.print(gpa, "{s} {t}", .{ out, c.base });
            for (c.tabs) |t| try list.print(gpa, " {s}:{s}+{s}", .{ t.cell, t.l, t.r });
            try list.append(gpa, '\n');
        },
        .film => for ([_][]const u8{ "A", "B" }, 0..) |v, side| {
            const out = try std.fmt.allocPrint(gpa, "{s}/{s}-{s}.png", .{ job, c.id, v });
            try names.print(gpa, "{s}{s}", .{ if (side > 0) " " else "", out });
            try list.print(gpa, "{s} none", .{out});
            for (c.tabs) |t| {
                try list.print(gpa, " {s}:{s}", .{ t.cell, if (side == 0) t.l else t.r });
            }
            try list.append(gpa, '\n');
        },
    }
    return .{ names.items, list.items };
}

/// The verdicts of a taste file (entries start with their date, indented lines continue)
/// without the entries of the run's cases.
fn taste_for(gpa: std.mem.Allocator, text: []const u8, cases: []const Case) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var keep = false;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        if (line[0] != ' ') {
            keep = std.ascii.isDigit(line[0]);
            for (cases) |c| for (c.taste) |t| {
                keep = keep and !std.mem.startsWith(u8, line, t);
            };
        }
        if (keep) try out.print(gpa, "{s}\n", .{line});
    }
    return out.items;
}

const Template = struct { style: Style, head: []const u8, each: []const u8, tail: []const u8 };

fn parse_template(text: []const u8) !Template {
    const nl = std.mem.indexOfScalar(u8, text, '\n') orelse return error.Template;
    const style = std.meta.stringToEnum(Style, rest(text[0..nl], "images") orelse
        return error.Template) orelse return error.Template;
    const body = text[nl + 1 ..];
    const a = std.mem.indexOf(u8, body, "{each}\n") orelse return error.Template;
    const b = std.mem.indexOf(u8, body, "{end}\n") orelse return error.Template;
    if (b < a) return error.Template;
    const each = body[a + "{each}\n".len .. b];
    return .{ .style = style, .head = body[0..a], .each = each, .tail = body[b + 6 ..] };
}

// {name} and {name:arg} from a lookup; unknown names stay as they are
fn fill(
    gpa: std.mem.Allocator,
    text: []const u8,
    ctx: anytype,
    comptime look: fn (@TypeOf(ctx), []const u8, []const u8) anyerror!?[]const u8,
) ![]const u8 {
    var out: std.ArrayList(u8) = .empty;
    var i: usize = 0;
    while (std.mem.indexOfScalarPos(u8, text, i, '{')) |o| {
        const e = std.mem.indexOfScalarPos(u8, text, o, '}') orelse break;
        const tag = text[o + 1 .. e];
        const colon = std.mem.indexOfScalar(u8, tag, ':');
        const name = if (colon) |c| tag[0..c] else tag;
        const arg = if (colon) |c| tag[c + 1 ..] else "";
        try out.appendSlice(gpa, text[i..o]);
        if (try look(ctx, name, arg)) |v| try out.appendSlice(gpa, v) else {
            try out.appendSlice(gpa, text[o .. e + 1]);
        }
        i = e + 1;
    }
    try out.appendSlice(gpa, text[i..]);
    return out.items;
}

const JobCtx = struct {
    io: Io,
    gpa: std.mem.Allocator,
    dir: []const u8,
    cases: []const Case,

    fn look(j: JobCtx, name: []const u8, arg: []const u8) anyerror!?[]const u8 {
        if (std.mem.eql(u8, name, "dir")) return j.dir;
        if (!std.mem.eql(u8, name, "file") and !std.mem.eql(u8, name, "taste")) return null;
        const text = try Io.Dir.cwd().readFileAlloc(j.io, arg, j.gpa, .unlimited);
        return if (name[0] == 'f') text else try taste_for(j.gpa, text, j.cases);
    }
};

const CaseCtx = struct {
    c: Case,
    images: []const u8,

    fn look(x: CaseCtx, name: []const u8, _: []const u8) anyerror!?[]const u8 {
        const map = .{
            .{ "id", x.c.id },       .{ "q", x.c.q },         .{ "left", x.c.left },
            .{ "right", x.c.right }, .{ "images", x.images }, .{ "base", @tagName(x.c.base) },
        };
        inline for (map) |m| if (std.mem.eql(u8, name, m[0])) return m[1];
        return null;
    }
};

/// The side a result names for a case: its last `verdict <id> <side>` line.
pub fn verdict(result: []const u8, id: []const u8) ?Side {
    var found: ?Side = null;
    var lines = std.mem.splitScalar(u8, result, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trimStart(u8, raw, " -*>.");
        var it = std.mem.tokenizeAny(u8, line, " :*,.");
        const word = it.next() orelse continue;
        if (!std.ascii.eqlIgnoreCase(word, "verdict")) continue;
        if (!std.mem.eql(u8, it.next() orelse continue, id)) continue;
        const s = it.next() orelse continue;
        const sides = .{
            .{ "left", Side.left }, .{ "a", Side.left },  .{ "right", Side.right },
            .{ "b", Side.right },   .{ "tie", Side.tie }, .{ "same", Side.tie },
        };
        inline for (sides) |m| if (std.ascii.eqlIgnoreCase(s, m[0])) {
            found = m[1];
        };
    }
    return found;
}

/// The call a result makes for a case: its last `reject <id> yes|no` line.
pub fn reject_call(result: []const u8, id: []const u8) ?bool {
    var found: ?bool = null;
    var lines = std.mem.splitScalar(u8, result, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trimStart(u8, raw, " -*>.");
        var it = std.mem.tokenizeAny(u8, line, " :*,.");
        const word = it.next() orelse continue;
        if (!std.ascii.eqlIgnoreCase(word, "reject")) continue;
        if (!std.mem.eql(u8, it.next() orelse continue, id)) continue;
        const s = it.next() orelse continue;
        if (std.ascii.eqlIgnoreCase(s, "yes")) found = true;
        if (std.ascii.eqlIgnoreCase(s, "no")) found = false;
    }
    return found;
}

/// Both orders combined: the side both name (in the case's own order), else a tie.
pub fn combine(ab: ?Side, ba: ?Side) ?Side {
    const back = if (ba) |s| flip(s) else null;
    if (ab == null) return back;
    if (back == null) return ab;
    return if (ab.? == back.?) ab else .tie;
}

const Opts = struct {
    set: ?[]const u8 = null,
    ids: ?[]const u8 = null,
    orders: []const []const u8 = &.{ "ab", "ba" },
    batch: usize = 1,
    par: usize = 2,
    score_only: bool = false,
    // the judge reads only its job dir: no repo, no git log, no memory (crew.zig sealed)
    crew: crew.Opts = .{ .tools = "Read", .sealed = true },
};

fn parse_opts(a: []const []const u8) !Opts {
    var o: Opts = .{};
    var i: usize = 0;
    while (i < a.len) : (i += 1) {
        const k = a[i];
        if (std.mem.eql(u8, k, "--opus")) {
            o.crew.model = "opus";
            continue;
        }
        if (std.mem.eql(u8, k, "--score")) {
            o.score_only = true;
            continue;
        }
        if (i + 1 >= a.len) return error.MissingValue;
        i += 1;
        const v = a[i];
        if (std.mem.eql(u8, k, "--set")) o.set = v else if (std.mem.eql(u8, k, "--ids")) {
            o.ids = v;
        } else if (std.mem.eql(u8, k, "--order")) {
            const both = std.mem.eql(u8, v, "both");
            if (!both and !std.mem.eql(u8, v, "ab") and !std.mem.eql(u8, v, "ba"))
                return error.Order;
            o.orders = if (both) &.{ "ab", "ba" } else if (v[0] == 'a') &.{"ab"} else &.{"ba"};
        } else if (std.mem.eql(u8, k, "--batch")) {
            o.batch = @max(1, try std.fmt.parseInt(usize, v, 10));
        } else if (std.mem.eql(u8, k, "--par")) {
            o.par = @max(1, try std.fmt.parseInt(usize, v, 10));
        } else if (std.mem.eql(u8, k, "--usd")) o.crew.usd = v else return error.UnknownOption;
    }
    return o;
}

fn listed(list: []const u8, name: []const u8) bool {
    var it = std.mem.tokenizeScalar(u8, list, ',');
    while (it.next()) |x| if (std.mem.eql(u8, x, name)) return true;
    return false;
}

// --set and --ids take comma lists
fn picked(o: Opts, c: Case) bool {
    if (o.set) |s| if (!listed(s, c.set)) return false;
    return if (o.ids) |ids| listed(ids, c.id) else true;
}

const Job = struct {
    dir: []const u8,
    io: Io,
    env: *const std.process.Environ.Map,
    opts: crew.Opts,
};

fn run_one(j: Job) void {
    var arena: std.heap.ArenaAllocator = .init(std.heap.smp_allocator);
    defer arena.deinit();
    _ = crew.run_job(j.io, arena.allocator(), j.env, j.dir, j.opts) catch |e|
        std.debug.print("{s}: {s}\n", .{ j.dir, @errorName(e) });
}

pub fn run(
    io: Io,
    gpa: std.mem.Allocator,
    env: *std.process.Environ.Map,
    a: []const []const u8,
) !void {
    if (a.len < 3) {
        std.debug.print("usage: crew judge <cases.txt> <template> <run dir> [opts]\n", .{});
        std.process.exit(2);
    }
    const o = try parse_opts(a[3..]);
    const cwd = Io.Dir.cwd();
    const text = try cwd.readFileAlloc(io, a[0], gpa, .unlimited);
    const all = try parse_cases(gpa, text, env.get("HOME") orelse "");
    var chosen: std.ArrayList(Case) = .empty;
    for (all) |c| if (picked(o, c)) try chosen.append(gpa, c);
    const tpl = try parse_template(try cwd.readFileAlloc(io, a[1], gpa, .unlimited));
    try cwd.createDirPath(io, a[2]);
    const run_dir = try cwd.realPathFileAlloc(io, a[2], gpa);
    if (try inside_repo(io, run_dir)) {
        std.debug.print("{s}: inside a git repo, the judge would see its log\n", .{run_dir});
        std.process.exit(2);
    }
    if (!o.score_only) for (o.orders) |order| {
        try run_order(io, gpa, env, o, tpl, chosen.items, run_dir, order);
    };
    try score(io, gpa, run_dir, chosen.items);
}

/// A path in a git work tree: a .git entry in it or any dir above.
fn inside_repo(io: Io, abs: []const u8) !bool {
    var dir: ?[]const u8 = abs;
    var buf: [std.fs.max_path_bytes]u8 = undefined;
    while (dir) |d| : (dir = std.fs.path.dirname(d)) {
        const git = try std.fmt.bufPrint(&buf, "{s}/.git", .{std.mem.trimEnd(u8, d, "/")});
        if (Io.Dir.cwd().statFile(io, git, .{})) |_| return true else |_| {}
    }
    return false;
}

fn run_order(
    io: Io,
    gpa: std.mem.Allocator,
    env: *std.process.Environ.Map,
    o: Opts,
    tpl: Template,
    cases: []const Case,
    run_dir: []const u8,
    order: []const u8,
) !void {
    const cwd = Io.Dir.cwd();
    var jobs: std.ArrayList(Job) = .empty;
    var list: std.ArrayList(u8) = .empty;
    var i: usize = 0;
    while (i < cases.len) : (i += o.batch) {
        const part = cases[i..@min(i + o.batch, cases.len)];
        const dir = try job_dir(gpa, run_dir, order, i / o.batch);
        try cwd.createDirPath(io, dir);
        var task: std.ArrayList(u8) = .empty;
        const jc: JobCtx = .{ .io = io, .gpa = gpa, .dir = dir, .cases = cases };
        try task.appendSlice(gpa, try fill(gpa, tpl.head, jc, JobCtx.look));
        for (part) |c0| {
            const c = if (std.mem.eql(u8, order, "ba")) try c0.swapped(gpa) else c0;
            const pics = try pictures(gpa, tpl.style, c, dir);
            try list.appendSlice(gpa, pics[1]);
            const cc: CaseCtx = .{ .c = c, .images = pics[0] };
            const each = try fill(gpa, tpl.each, cc, CaseCtx.look);
            try task.appendSlice(gpa, try fill(gpa, each, jc, JobCtx.look));
        }
        try task.appendSlice(gpa, try fill(gpa, tpl.tail, jc, JobCtx.look));
        // a job with a result for the same task is done: a run resumes after a stop
        const same = if (read_in(io, gpa, dir, "task.txt")) |old|
            std.mem.eql(u8, old, task.items)
        else
            false;
        if (same and read_in(io, gpa, dir, "result.txt") != null) continue;
        const task_path = try std.fs.path.join(gpa, &.{ dir, "task.txt" });
        try cwd.writeFile(io, .{ .sub_path = task_path, .data = task.items });
        try jobs.append(gpa, .{ .dir = dir, .io = io, .env = env, .opts = o.crew });
    }
    if (jobs.items.len == 0) return;
    const list_path = try std.fmt.allocPrint(gpa, "{s}/{s}.pairs", .{ run_dir, order });
    try cwd.writeFile(io, .{ .sub_path = list_path, .data = list.items });
    const held = heavy.held_from(env);
    var slot = try heavy.acquire(io, heavy.lock_dir(env), .{ .cpu = !held.cpu });
    const px = std.process.run(gpa, io, .{ .argv = &.{
        "zig", "build", "px", "--", "pair", list_path,
    } });
    slot.release(io);
    const made = try px;
    if (made.term != .exited or made.term.exited != 0) {
        std.debug.print("px pair failed:\n{s}{s}\n", .{ made.stdout, made.stderr });
        return error.Pictures;
    }
    var k: usize = 0;
    while (k < jobs.items.len) : (k += o.par) {
        const wave = jobs.items[k..@min(k + o.par, jobs.items.len)];
        const threads = try gpa.alloc(std.Thread, wave.len);
        for (wave, threads) |j, *t| t.* = try std.Thread.spawn(.{}, run_one, .{j});
        for (threads) |t| t.join();
    }
}

fn job_dir(gpa: std.mem.Allocator, run_dir: []const u8, order: []const u8, n: usize) ![]u8 {
    return std.fmt.allocPrint(gpa, "{s}/{s}-{d}", .{ run_dir, order, n });
}

fn read_in(io: Io, gpa: std.mem.Allocator, dir: []const u8, name: []const u8) ?[]const u8 {
    const path = std.fs.path.join(gpa, &.{ dir, name }) catch return null;
    return Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited) catch null;
}

const Tally = struct {
    n: u32 = 0,
    agree: u32 = 0,
    ties: u32 = 0,
    order_ok: [2]u32 = .{ 0, 0 },
    order_n: [2]u32 = .{ 0, 0 },
    lefts: u32 = 0,
    picks: u32 = 0,
    // cases with a base: [0] the user kept it, [1] the user took the candidate
    kept_ok: [2]u32 = .{ 0, 0 },
    kept_n: [2]u32 = .{ 0, 0 },
    usd: f64 = 0,
};

fn cost(meta: []const u8) f64 {
    const p = std.mem.indexOf(u8, meta, "cost_usd ") orelse return 0;
    var it = std.mem.tokenizeAny(u8, meta[p + "cost_usd ".len ..], " \n");
    return std.fmt.parseFloat(f64, it.next() orelse "0") catch 0;
}

/// The verdicts of every job of a run, found by case id (sets and batches may differ from
/// the run that made them), scored against the user's answers.
fn score(io: Io, gpa: std.mem.Allocator, run_dir: []const u8, cases: []const Case) !void {
    var out: std.ArrayList(u8) = .empty;
    var t: Tally = .{};
    const v = try gpa.alloc([2]?Side, cases.len);
    @memset(v, .{ null, null });
    const rc = try gpa.alloc([2]?bool, cases.len);
    @memset(rc, .{ null, null });
    var caught: u32 = 0;
    var negatives: u32 = 0;
    for ([_][]const u8{ "ab", "ba" }, 0..) |order, oi| {
        var n: usize = 0;
        while (true) : (n += 1) {
            const dir = try job_dir(gpa, run_dir, order, n);
            _ = read_in(io, gpa, dir, "task.txt") orelse break;
            const r = read_in(io, gpa, dir, "result.txt") orelse continue;
            var mine = false;
            for (cases, v, rc) |c, *cv, *rv| if (cv[oi] == null) {
                cv[oi] = verdict(r, c.id);
                rv[oi] = reject_call(r, c.id);
                mine = mine or cv[oi] != null;
            };
            if (mine) t.usd += cost(read_in(io, gpa, dir, "meta.txt") orelse "");
        }
    }
    for (cases, v, rc) |c, cv, rv| {
        if (c.rejected) {
            negatives += 1;
            const calls = [2]bool{ rv[0] orelse false, rv[1] orelse false };
            const hit = calls[0] and calls[1];
            if (hit) caught += 1;
            try out.print(gpa, "{s} {s} rejected by the user: reject call ab {s} ba {s} {s}\n", .{
                c.id,
                c.set,
                if (rv[0]) |b| (if (b) "yes" else "no") else "-",
                if (rv[1]) |b| (if (b) "yes" else "no") else "-",
                if (hit) "caught" else "missed",
            });
            continue;
        }
        for (cv) |s| if (s) |x| if (x != .tie) {
            t.picks += 1;
            if (x == .left) t.lefts += 1;
        };
        const final = combine(cv[0], cv[1]);
        const ab = if (cv[0]) |s| @tagName(s) else "-";
        const ba = if (cv[1]) |s| @tagName(flip(s)) else "-";
        const fin = if (final) |s| @tagName(s) else "-";
        const ans = c.answer orelse {
            try out.print(gpa, "{s} ab {s} ba {s} final {s}\n", .{ c.id, ab, ba, fin });
            continue;
        };
        t.n += 1;
        for (cv, 0..) |s, oi| if (s) |x| {
            t.order_n[oi] += 1;
            if (x == if (oi == 1) flip(ans) else ans) t.order_ok[oi] += 1;
        };
        const mark = if (final) |f|
            (if (f == ans) "ok" else if (f == .tie) "tie" else "miss")
        else
            "none";
        if (final == ans) t.agree += 1;
        if (final == .tie) t.ties += 1;
        if (c.base != .none) {
            const took: usize = if (std.mem.eql(u8, @tagName(ans), @tagName(c.base))) 0 else 1;
            t.kept_n[took] += 1;
            if (final == ans) t.kept_ok[took] += 1;
        }
        try out.print(gpa, "{s} {s} answer {t} ab {s} ba {s} final {s} {s}\n", .{
            c.id, c.set, ans, ab, ba, fin, mark,
        });
    }
    if (t.n > 0) try out.print(
        gpa,
        "agreement {d}/{d} (ties {d}); ab {d}/{d}, ba {d}/{d}; left won {d} of {d} picks\n",
        .{
            t.agree,       t.n,          t.ties,  t.order_ok[0], t.order_n[0],
            t.order_ok[1], t.order_n[1], t.lefts, t.picks,
        },
    );
    if (t.kept_n[0] + t.kept_n[1] > 0) try out.print(
        gpa,
        "with a base: the user kept it {d}/{d} agreed, took the candidate {d}/{d} agreed\n",
        .{ t.kept_ok[0], t.kept_n[0], t.kept_ok[1], t.kept_n[1] },
    );
    if (negatives > 0) try out.print(
        gpa,
        "rejected cases caught (both orders said reject yes): {d}/{d}\n",
        .{ caught, negatives },
    );
    try out.print(gpa, "spend {d:.3} usd\n", .{t.usd});
    const path = try std.fs.path.join(gpa, &.{ run_dir, "scores.txt" });
    try Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = out.items });
    std.debug.print("{s}", .{out.items});
}

test "cases: parsed with root, sides swapped for the second order" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const text =
        \\header text
        \\root ~/review
        \\case one tune
        \\q which reads better
        \\left old
        \\right new
        \\base left
        \\tab 48x48 a/old.png a/new.png
        \\answer left
        \\said left is better
        \\case two held
        \\tab 16x32 b/x.png b/y.png
        \\answer right
    ;
    const cs = try parse_cases(gpa, text, "/h");
    try std.testing.expectEqual(@as(usize, 2), cs.len);
    try std.testing.expectEqualStrings("/h/review/a/old.png", cs[0].tabs[0].l);
    try std.testing.expectEqual(Base.left, cs[0].base);
    const s = try cs[0].swapped(gpa);
    try std.testing.expectEqual(Base.right, s.base);
    try std.testing.expectEqual(Side.right, s.answer.?);
    try std.testing.expectEqualStrings("/h/review/a/old.png", s.tabs[0].r);
    try std.testing.expectEqualStrings("new", s.left);
    try std.testing.expectEqual(@as(usize, 1), cs[1].tabs.len);
}

test "template: case blocks filled, taste entries of the run's own cases left out" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const t = try parse_template(
        "images pair\nhead {dir}\n{each}\ncase {id} {base}: {images}\n{end}\ntail\n",
    );
    try std.testing.expectEqual(Style.pair, t.style);
    const c: Case = .{ .id = "x", .set = "tune", .base = .right, .tabs = &.{
        .{ .cell = "8x8", .l = "l.png", .r = "r.png" },
    }, .taste = &.{"2026-12-03 no crab2"} };
    const pics = try pictures(gpa, t.style, c, "job");
    try std.testing.expectEqualStrings("job/x.png", pics[0]);
    try std.testing.expectEqualStrings("job/x.png right 8x8:l.png+r.png\n", pics[1]);
    const each = try fill(gpa, t.each, CaseCtx{ .c = c, .images = pics[0] }, CaseCtx.look);
    try std.testing.expectEqualStrings("case x right: job/x.png\n", each);
    const film = try pictures(gpa, .film, c, "job");
    const want = "job/x-A.png none 8x8:l.png\njob/x-B.png none 8x8:r.png\n";
    try std.testing.expectEqualStrings(want, film[1]);
    const text = "taste: a header\n<date> format\n\n2026-12-03 no crab2 (review x): the\n" ++
        "  case's own verdict\n2026-12-03 yes other\n  goes on\n";
    const kept = try taste_for(gpa, text, &.{c});
    try std.testing.expectEqualStrings("2026-12-03 yes other\n  goes on\n", kept);
}

test "verdicts: last line wins, both orders must agree" {
    const r = "verdict x right\nnotes\n- Verdict x: LEFT.\nverdict y b\n";
    try std.testing.expectEqual(Side.left, verdict(r, "x").?);
    try std.testing.expectEqual(Side.right, verdict(r, "y").?);
    try std.testing.expectEqual(@as(?Side, null), verdict(r, "z"));
    // ba names sides of the swapped screen: its right is the case's left
    try std.testing.expectEqual(Side.left, combine(.left, .right).?);
    try std.testing.expectEqual(Side.tie, combine(.left, .left).?);
    try std.testing.expectEqual(Side.right, combine(null, .left).?);
}

test "score: verdicts found by id in any job, a failed job skipped, base kept or taken" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const files = [_][3][]const u8{
        .{ "ab-0", "result.txt", "verdict x left\nverdict y right\n" },
        .{ "ab-0", "meta.txt", "model sonnet\ncost_usd 0.100\n" },
        .{ "ab-1", "task.txt", "a job that failed" },
        .{ "ab-2", "result.txt", "verdict z tie\n" },
        .{ "ba-0", "result.txt", "verdict x right\nverdict y right\n" },
        .{ "ba-0", "meta.txt", "cost_usd 0.200\n" },
    };
    for (files) |f| {
        try tmp.dir.createDirPath(io, f[0]);
        const task = try std.fs.path.join(gpa, &.{ f[0], "task.txt" });
        try tmp.dir.writeFile(io, .{ .sub_path = task, .data = "task" });
        const path = try std.fs.path.join(gpa, &.{ f[0], f[1] });
        try tmp.dir.writeFile(io, .{ .sub_path = path, .data = f[2] });
    }
    const tab: []const Tab = &.{.{ .cell = "8x8", .l = "l", .r = "r" }};
    const cases = [_]Case{
        .{ .id = "x", .set = "held", .base = .left, .tabs = tab, .answer = .left },
        .{ .id = "y", .set = "held", .base = .left, .tabs = tab, .answer = .right },
        .{ .id = "z", .set = "tune", .tabs = tab, .answer = .left },
    };
    const run_dir = try std.fs.path.join(gpa, &.{ ".zig-cache/tmp", &tmp.sub_path });
    try score(io, gpa, run_dir, &cases);
    const got = try tmp.dir.readFileAlloc(io, "scores.txt", gpa, .unlimited);
    const want =
        \\x held answer left ab left ba left final left ok
        \\y held answer right ab right ba left final tie tie
        \\z tune answer left ab tie ba - final tie tie
        \\agreement 1/3 (ties 2); ab 2/3, ba 1/2; left won 1 of 4 picks
        \\with a base: the user kept it 1/1 agreed, took the candidate 0/1 agreed
        \\spend 0.300 usd
        \\
    ;
    try std.testing.expectEqualStrings(want, got);
}

test "a run dir inside the repo is caught, one outside passes" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    const abs = try tmp.dir.realPathFileAlloc(io, ".", std.testing.allocator);
    defer std.testing.allocator.free(abs);
    try std.testing.expect(try inside_repo(io, abs));
    try std.testing.expect(!try inside_repo(io, "/proc/self"));
}

test "reject calls: last line wins, a rejected case is parsed and scored by both orders" {
    try std.testing.expectEqual(@as(?bool, true), reject_call("reject a no\nReject a: yes\n", "a"));
    try std.testing.expectEqual(@as(?bool, null), reject_call("reject b yes\n", "a"));
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const text = "case n neg\nleft l\nright r\ntab 8x8 a.png b.png\nreject both\n";
    const cases = try parse_cases(arena.allocator(), text, "/h");
    try std.testing.expect(cases[0].rejected);
    const swapped = try cases[0].swapped(arena.allocator());
    try std.testing.expect(swapped.rejected);
}

test {
    std.testing.refAllDecls(@This());
}
