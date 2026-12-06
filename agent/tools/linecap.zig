//! checks line lengths, markdown in docs, merge markers and the //! line of every .zig file

const std = @import("std");
const Io = std.Io;

const max_cols = 100;
const skip_dirs = [_][]const u8{ ".git", ".zig-cache", "zig-out" };
const exts = [_][]const u8{ ".zig", ".zon", ".h", ".txt" };
// agent docs are plain text: none of these (markdown costs tokens and invites formatting)
const markdown = [_][]const u8{ "`", "**", "```" };
const doc_dirs = [_][]const u8{ "kb/", "playbooks/" };

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    var buf: [4096]u8 = undefined;
    var fw = Io.File.stdout().writer(io, &buf);
    const out = &fw.interface;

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

fn scan(io: Io, gpa: std.mem.Allocator, out: *Io.Writer, path: []const u8) !usize {
    const cwd = Io.Dir.cwd();
    const st = try cwd.statFile(io, path, .{});
    if (st.kind != .directory) return check(io, gpa, out, cwd, path, path);
    const in_agent = std.mem.eql(u8, std.mem.trimEnd(u8, path, "/"), "agent");

    var dir = try cwd.openDir(io, path, .{ .iterate = true });
    defer dir.close(io);
    var walker = try dir.walkSelectively(gpa);
    defer walker.deinit();

    var hits: usize = 0;
    while (try walker.next(io)) |e| switch (e.kind) {
        .directory => if (!is_skipped(e.basename) and !(in_agent and is_crew_scratch(e.path)))
            try walker.enter(io, e),
        .file => if (has_ext(e.basename)) {
            const txt = std.mem.endsWith(u8, e.basename, ".txt");
            if (txt and !(in_agent and is_doc(e.path))) continue;
            const full = try std.fs.path.join(gpa, &.{ path, e.path });
            defer gpa.free(full);
            hits += try check(io, gpa, out, e.dir, e.basename, full);
        },
        else => {},
    };
    return hits;
}

fn check(
    io: Io,
    gpa: std.mem.Allocator,
    out: *Io.Writer,
    dir: Io.Dir,
    sub: []const u8,
    shown: []const u8,
) !usize {
    const data = try dir.readFileAlloc(io, sub, gpa, .unlimited);
    defer gpa.free(data);

    var hits: usize = 0;
    var it = std.mem.splitScalar(u8, data, '\n');
    var n: usize = 1;
    const doc = std.mem.endsWith(u8, shown, ".txt");
    if (std.mem.endsWith(u8, shown, ".zig")) if (header_problem(data)) |why| {
        try out.print("{s}:1: {s}\n", .{ shown, why });
        hits += 1;
    };
    while (it.next()) |line| : (n += 1) {
        if (is_conflict(line)) {
            try out.print("{s}:{d}: merge conflict marker\n", .{ shown, n });
            hits += 1;
        }
        if (doc) if (markdown_in(line)) |m| {
            try out.print("{s}:{d}: markdown {s}\n", .{ shown, n, m });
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

/// Every .zig file opens with exactly one `//!` line saying what the file is or does, so
/// `grep -h '^//!'` maps the code. Nothing is exempt: build.zig has one, cdeps/ holds no zig.
fn header_problem(data: []const u8) ?[]const u8 {
    var it = std.mem.splitScalar(u8, data, '\n');
    const first = it.next() orelse "";
    if (!std.mem.startsWith(u8, first, "//! ") or first.len == 4) return "no //! first line";
    if (it.next()) |next| if (std.mem.startsWith(u8, next, "//!")) return "second //! line";
    return null;
}

fn markdown_in(line: []const u8) ?[]const u8 {
    if (std.mem.startsWith(u8, line, "#")) return "heading";
    if (std.mem.startsWith(u8, line, "|")) return "table";
    for (markdown) |m| if (std.mem.indexOf(u8, line, m) != null) return m;
    return null;
}

fn is_conflict(line: []const u8) bool {
    return std.mem.startsWith(u8, line, "<<<<<<< ") or std.mem.eql(u8, line, "=======") or
        std.mem.startsWith(u8, line, ">>>>>>> ") or std.mem.startsWith(u8, line, "||||||| ");
}

/// A path below agent/: status files at the top, kb, playbooks and log entries.
fn is_doc(sub: []const u8) bool {
    if (std.mem.indexOfScalar(u8, sub, '/') == null) return true;
    for (doc_dirs) |d| if (std.mem.startsWith(u8, sub, d)) return true;
    return false;
}

fn is_skipped(name: []const u8) bool {
    for (skip_dirs) |d| if (std.mem.eql(u8, name, d)) return true;
    return false;
}

fn has_ext(name: []const u8) bool {
    for (exts) |x| if (std.mem.endsWith(u8, name, x)) return true;
    return false;
}

test "agent docs: markdown is reported, art specs and scenarios are not docs" {
    try std.testing.expect(is_doc("open.txt"));
    try std.testing.expect(is_doc("kb/perf.txt"));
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
    var w: Io.Writer = .fixed(&buf);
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

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const io = std.testing.io;
    try tmp.dir.writeFile(io, .{ .sub_path = "bad.zig", .data = "const x = 1;\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "good.zig", .data = "//! ok\nconst x = 1;\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "doc.txt", .data = "no header needed\n" });
    var buf: [256]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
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

// a crew job's dir under agent/crew (gitignored scratch: repo copies, drafts); the
// committed calibrate set stays checked
fn is_crew_scratch(sub: []const u8) bool {
    const prefix = "crew" ++ std.fs.path.sep_str;
    if (!std.mem.startsWith(u8, sub, prefix)) return false;
    const job = sub[prefix.len..];
    return std.mem.indexOfScalar(u8, job, std.fs.path.sep) == null and
        !std.mem.eql(u8, job, "calibrate");
}

test "crew job dirs are scratch, calibrate is not" {
    try std.testing.expect(is_crew_scratch("crew/cyborg-move-2"));
    try std.testing.expect(!is_crew_scratch("crew/calibrate"));
    try std.testing.expect(!is_crew_scratch("kb"));
    try std.testing.expect(!is_crew_scratch("crew"));
}
