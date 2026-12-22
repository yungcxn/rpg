//! hook lints: the fast lints on the files one tool call changed, told right after it

const std = @import("std");
const shell = @import("../shell.zig");

// the gate runs these two as well; over the whole tree, 0.16 s side by side: which files they
// cover stays theirs to say, only the hits in a touched file are told
pub const fmt = "zig fmt --check src tool build.zig agent test";
pub const textlint = "zig run agent/tool/textlint.zig -- src tool build.zig agent cdeps test";

// other files (json, png) start no lint; a superset of what the two lines read
const exts = [_][]const u8{ ".zig", ".zon", ".h", ".txt" };
const roots = [_][]const u8{ "src/", "tool/", "build.zig", "agent/", "cdeps/", "test/" };

const max_lines = 20;
// a file's change time against the call's start: the hook's own start and clock grain
const slack_ms = 500;

/// the path below the checkout when a lint reads such a file, else null
pub fn covered(checkout: []const u8, path: []const u8) ?[]const u8 {
    const below = std.mem.cutPrefix(u8, path, checkout) orelse return null;
    const sub = std.mem.cutPrefix(u8, below, "/") orelse return null;
    return if (is_covered(sub)) sub else null;
}

fn is_covered(sub: []const u8) bool {
    const read = for (exts) |ext| {
        if (std.mem.endsWith(u8, sub, ext)) break true;
    } else false;
    if (!read) return false;
    for (roots) |root| if (std.mem.startsWith(u8, sub, root)) return true;
    return false;
}

/// the covered files a shell command changed: dirty or new in git, changed since it started
pub fn changed_by_command(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    ran_ms: f64,
) ![]const []const u8 {
    const status = try shell.run(
        io,
        gpa,
        "git --no-optional-locks status --porcelain -z -uall --no-renames",
    );
    if (!status.ok) return &.{};
    const window: i96 = @trunc((ran_ms + slack_ms) * std.time.ns_per_ms);
    const start = std.Io.Clock.real.now(io).nanoseconds - window;
    return changed_since(io, gpa, root, status.out, start);
}

fn changed_since(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    status: []const u8,
    start: i96,
) ![]const []const u8 {
    const mark = "XY ".len;
    var changed: std.ArrayList([]const u8) = .empty;
    var entries = std.mem.tokenizeScalar(u8, status, 0);
    while (entries.next()) |entry| {
        if (entry.len <= mark or !is_covered(entry[mark..])) continue;
        // a deleted file has nothing to lint
        const stat = root.statFile(io, entry[mark..], .{}) catch continue;
        // ctime: a moved file keeps its mtime
        if (stat.ctime.nanoseconds >= start) try changed.append(gpa, entry[mark..]);
    }
    return changed.items;
}

/// the hits in the touched files, a line each; empty when clean or nothing was touched
pub fn hits(io: std.Io, gpa: std.mem.Allocator, touched: []const []const u8) ![]const u8 {
    if (touched.len == 0) return "";
    var formatted = io.async(shell.run, .{ io, gpa, fmt });
    const texts = shell.run(io, gpa, textlint);
    const unformatted = try formatted.await(io);
    return in_files(gpa, unformatted.out, (try texts).out, touched);
}

fn in_files(
    gpa: std.mem.Allocator,
    unformatted: []const u8,
    texts: []const u8,
    touched: []const []const u8,
) ![]const u8 {
    var told: std.Io.Writer.Allocating = .init(gpa);
    var count: usize = 0;
    for ([_][]const u8{ unformatted, texts }) |output| {
        var lines = std.mem.tokenizeScalar(u8, output, '\n');
        while (lines.next()) |line| {
            const rest = after_path(line, touched) orelse continue;
            count += 1;
            if (count > max_lines) continue;
            // zig fmt --check names a file alone, a syntax error comes as path:line:col: error
            const why = if (rest.len == 0) ": not formatted (zig fmt)" else "";
            try told.writer.print("{s}{s}\n", .{ line, why });
        }
    }
    if (count > max_lines) try told.writer.print("and {d} more\n", .{count - max_lines});
    return told.written();
}

/// what follows a touched file's path at the start of a lint line, null for any other line
fn after_path(line: []const u8, touched: []const []const u8) ?[]const u8 {
    for (touched) |path| {
        const rest = std.mem.cutPrefix(u8, line, path) orelse continue;
        if (rest.len == 0 or rest[0] == ':') return rest;
    }
    return null;
}

test "covered: only files below the checkout a lint reads" {
    const checkout = "/home/x/rpg";
    try std.testing.expectEqualStrings("src/a.zig", covered(checkout, "/home/x/rpg/src/a.zig").?);
    try std.testing.expect(covered(checkout, "/home/x/rpg/build.zig") != null);
    try std.testing.expect(covered(checkout, "/home/x/rpg/agent/kb/perf.txt") != null);
    try std.testing.expect(covered(checkout, "/home/x/rpg/agent/open.json") == null);
    try std.testing.expect(covered(checkout, "/home/x/rpg/README.txt") == null);
    try std.testing.expect(covered(checkout, "/home/x/rpg2/src/a.zig") == null);
    try std.testing.expect(covered(checkout, "/tmp/src/a.zig") == null);
}

test "hits: the touched files' lines alone, an unformatted file says so, long lists cut" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const unformatted = "src/a.zig\nsrc/b.zig\nsrc/c.zig:3:1: error: expected ';'\nconst x\n";
    const texts = "src/a.zig:7: 104 cols\nsrc/a.zig.txt:1: markdown `\n";
    const want = "src/a.zig: not formatted (zig fmt)\n" ++
        "src/c.zig:3:1: error: expected ';'\nsrc/a.zig:7: 104 cols\n";
    const touched = [_][]const u8{ "src/a.zig", "src/c.zig" };
    try std.testing.expectEqualStrings(want, try in_files(gpa, unformatted, texts, &touched));
    try std.testing.expectEqualStrings("", try in_files(gpa, "", texts, &.{"src/b.zig"}));

    const many: [max_lines + 3][]const u8 = @splat("src/a.zig:1: 101 cols\n");
    const cut = try in_files(gpa, "", try std.mem.concat(gpa, u8, &many), &touched);
    try std.testing.expect(std.mem.endsWith(u8, cut, "101 cols\nand 3 more\n"));
}

test "changed_since: files of the call's time, not older, deleted or uncovered ones" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "src");
    try tmp.dir.writeFile(io, .{ .sub_path = "src/a b.zig", .data = "" });
    try tmp.dir.writeFile(io, .{ .sub_path = "src/a.png", .data = "" });
    const status = " M src/a b.zig\x00 D src/gone.zig\x00?? src/a.png\x00";
    const changed = try changed_since(io, gpa, tmp.dir, status, 0);
    try std.testing.expectEqual(1, changed.len);
    try std.testing.expectEqualStrings("src/a b.zig", changed[0]);
    const later = std.Io.Clock.real.now(io).nanoseconds + std.time.ns_per_hour;
    try std.testing.expectEqual(0, (try changed_since(io, gpa, tmp.dir, status, later)).len);
}
