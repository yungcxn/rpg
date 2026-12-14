//! docs lint: agent docs in README's index, their kind in the first line, drafts named by a job
// the rule (kb/design/dev.txt agent/ stays lean): a doc nobody can find, or a file whose kind is
// unclear, grows into the wild bush the user disliked; a draft no job names is history
const std = @import("std");

const readme_path = "agent/README.txt";
const open_path = "agent/open.json";
const drafts_path = "agent/drafts";

const Folder = struct {
    path: []const u8,
    // the README paragraph that lists the folder's files by stem
    index: []const u8,
    // what a file's first line starts with before its stem
    prefix: []const u8,
    // the words allowed after "<prefix><stem>: "; empty: the prefix says the kind
    kinds: []const []const u8,
};

const folders = [_]Folder{
    .{ .path = "agent/kb", .index = "kb", .prefix = "", .kinds = &.{ "knowledge", "decisions" } },
    .{ .path = "agent/kb/design", .index = "kb", .prefix = "design ", .kinds = &.{} },
    .{ .path = "agent/plans", .index = "plans", .prefix = "plan ", .kinds = &.{} },
    .{ .path = "agent/playbooks", .index = "playbooks", .prefix = "", .kinds = &.{} },
};

/// prints one line per problem, returns their count; a missing README or folder is no problem
pub fn lint(gpa: std.mem.Allocator, io: std.Io, root: std.Io.Dir, out: *std.Io.Writer) !usize {
    const readme = root.readFileAlloc(io, readme_path, gpa, .unlimited) catch "";
    const open = root.readFileAlloc(io, open_path, gpa, .unlimited) catch "";
    var hits: usize = 0;

    for (folders) |folder| {
        const names = try txt_files(gpa, io, root, folder.path);
        const index = paragraph(readme, folder.index);
        for (names) |name| {
            const stem = name[0 .. name.len - ".txt".len];
            if (!has_word(index, stem)) {
                try out.print("{s}/{s}: not named in README's {s} index\n", .{
                    folder.path, name, folder.index,
                });
                hits += 1;
            }
            if (folder.prefix.len == 0 and folder.kinds.len == 0) continue;
            const path = try std.fs.path.join(gpa, &.{ folder.path, name });
            const text = root.readFileAlloc(io, path, gpa, .unlimited) catch continue;
            if (!says_kind(first_line(text), folder, stem)) {
                try out.print("{s}: the first line does not open with \"{s}{s}: {s}\"\n", .{
                    path, folder.prefix, stem, kind_hint(folder),
                });
                hits += 1;
            }
        }
    }

    for (try txt_files(gpa, io, root, "agent")) |name| {
        if (std.mem.indexOf(u8, readme, name) != null or std.mem.eql(u8, name, "README.txt"))
            continue;
        try out.print("agent/{s}: not named in README\n", .{name});
        hits += 1;
    }

    var drafts = root.openDir(io, drafts_path, .{ .iterate = true }) catch return hits;
    defer drafts.close(io);
    var entries = drafts.iterate();
    while (try entries.next(io)) |entry| {
        if (entry.kind != .file or std.mem.indexOf(u8, open, entry.name) != null) continue;
        const say = "{s}/{s}: no open.json entry names it (delete it)\n";
        try out.print(say, .{ drafts_path, entry.name });
        hits += 1;
    }
    return hits;
}

fn txt_files(
    gpa: std.mem.Allocator,
    io: std.Io,
    root: std.Io.Dir,
    path: []const u8,
) ![]const []const u8 {
    var names: std.ArrayList([]const u8) = .empty;
    var dir = root.openDir(io, path, .{ .iterate = true }) catch return names.items;
    defer dir.close(io);
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| {
        if (entry.kind == .file and std.mem.endsWith(u8, entry.name, ".txt"))
            try names.append(gpa, try gpa.dupe(u8, entry.name));
    }
    return names.items;
}

// from the line that opens with the key ("kb (", "plans (", "playbooks:") to the blank line
fn paragraph(text: []const u8, key: []const u8) []const u8 {
    var at: usize = 0;
    while (at < text.len) {
        const end = std.mem.indexOfScalarPos(u8, text, at, '\n') orelse text.len;
        const line = text[at..end];
        if (std.mem.startsWith(u8, line, key) and line.len > key.len and
            std.mem.indexOfScalar(u8, " :(", line[key.len]) != null)
        {
            const stop = std.mem.indexOfPos(u8, text, at, "\n\n") orelse text.len;
            return text[at..stop];
        }
        at = end + 1;
    }
    return "";
}

fn has_word(text: []const u8, word: []const u8) bool {
    var from: usize = 0;
    while (std.mem.indexOfPos(u8, text, from, word)) |at| {
        const end = at + word.len;
        const open_left = at == 0 or !is_word_char(text[at - 1]);
        const open_right = end == text.len or !is_word_char(text[end]);
        if (open_left and open_right) return true;
        from = at + 1;
    }
    return false;
}

fn is_word_char(char: u8) bool {
    return std.ascii.isAlphanumeric(char) or char == '-' or char == '_';
}

fn first_line(text: []const u8) []const u8 {
    return text[0 .. std.mem.indexOfScalar(u8, text, '\n') orelse text.len];
}

fn says_kind(line: []const u8, folder: Folder, stem: []const u8) bool {
    if (!std.mem.startsWith(u8, line, folder.prefix)) return false;
    const rest = line[folder.prefix.len..];
    if (!std.mem.startsWith(u8, rest, stem) or !std.mem.startsWith(u8, rest[stem.len..], ": "))
        return false;
    const after = rest[stem.len + 2 ..];
    if (folder.kinds.len == 0) return true;
    for (folder.kinds) |kind| if (std.mem.startsWith(u8, after, kind)) return true;
    return false;
}

fn kind_hint(folder: Folder) []const u8 {
    return if (folder.kinds.len == 0) "" else "knowledge|decisions";
}

const t = std.testing;

test "paragraph and words: a stem counts only as a whole word of its folder's index" {
    const readme = "kb (knowledge): art, zig-0.17, perf.\nplans (unbuilt): mobs.\n\n" ++
        "playbooks: next, art-old.\n";
    try t.expect(has_word(paragraph(readme, "kb"), "zig-0.17"));
    try t.expect(has_word(paragraph(readme, "kb"), "mobs"));
    try t.expect(!has_word(paragraph(readme, "playbooks"), "art"));
    try t.expect(!has_word(paragraph(readme, "kb"), "zig"));
    try t.expectEqualStrings("", paragraph(readme, "kbx"));
}

test "lint names unindexed docs, a missing kind, a draft no job names" {
    const io = t.io;
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const files = [_][2][]const u8{
        .{ readme_path, "agent: rules.txt\n\nkb (knowledge): perf, lean.\nplans: mobs.\n" },
        .{ "agent/rules.txt", "rules\n" },
        .{ "agent/notes.txt", "notes\n" },
        .{ "agent/kb/perf.txt", "perf: knowledge, numbers\n" },
        .{ "agent/kb/lean.txt", "lean 4 here\n" },
        .{ "agent/kb/stray.txt", "stray: knowledge\n" },
        .{ "agent/plans/mobs.txt", "plan mobs: concepts\n" },
        .{ open_path, "{\"notes\": \"agent/drafts/kept.txt\"}\n" },
        .{ "agent/drafts/kept.txt", "x\n" },
        .{ "agent/drafts/old.txt", "x\n" },
    };
    for (files) |file| {
        try tmp.dir.createDirPath(io, std.fs.path.dirname(file[0]).?);
        try tmp.dir.writeFile(io, .{ .sub_path = file[0], .data = file[1] });
    }
    var buf: [2048]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const hits = try lint(arena.allocator(), io, tmp.dir, &w);
    const text = w.buffered();
    for ([_][]const u8{
        "agent/kb/stray.txt: not named in README's kb index",
        "agent/kb/lean.txt: the first line does not open with \"lean: knowledge|decisions\"",
        "agent/notes.txt: not named in README",
        "agent/drafts/old.txt: no open.json entry names it",
    }) |want| try t.expect(std.mem.indexOf(u8, text, want) != null);
    try t.expectEqual(4, hits);
}
