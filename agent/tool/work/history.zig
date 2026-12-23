//! work history: the finished steps, pending until the commit, then read back from its body

// git is the store (kb/design/dev.txt work history): work done notes a step in pending.jsonl (git
// ignored), prepare-commit-msg writes the pending steps into the body, post-commit drops those
// HEAD's message holds; every reader parses bodies here, the old done.jsonl form too
const std = @import("std");
const hold = @import("../session/hold.zig");

pub const pending_path = "agent/pending.jsonl";
pub const max_plain = 120;
// more paths than this fold to their folders in a body
pub const max_files = 40;
const side_index = "agent/scratch/history/index";

/// a finished step until it is committed; tree is the work tree's git tree at the close, the
/// next step's files are what changed since; by is the session that closed it
pub const Pending = struct {
    at: []const u8,
    id: []const u8,
    job: []const u8,
    job_title: []const u8,
    plain: []const u8,
    note: []const u8,
    tree: []const u8 = "",
    by: []const u8 = "",
    files: []const []const u8 = &.{},
    no_shot: ?[]const u8 = null,
    // the job's last step: the job closes with it
    closes: bool = false,
};

/// a step as a commit body holds it; old bodies have no job, the title as plain, how as note
pub const Step = struct {
    id: []const u8,
    job: ?[]const u8 = null,
    closes: bool = false,
    plain: []const u8,
    note: []const u8 = "",
    files: []const []const u8 = &.{},
    no_shot: ?[]const u8 = null,
};

pub fn step_of(line: Pending) Step {
    return .{
        .id = line.id,
        .job = line.job,
        .closes = line.closes,
        .plain = line.plain,
        .note = line.note,
        .files = line.files,
        .no_shot = line.no_shot,
    };
}

pub fn load_pending(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) ![]Pending {
    const text = root.readFileAlloc(io, pending_path, gpa, .unlimited) catch |err| switch (err) {
        error.FileNotFound => return &.{},
        else => return err,
    };
    var lines: std.ArrayList(Pending) = .empty;
    var tokens = std.mem.tokenizeScalar(u8, text, '\n');
    while (tokens.next()) |line| {
        try lines.append(gpa, try std.json.parseFromSliceLeaky(Pending, gpa, line, .{}));
    }
    return lines.items;
}

pub fn save_pending(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    lines: []const Pending,
) !void {
    var text: std.ArrayList(u8) = .empty;
    for (lines) |line| {
        try text.appendSlice(gpa, try std.json.Stringify.valueAlloc(gpa, line, .{}));
        try text.append(gpa, '\n');
    }
    try root.writeFile(io, .{ .sub_path = pending_path, .data = text.items });
}

/// the tree of the session's last pending step, null when it has none: since then its files count
pub fn last_tree(lines: []const Pending, by: []const u8) ?[]const u8 {
    var i = lines.len;
    while (i > 0) : (i -= 1) {
        const line = lines[i - 1];
        if (line.tree.len > 0 and std.mem.eql(u8, line.by, by)) return line.tree;
    }
    return null;
}

/// the changed files without another session's: what it holds, or named in a pending step of its
pub fn own_files(
    gpa: std.mem.Allocator,
    files: []const []const u8,
    lines: []const Pending,
    by: []const u8,
    others: []const hold.Session,
) ![]const []const u8 {
    var own: std.ArrayList([]const u8) = .empty;
    for (files) |path| {
        if (hold.holder_of(others, path) != null or in_step_of_another(lines, by, path)) continue;
        try own.append(gpa, path);
    }
    return own.items;
}

// a shared file (open.json, the kb) is in everyone's steps
fn in_step_of_another(lines: []const Pending, by: []const u8, path: []const u8) bool {
    if (hold.area_of(path) == null) return false;
    for (lines) |line| {
        if (std.mem.eql(u8, line.by, by)) continue;
        for (line.files) |file| if (std.mem.eql(u8, file, path)) return true;
    }
    return false;
}

/// the work tree as a git tree, through a copy of the index (the real one is never touched),
/// and the paths changed since the tree before (the last pending step's, else HEAD's)
pub const Snapshot = struct { tree: []const u8, files: []const []const u8 };

pub fn snapshot(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    env: *const std.process.Environ.Map,
    before: ?[]const u8,
) !Snapshot {
    const index = try git(io, gpa, root, null, &.{ "rev-parse", "--git-path", "index" });
    try root.createDirPath(io, std.fs.path.dirname(side_index).?);
    try root.copyFile(index, root, side_index, io, .{});
    // the copy keeps the index's mtime: git checks by content every entry not older than its
    // index (racy git), a fresh mtime would hide a same size edit made in the same second
    const written = try root.statFile(io, index, .{});
    try root.setTimestamps(io, side_index, .{ .modify_timestamp = .{ .new = written.mtime } });
    var side = try env.clone(gpa);
    try side.put("GIT_INDEX_FILE", side_index);
    _ = try git(io, gpa, root, &side, &.{ "add", "-A" });
    const tree = try git(io, gpa, root, &side, &.{"write-tree"});
    const since = before orelse try git(io, gpa, root, null, &.{ "rev-parse", "HEAD^{tree}" });
    const names = try git(io, gpa, root, null, &.{
        "diff-tree", "-r", "--name-only", "--no-renames", since, tree,
    });
    var files: std.ArrayList([]const u8) = .empty;
    var lines = std.mem.tokenizeScalar(u8, names, '\n');
    while (lines.next()) |path| try files.append(gpa, path);
    return .{ .tree = tree, .files = files.items };
}

/// git's stdout, trimmed; argv only, never a shell
fn git(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    env: ?*const std.process.Environ.Map,
    args: []const []const u8,
) ![]const u8 {
    const argv = try std.mem.concat(gpa, []const u8, &.{ &.{"git"}, args });
    const result = try std.process.run(gpa, io, .{
        .argv = argv,
        .cwd = .{ .dir = root },
        .environ_map = env,
    });
    if (result.term != .exited or result.term.exited != 0) {
        std.debug.print("git {s}: {s}", .{ args[0], result.stderr });
        return error.Git;
    }
    return std.mem.trimEnd(u8, result.stdout, "\n");
}

/// a step's images in history_dir: <id>-<n>.png a still, <id>-<n>-<frames>f<fps>.png a clip (its
/// frames side by side in one strip); one image px an art px, never scaled (kb/design/dev.txt)
pub const history_dir = "agent/history";
pub const max_step_bytes = 100 * 1024;
pub const max_frame = [2]u32{ 320, 180 };
pub const clip_frames = [2]u32{ 2, 16 };

pub const Image = struct { id: []const u8, number: u32, frames: u32 = 1, fps: u32 = 0 };

pub fn image_name(gpa: std.mem.Allocator, image: Image) ![]const u8 {
    const id, const number = .{ image.id, image.number };
    if (image.frames == 1) return std.fmt.allocPrint(gpa, "{s}-{d}.png", .{ id, number });
    return std.fmt.allocPrint(gpa, "{s}-{d}-{d}f{d}.png", .{ id, number, image.frames, image.fps });
}

/// the image a file name stands for, null when it fits neither form
pub fn image_of(name: []const u8) ?Image {
    if (!std.mem.endsWith(u8, name, ".png")) return null;
    var stem = name[0 .. name.len - ".png".len];
    var image: Image = .{ .id = "", .number = 0 };
    const last = stem[(std.mem.lastIndexOfScalar(u8, stem, '-') orelse return null) + 1 ..];
    if (std.mem.indexOfScalar(u8, last, 'f')) |f| {
        image.frames = std.fmt.parseInt(u32, last[0..f], 10) catch return null;
        image.fps = std.fmt.parseInt(u32, last[f + 1 ..], 10) catch return null;
        if (image.frames < clip_frames[0] or image.frames > clip_frames[1] or image.fps == 0)
            return null;
        stem = stem[0 .. stem.len - last.len - 1];
    }
    const dash = std.mem.lastIndexOfScalar(u8, stem, '-') orelse return null;
    image.number = std.fmt.parseInt(u32, stem[dash + 1 ..], 10) catch return null;
    image.id = stem[0..dash];
    if (image.number == 0 or !is_id(image.id)) return null;
    return image;
}

/// what is wrong with an image of this name and png size, null when it fits
pub fn image_problem(name: []const u8, size: [2]u32) ?[]const u8 {
    const image = image_of(name) orelse return "not <id>-<n>.png or <id>-<n>-<frames>f<fps>.png";
    if (size[0] % image.frames != 0) return "the strip's width is not frames times one frame";
    if (size[0] / image.frames > max_frame[0] or size[1] > max_frame[1])
        return "a frame past 320x180: take it with ctl --launch --headless, never scaled";
    return null;
}

/// the first number no image of the id has yet
pub fn next_number(io: std.Io, root: std.Io.Dir, id: []const u8) !u32 {
    var dir = root.openDir(io, history_dir, .{ .iterate = true }) catch |err| switch (err) {
        error.FileNotFound => return 1,
        else => return err,
    };
    defer dir.close(io);
    var highest: u32 = 0;
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| {
        const image = image_of(entry.name) orelse continue;
        if (std.mem.eql(u8, image.id, id)) highest = @max(highest, image.number);
    }
    return highest + 1;
}

/// the commit body of the pending steps:
///   - <id> [<job>( closed)]: <plain>
///     note: <note>
///     files: <path> .. (left out when the commit holds one step; folded past max_files)
///     no image: <reason>
pub fn body(gpa: std.mem.Allocator, lines: []const Pending) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    for (lines) |line| {
        const closed = if (line.closes) " closed" else "";
        try out.print(gpa, "- {s} [{s}{s}]: {s}\n", .{ line.id, line.job, closed, line.plain });
        if (line.note.len != 0) try out.print(gpa, "  note: {s}\n", .{line.note});
        if (lines.len > 1 and line.files.len != 0) {
            const paths = try folded(gpa, line.files);
            try out.print(gpa, "  files: {s}\n", .{try std.mem.join(gpa, " ", paths)});
        }
        if (line.no_shot) |reason| try out.print(gpa, "  no image: {s}\n", .{reason});
    }
    return out.items;
}

/// the paths, cut to fewer folder levels until at most max_files remain; a cut path ends in /
pub fn folded(gpa: std.mem.Allocator, paths: []const []const u8) ![]const []const u8 {
    if (paths.len <= max_files) return paths;
    var depth: usize = 0;
    for (paths) |path| depth = @max(depth, std.mem.countScalar(u8, path, '/'));
    while (true) : (depth -= 1) {
        var kept: std.ArrayList([]const u8) = .empty;
        for (paths) |path| {
            const cut = try cut_to(gpa, path, depth);
            const last = if (kept.items.len == 0) "" else kept.items[kept.items.len - 1];
            if (!std.mem.eql(u8, cut, last)) try kept.append(gpa, cut);
        }
        if (kept.items.len <= max_files or depth == 0) return kept.items;
    }
}

// the path through its first depth + 1 folders, ending in "/"; a shallower path stays whole
fn cut_to(gpa: std.mem.Allocator, path: []const u8, depth: usize) ![]const u8 {
    var slashes: usize = 0;
    for (path, 0..) |char, i| if (char == '/') {
        slashes += 1;
        if (slashes > depth) return gpa.dupe(u8, path[0 .. i + 1]);
    };
    return path;
}

/// the pending steps appended to a commit message file (prepare-commit-msg)
pub fn append_body(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, path: []const u8) !void {
    const lines = try load_pending(io, gpa, root);
    if (lines.len == 0) return;
    const message = try root.readFileAlloc(io, path, gpa, .unlimited);
    const text = try std.mem.concat(gpa, u8, &.{
        std.mem.trimEnd(u8, message, "\n"), "\n\n", try body(gpa, lines),
    });
    try root.writeFile(io, .{ .sub_path = path, .data = text });
}

/// the steps HEAD's message holds leave pending.jsonl (post-commit)
pub fn drop_committed(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) !void {
    const lines = try load_pending(io, gpa, root);
    if (lines.len == 0) return;
    const message = try git(io, gpa, root, null, &.{ "log", "-1", "--format=%B" });
    try save_pending(io, gpa, root, try uncommitted(gpa, lines, message));
}

/// the steps of a commit body, new form and old ("- <id>: <title>; <how>"); other lines, other
/// bullets among them, are skipped
pub fn parse(gpa: std.mem.Allocator, text: []const u8) ![]Step {
    var steps: std.ArrayList(Step) = .empty;
    // the new form step whose indented lines follow
    var open: ?*Step = null;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (open != null and std.mem.startsWith(u8, line, "  ")) {
            try detail(gpa, open.?, line[2..]);
            continue;
        }
        open = null;
        if (!std.mem.startsWith(u8, line, "- ")) continue;
        const rest = line[2..];
        const id_end = std.mem.indexOfAny(u8, rest, " :") orelse continue;
        const id = rest[0..id_end];
        if (!is_id(id)) continue;
        const after = rest[id_end..];
        if (std.mem.startsWith(u8, after, " [")) {
            const close = std.mem.indexOf(u8, after, "]: ") orelse continue;
            var job = after[2..close];
            const closes = std.mem.endsWith(u8, job, " closed");
            if (closes) job = job[0 .. job.len - " closed".len];
            if (!is_id(job)) continue;
            try steps.append(gpa, .{
                .id = id,
                .job = job,
                .closes = closes,
                .plain = after[close + 3 ..],
            });
            open = &steps.items[steps.items.len - 1];
        } else if (std.mem.startsWith(u8, after, ": ")) {
            const old = after[2..];
            const cut = how_start(old) orelse continue;
            try steps.append(gpa, .{ .id = id, .plain = old[0..cut], .note = old[cut + 2 ..] });
        }
    }
    return steps.items;
}

fn detail(gpa: std.mem.Allocator, step: *Step, line: []const u8) !void {
    if (std.mem.startsWith(u8, line, "note: ")) {
        step.note = line["note: ".len..];
    } else if (std.mem.startsWith(u8, line, "no image: ")) {
        step.no_shot = line["no image: ".len..];
    } else if (std.mem.startsWith(u8, line, "files: ")) {
        var files: std.ArrayList([]const u8) = .empty;
        var paths = std.mem.tokenizeScalar(u8, line["files: ".len..], ' ');
        while (paths.next()) |path| try files.append(gpa, path);
        step.files = files.items;
    }
}

fn is_id(text: []const u8) bool {
    if (text.len == 0) return false;
    for (text) |char| switch (char) {
        'a'...'z', '0'...'9', '-' => {},
        else => return false,
    };
    return true;
}

// the old form's "; " before the how: the first outside parentheses that a how starts after
// (the hook stripped "built in main ", so a built how starts with its parenthesis)
fn how_start(text: []const u8) ?usize {
    const starts = [_][]const u8{ "(", "answered", "dropped", "built", "subs done" };
    var depth: usize = 0;
    for (text, 0..) |char, i| switch (char) {
        '(' => depth += 1,
        ')' => depth -|= 1,
        ';' => if (depth == 0 and std.mem.startsWith(u8, text[i..], "; ")) {
            for (starts) |start| if (std.mem.startsWith(u8, text[i + 2 ..], start)) return i;
        },
        else => {},
    };
    return null;
}

/// the pending steps a commit message does not hold yet (an aborted commit, an amend or a hand
/// written message loses nothing)
pub fn uncommitted(
    gpa: std.mem.Allocator,
    lines: []const Pending,
    message: []const u8,
) ![]const Pending {
    const steps = try parse(gpa, message);
    var kept: std.ArrayList(Pending) = .empty;
    for (lines) |line| {
        const held = for (steps) |step| {
            if (std.mem.eql(u8, step.id, line.id)) break true;
        } else false;
        if (!held) try kept.append(gpa, line);
    }
    return kept.items;
}

pub const Dated = struct { at: []const u8, step: Step, pending: bool };
// enough commits to find the last few steps (many commits hold none)
const commits_read = "40";

/// the newest count steps, newest first: pending, then the commits' from git log
pub fn recent(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    count: usize,
) ![]const Dated {
    var out: std.ArrayList(Dated) = .empty;
    const lines = try load_pending(io, gpa, root);
    var i = lines.len;
    while (i > 0 and out.items.len < count) : (i -= 1) {
        const line = lines[i - 1];
        try out.append(gpa, .{ .at = line.at, .step = step_of(line), .pending = true });
    }
    // a commit's date, its body, one record a commit
    const format = "--format=%ad%x1f%B%x1e";
    const date = "--date=format:%Y-%m-%d %H:%M";
    const log = try git(io, gpa, root, null, &.{ "log", "-n", commits_read, date, format });
    var commits = std.mem.tokenizeScalar(u8, log, 0x1e);
    while (commits.next()) |commit| {
        const record = std.mem.trimStart(u8, commit, "\n");
        const split = std.mem.indexOfScalar(u8, record, 0x1f) orelse continue;
        const steps = try parse(gpa, record[split + 1 ..]);
        var k = steps.len;
        while (k > 0 and out.items.len < count) : (k -= 1) {
            const at = record[0..split];
            try out.append(gpa, .{ .at = at, .step = steps[k - 1], .pending = false });
        }
    }
    return out.items;
}

const t = std.testing;

fn pending_of(id: []const u8, files: []const []const u8) Pending {
    return .{
        .at = "2026-12-20 03:00",
        .id = id,
        .job = "job",
        .job_title = "a job",
        .plain = "the bow \"shines\"",
        .note = "built in main; next: b",
        .files = files,
    };
}

test "body and parse: the new form round trips, files only with several steps" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var two = [_]Pending{
        pending_of("a", &.{ "src/x.zig", "agent/open.json" }),
        pending_of("b", &.{}),
    };
    two[1].closes = true;
    two[1].no_shot = "a tool";
    const text = try body(gpa, &two);
    const want =
        \\- a [job]: the bow "shines"
        \\  note: built in main; next: b
        \\  files: src/x.zig agent/open.json
        \\- b [job closed]: the bow "shines"
        \\  note: built in main; next: b
        \\  no image: a tool
        \\
    ;
    try t.expectEqualStrings(want, text);
    const steps = try parse(gpa, try std.mem.concat(gpa, u8, &.{ "Title of it\n\n", text }));
    try t.expectEqual(2, steps.len);
    try t.expectEqualStrings("job", steps[0].job.?);
    try t.expectEqualStrings("agent/open.json", steps[0].files[1]);
    try t.expectEqualStrings("built in main; next: b", steps[0].note);
    try t.expect(steps[1].closes and std.mem.eql(u8, steps[1].no_shot.?, "a tool"));
    const one = try body(gpa, two[0..1]);
    try t.expect(std.mem.indexOf(u8, one, "files:") == null);
}

test "parse: the old form, its how after the first fitting \"; \"; other bullets skipped" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const text =
        \\Ebur class
        \\
        \\- ebur-class: the class: moves, kinds; tests; (fight/weapon/ebur.zig; 6 kinds)
        \\- ebur-tree: twig words; level tests; answered: arrow, a new round (next: x)
        \\- tick-sprites: per tick list; dropped the cache (the user); built the skip
        \\- cat-gun: Kittygun: a held cat that shoots; subs done
        \\- fixed the thing: by hand; (not an id)
        \\- gate: faster now
        \\  note: not a detail of an old step
    ;
    const steps = try parse(arena.allocator(), text);
    try t.expectEqual(4, steps.len);
    try t.expectEqualStrings("the class: moves, kinds; tests", steps[0].plain);
    try t.expectEqualStrings("(fight/weapon/ebur.zig; 6 kinds)", steps[0].note);
    try t.expectEqualStrings("answered: arrow, a new round (next: x)", steps[1].note);
    try t.expectEqualStrings("dropped the cache (the user); built the skip", steps[2].note);
    try t.expectEqualStrings("subs done", steps[3].note);
    try t.expect(steps[0].job == null and steps[3].note.len != 0);
}

test "uncommitted: a step stays pending until a message holds its id (an amend keeps it)" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const lines = [_]Pending{ pending_of("a", &.{}), pending_of("b", &.{}) };
    const message = try std.mem.concat(gpa, u8, &.{ "T\n\n", try body(gpa, lines[0..1]) });
    const after_commit = try uncommitted(gpa, &lines, message);
    try t.expectEqual(1, after_commit.len);
    try t.expectEqualStrings("b", after_commit[0].id);
    try t.expectEqual(2, (try uncommitted(gpa, &lines, "amended by hand\n\n- a fix")).len);
}

test "folded: past max_files the paths cut to fewer folder levels" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var paths: std.ArrayList([]const u8) = .empty;
    for (0..30) |i| try paths.append(gpa, try std.fmt.allocPrint(gpa, "a/b/{d}.zig", .{i}));
    for (0..30) |i| try paths.append(gpa, try std.fmt.allocPrint(gpa, "a/c/d/{d}.png", .{i}));
    try paths.append(gpa, "build.zig");
    const out = try folded(gpa, paths.items);
    try t.expectEqual(32, out.len);
    try t.expectEqualStrings("a/c/d/", out[30]);
    try t.expectEqualStrings("build.zig", out[31]);
    for (0..15) |i| try paths.insert(gpa, 0, try std.fmt.allocPrint(gpa, "a/a{d}.zig", .{i}));
    const shallow = try folded(gpa, paths.items);
    try t.expectEqual(18, shallow.len);
    try t.expectEqualStrings("a/b/", shallow[15]);
    try t.expectEqualStrings("a/c/", shallow[16]);
    try t.expectEqual(2, (try folded(gpa, &.{ "x/y.zig", "z.zig" })).len);
}

test "image names: both forms round trip, a bad name or size is named" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const clip: Image = .{ .id = "ebur-arrow-fx", .number = 2, .frames = 8, .fps = 12 };
    const name = try image_name(gpa, clip);
    try t.expectEqualStrings("ebur-arrow-fx-2-8f12.png", name);
    try t.expectEqualDeep(clip, image_of(name).?);
    const still = image_of("a-b-3.png").?;
    try t.expect(still.number == 3 and still.frames == 1 and std.mem.eql(u8, still.id, "a-b"));
    const bad = [_][]const u8{ "a-0.png", "a.png", "A-1.png", "a-1-1f2.png", "a-1-17f2.png" };
    for (bad) |bad_name| try t.expect(image_of(bad_name) == null);
    try t.expect(image_of("a-1.gif") == null);
    try t.expect(image_problem("a-1.png", .{ 320, 180 }) == null);
    try t.expect(image_problem("a-1-4f8.png", .{ 4 * 120, 80 }) == null);
    try t.expect(image_problem("a-1.png", .{ 640, 360 }) != null);
    try t.expect(image_problem("a-1-4f8.png", .{ 4 * 120 + 1, 80 }) != null);
    try t.expect(image_problem("a.png", .{ 1, 1 }) != null);
}

test "snapshot: the files since the last tree, the real index untouched" {
    const io = t.io;
    var tmp = t.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var env: std.process.Environ.Map = .init(gpa);
    try env.put("PATH", "/usr/bin:/bin");
    try env.put("GIT_AUTHOR_NAME", "t");
    try env.put("GIT_AUTHOR_EMAIL", "t@t");
    try env.put("GIT_COMMITTER_NAME", "t");
    try env.put("GIT_COMMITTER_EMAIL", "t@t");
    const setup = [_][]const []const u8{
        &.{ "init", "-q" }, &.{ "add", "kept.txt", ".gitignore" }, &.{ "commit", "-qm", "first" },
    };
    try tmp.dir.writeFile(io, .{ .sub_path = "kept.txt", .data = "1" });
    try tmp.dir.writeFile(io, .{ .sub_path = ".gitignore", .data = "agent/scratch/\n" });
    for (setup) |args| _ = try git(io, gpa, tmp.dir, &env, args);
    // the racy case made likely (two writes in one clock tick): a same size edit, the index no
    // newer than the file, ctime not compared; a copy with a fresh mtime missed the edit in 4 of
    // 240 runs under load, none of 800 with the kept mtime (2026-12-20)
    _ = try git(io, gpa, tmp.dir, &env, &.{ "config", "core.trustctime", "false" });
    const staged = try tmp.dir.statFile(io, "kept.txt", .{});
    try tmp.dir.writeFile(io, .{ .sub_path = "kept.txt", .data = "2" });
    const same_time: std.Io.File.SetTimestamp = .{ .new = staged.mtime };
    for ([_][]const u8{ "kept.txt", ".git/index" }) |path| {
        try tmp.dir.setTimestamps(io, path, .{ .modify_timestamp = same_time });
    }
    try tmp.dir.writeFile(io, .{ .sub_path = "new.txt", .data = "n" });
    const first = try snapshot(io, gpa, tmp.dir, &env, null);
    try t.expectEqual(2, first.files.len);
    try t.expectEqualStrings("kept.txt", first.files[0]);
    try tmp.dir.writeFile(io, .{ .sub_path = "new.txt", .data = "m" });
    const second = try snapshot(io, gpa, tmp.dir, &env, first.tree);
    try t.expectEqual(1, second.files.len);
    try t.expectEqualStrings("new.txt", second.files[0]);
    const real_index = try git(io, gpa, tmp.dir, &env, &.{ "diff", "--cached", "--name-only" });
    try t.expectEqualStrings("", real_index);
}

test "two sessions' steps: each since its own last tree, without the other's files" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    var line: Pending = .{
        .at = "x",
        .id = "a",
        .job = "a",
        .job_title = "t",
        .plain = "p",
        .note = "",
        .tree = "tree-a",
        .by = "1-1",
        .files = &.{ "src/a.zig", "agent/open.json" },
    };
    const first = line;
    line.tree = "tree-b";
    line.by = "2-2";
    line.files = &.{"agent/web/b.js"};
    const lines = [_]Pending{ first, line };
    try std.testing.expectEqualStrings("tree-a", last_tree(&lines, "1-1").?);
    try std.testing.expectEqual(null, last_tree(&lines, "3-3"));

    const files = [_][]const u8{
        "agent/open.json", "agent/web/c.js", "agent/web/b.js", "src/a.zig",
    };
    const other: hold.Session = .{ .pid = 1, .born = 1, .holds = &.{hold.code} };
    const own = try own_files(arena.allocator(), &files, &lines, "3-3", &.{other});
    try std.testing.expectEqualDeep(@as([]const []const u8, files[0..2]), own);
}
