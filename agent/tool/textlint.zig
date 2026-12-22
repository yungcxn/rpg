//! textlint: line lengths, markdown in docs, merge markers, the //! line and comment style of .zig

const std = @import("std");

const max_cols = 100;
// agent/drafts: raw outputs of old jobs that open entries point at, not held to the doc rules;
// agent/scratch and agent/pages: git ignored work files
const skip_dirs = [_][]const u8{ ".git", ".zig-cache", "zig-out", "drafts", "scratch", "pages" };
const exts = [_][]const u8{ ".zig", ".zon", ".h", ".txt" };
// agent docs are plain text: none of these (markdown costs tokens and invites formatting)
const markdown = [_][]const u8{ "`", "**", "```" };
const doc_dirs = [_][]const u8{ "kb/", "playbooks/", "plans/", "taste/" };

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    var buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &stdout.interface;

    var hits: usize = 0;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    var any = false;
    while (args.next()) |arg| {
        any = true;
        hits += try scan(io, gpa, out, arg);
    }
    if (!any) hits += try scan(io, gpa, out, ".");

    try out.flush();
    if (hits != 0) std.process.exit(1);
}

fn scan(io: std.Io, gpa: std.mem.Allocator, out: *std.Io.Writer, path: []const u8) !usize {
    const cwd = std.Io.Dir.cwd();
    const stat = try cwd.statFile(io, path, .{});
    if (stat.kind != .directory) return check(io, gpa, out, cwd, path, path);

    var dir = try cwd.openDir(io, path, .{ .iterate = true });
    defer dir.close(io);
    var walker = try dir.walkSelectively(gpa);
    defer walker.deinit();

    var hits: usize = 0;
    while (try walker.next(io)) |entry| switch (entry.kind) {
        .directory => if (!is_skipped(entry.basename))
            try walker.enter(io, entry),
        .file => if (has_ext(entry.basename)) {
            const full = try std.fs.path.join(gpa, &.{ path, entry.path });
            defer gpa.free(full);
            const txt = std.mem.endsWith(u8, entry.basename, ".txt");
            if (txt and !agent_doc(full)) continue;
            hits += try check(io, gpa, out, entry.dir, entry.basename, full);
        },
        else => {},
    };
    return hits;
}

// sentence words a comment may not open with: comments are lower case (kb/design/code.txt);
// names (Glowy, Player) keep their capital
const sentence_openers = [_][]const u8{
    "The",   "A",     "An",   "This", "That", "These", "It",     "Its",  "One",     "Each",
    "Every", "Where", "When", "If",   "Then", "First", "Prints", "Runs", "Returns", "Notes",
    "Used",  "With",  "All",  "Now",  "Not",
};

// src style for comments: lower case, no full stop (the user 2026-12-12, every .zig)
fn comment_problem(line: []const u8) ?[]const u8 {
    const lead = std.mem.trimStart(u8, line, " ");
    if (!std.mem.startsWith(u8, lead, "//")) return null;
    var text = std.mem.trimStart(u8, lead[2..], "/!");
    text = std.mem.trimEnd(u8, std.mem.trimStart(u8, text, " "), " ");
    if (text.len < 2) return null;
    const last = text[text.len - 2];
    const ends = text[text.len - 1] == '.' and !std.mem.endsWith(u8, text, "..") and
        (std.ascii.isAlphanumeric(last) or std.mem.indexOfScalar(u8, ")`\"]>", last) != null);
    if (ends) return "a comment ends in a full stop";
    var i: usize = 1;
    while (i + 2 < text.len) : (i += 1) {
        const before = text[i - 1];
        const closer = std.mem.indexOfScalar(u8, ")`\"]>", before) != null;
        const after_word = std.ascii.isLower(before) or closer;
        if (text[i] == '.' and text[i + 1] == ' ' and after_word and std.ascii.isUpper(text[i + 2]))
            return "a full stop inside a comment";
    }
    const word_end = std.mem.indexOfAny(u8, text, " :,;(") orelse text.len;
    // an opener before a capital is part of a name (A Billion Volt)
    const named = word_end + 1 < text.len and std.ascii.isUpper(text[word_end + 1]);
    for (sentence_openers) |opener| if (!named and std.mem.eql(u8, text[0..word_end], opener))
        return "a comment opens with a capital";
    return null;
}

fn check(
    io: std.Io,
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    dir: std.Io.Dir,
    sub: []const u8,
    shown: []const u8,
) !usize {
    const data = try dir.readFileAlloc(io, sub, gpa, .unlimited);
    defer gpa.free(data);

    var hits: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    var n: usize = 1;
    const doc = std.mem.endsWith(u8, shown, ".txt");
    const zig = std.mem.endsWith(u8, shown, ".zig");
    if (std.mem.endsWith(u8, shown, ".zig")) if (header_problem(data)) |why| {
        try out.print("{s}:1: {s}\n", .{ shown, why });
        hits += 1;
    };
    while (lines.next()) |line| : (n += 1) {
        if (is_conflict(line)) {
            try out.print("{s}:{d}: merge conflict marker\n", .{ shown, n });
            hits += 1;
        }
        if (doc) if (markdown_in(line)) |mark| {
            try out.print("{s}:{d}: markdown {s}\n", .{ shown, n, mark });
            hits += 1;
        };
        if (zig) if (comment_problem(line)) |why| {
            try out.print("{s}:{d}: {s}\n", .{ shown, n, why });
            hits += 1;
        };
        if (line.len <= max_cols) continue;
        // a lone token in a doc (a url) cannot wrap
        if (doc and std.mem.indexOfScalar(u8, std.mem.trimStart(u8, line, " "), ' ') == null)
            continue;
        const cols = std.unicode.utf8CountCodepoints(line) catch line.len;
        if (cols <= max_cols) continue;
        try out.print("{s}:{d}: {d} cols\n", .{ shown, n, cols });
        hits += 1;
    }
    return hits;
}

/// every .zig file opens with exactly one `//!` line saying what the file is or does, no //
/// line after it, so `grep -h '^//!'` maps the code; nothing is exempt (build.zig has one)
fn header_problem(data: []const u8) ?[]const u8 {
    var lines = std.mem.splitScalar(u8, data, '\n');
    const first = lines.next() orelse "";
    if (!std.mem.startsWith(u8, first, "//! ") or first.len == 4) return "no //! first line";
    const next = lines.next() orelse return null;
    if (std.mem.startsWith(u8, next, "//!")) return "second //! line";
    if (std.mem.startsWith(u8, next, "//")) return "the //! line goes on as a // line: one line";
    return null;
}

fn markdown_in(line: []const u8) ?[]const u8 {
    if (std.mem.startsWith(u8, line, "#")) return "heading";
    if (std.mem.startsWith(u8, line, "|")) return "table";
    for (markdown) |mark| if (std.mem.indexOf(u8, line, mark) != null) return mark;
    return null;
}

fn is_conflict(line: []const u8) bool {
    return std.mem.startsWith(u8, line, "<<<<<<< ") or std.mem.eql(u8, line, "=======") or
        std.mem.startsWith(u8, line, ">>>>>>> ") or std.mem.startsWith(u8, line, "||||||| ");
}

/// a path below agent/: the txt files at the top (rules, README, taste) and doc_dirs
// a .txt under agent/ that is a doc, whichever folder the scan started from
fn agent_doc(full: []const u8) bool {
    const from_root = if (std.mem.startsWith(u8, full, "./")) full[2..] else full;
    if (!std.mem.startsWith(u8, from_root, "agent/")) return false;
    return is_doc(from_root["agent/".len..]);
}

fn is_doc(sub: []const u8) bool {
    if (std.mem.indexOfScalar(u8, sub, '/') == null) return true;
    for (doc_dirs) |dir| if (std.mem.startsWith(u8, sub, dir)) return true;
    return false;
}

fn is_skipped(name: []const u8) bool {
    for (skip_dirs) |dir| if (std.mem.eql(u8, name, dir)) return true;
    return false;
}

fn has_ext(name: []const u8) bool {
    for (exts) |x| if (std.mem.endsWith(u8, name, x)) return true;
    return false;
}

test "agent docs: markdown is reported, art specs and scenarios are not docs" {
    try std.testing.expect(is_doc("rules.txt"));
    try std.testing.expect(is_doc("kb/perf.txt"));
    try std.testing.expect(is_doc("plans/world.txt"));
    try std.testing.expect(!is_doc("art/player/sheet.txt"));
    try std.testing.expectEqualStrings("heading", markdown_in("## x").?);
    try std.testing.expectEqualStrings("`", markdown_in("run `zig`").?);
    try std.testing.expect(markdown_in("- plain, a | b") == null);
}

test "merge conflict markers are reported, look alikes are not" {
    try std.testing.expect(is_conflict("<<<<<<< main"));
    try std.testing.expect(is_conflict("======="));
    try std.testing.expect(is_conflict(">>>>>>> lane"));
    try std.testing.expect(is_conflict("||||||| base"));
    try std.testing.expect(!is_conflict("========"));
    try std.testing.expect(!is_conflict("a <<<<<<< b"));
}

test "line over cap is reported, codepoints not bytes" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    const ok = comptime rep("ä", max_cols);
    const bad = comptime rep("a", max_cols + 1);
    const body = "//! t\n" ++ ok ++ "\n" ++ bad ++ "\n";
    try tmp.dir.writeFile(io, .{ .sub_path = "t.zig", .data = body });

    var buf: [256]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const hits = try check(io, std.testing.allocator, &w, tmp.dir, "t.zig", "t.zig");
    try std.testing.expectEqual(1, hits);
    try std.testing.expectEqualStrings("t.zig:3: 101 cols\n", w.buffered());
}

test "a .zig file must open with exactly one //! line" {
    try std.testing.expect(header_problem("//! what it is\nconst x = 1;\n") == null);
    try std.testing.expect(header_problem("//! what it is\n\n// why\nconst x = 1;\n") == null);
    try std.testing.expect(header_problem("// old header\nconst x = 1;\n") != null);
    try std.testing.expect(header_problem("const x = 1;\n//! late\n") != null);
    try std.testing.expect(header_problem("//!\nconst x = 1;\n") != null);
    try std.testing.expect(header_problem("") != null);
    try std.testing.expect(header_problem("//! one\n//! two\n") != null);
    try std.testing.expect(header_problem("//! one, wrapped\n// on\nconst x = 1;\n") != null);

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    try tmp.dir.writeFile(io, .{ .sub_path = "bad.zig", .data = "const x = 1;\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "good.zig", .data = "//! ok\nconst x = 1;\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "doc.txt", .data = "no header needed\n" });
    var buf: [256]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const gpa = std.testing.allocator;
    try std.testing.expectEqual(1, try check(io, gpa, &w, tmp.dir, "bad.zig", "bad.zig"));
    try std.testing.expectEqual(0, try check(io, gpa, &w, tmp.dir, "good.zig", "good.zig"));
    try std.testing.expectEqual(0, try check(io, gpa, &w, tmp.dir, "doc.txt", "doc.txt"));
    try std.testing.expectEqualStrings("bad.zig:1: no //! first line\n", w.buffered());
}

fn rep(comptime s: []const u8, comptime n: usize) []const u8 {
    var r: []const u8 = "";
    for (0..n) |_| r = r ++ s;
    return r;
}

test {
    std.testing.refAllDecls(@This());
}

test "comment style: lower case, no full stop; names, ellipses and code untouched" {
    const t = std.testing;
    try t.expect(comment_problem("// the pool steps.") != null);
    try t.expect(comment_problem("/// The pool steps") != null);
    try t.expect(comment_problem("//! a pool. It steps") != null);
    try t.expect(comment_problem("    // Glowy lunges further after a parry") == null);
    try t.expect(comment_problem("// part=ms ...") == null);
    try t.expect(comment_problem("// kb/perf.txt and 0.5 s") == null);
    try t.expect(comment_problem("const x = 1; // The") == null);
    try t.expect(comment_problem("// A missing file") != null);
    try t.expect(comment_problem("//! A Billion Volt, the thunder scroll") == null);
}

test "agent docs are found from the repo root too, other text files are not docs" {
    try std.testing.expect(agent_doc("agent/kb/perf.txt"));
    try std.testing.expect(agent_doc("./agent/kb/design/code.txt"));
    try std.testing.expect(agent_doc("agent/rules.txt"));
    try std.testing.expect(!agent_doc("./test/golden/fight.txt"));
    try std.testing.expect(!agent_doc("agent/reference/catalog/notes.txt"));
}
