//! session hold: where each live session works, its claims in a file of its own

// no server: a session writes only its own agent/scratch/session/<pid>.json and reads the
// others'; one whose process is gone counts for nothing (kb/design/dev.txt parallel sessions)
const std = @import("std");
const shell = @import("../shell.zig");
const store = @import("../store.zig");

const state_dir = "agent/scratch/session";
const lock_name = "session";

/// all compiled code is one seat: every build, test and gate reads the one tree, so a half done
/// edit of one session turns the other's red
pub const code = "code";
const code_paths = [_][]const u8{
    "src/", "tool/", "assets/", "test/", "proofs/", "build.zig", "build.zig.zon",
};
// every session writes these, by small exact edits or a tool under a lock: nobody holds them
const shared_paths = [_][]const u8{
    "agent/open.json", "agent/debt.json",  "agent/budgets.json", "agent/pending.jsonl",
    "agent/rules.txt", "agent/README.txt", "agent/taste.txt",    "agent/taste/",
    "agent/kb/",       "agent/playbooks/", "agent/plans/",       "agent/handoff/",
    state_dir ++ "/",
};
// a folder in here belongs whole to the session that writes in it first
const folder_roots = [_][]const u8{ "agent/scratch/", "agent/pages/" };

/// a session's process; born is its start in clock ticks: a pid used again is another process
pub const Id = struct { pid: i32, born: u64 };

pub const Session = struct {
    pid: i32,
    born: u64,
    name: []const u8 = "",
    job: []const u8 = "",
    holds: []const []const u8 = &.{},
    // says when the conversation went on in another process (sent to the background)
    transcript: []const u8 = "",

    pub fn works(self: Session) bool {
        return self.job.len > 0 or self.holds.len > 0;
    }

    /// the name a person knows it by
    pub fn called(self: Session) []const u8 {
        if (self.name.len > 0) return self.name;
        return if (self.job.len > 0) self.job else "unnamed";
    }

    fn is(self: Session, id: Id) bool {
        return self.pid == id.pid and self.born == id.born;
    }
};

/// what a session asks for; a job starts its claims anew, paths alone join them
pub const Want = struct {
    name: ?[]const u8 = null,
    job: ?[]const u8 = null,
    paths: []const []const u8 = &.{},
};

/// the session in the way and what it has: the area, the job or the name asked for
pub const Refusal = struct { holder: Session, what: []const u8 };

/// the claude process this tool runs under, null outside a session
pub fn current(io: std.Io, gpa: std.mem.Allocator) !?Id {
    var pid: i32 = std.os.linux.getppid();
    while (pid > 1) {
        const process = try process_of(io, gpa, pid) orelse return null;
        if (try is_claude(io, gpa, pid)) return .{ .pid = pid, .born = process.born };
        pid = process.parent;
    }
    return null;
}

/// a running process as a session
pub fn of_pid(io: std.Io, gpa: std.mem.Allocator, pid: i32) !?Id {
    const process = try process_of(io, gpa, pid) orelse return null;
    return .{ .pid = pid, .born = process.born };
}

const Process = struct { parent: i32, born: u64 };

fn process_of(io: std.Io, gpa: std.mem.Allocator, pid: i32) !?Process {
    return parse_stat(try shell.proc_file(io, gpa, pid, "stat") orelse return null);
}

/// proc_pid_stat(5): the name in brackets may hold spaces and brackets, so fields count from its
/// last one; the parent is field 4, the start time field 22
fn parse_stat(stat: []const u8) ?Process {
    const first_after_name = 3;
    const name_end = std.mem.lastIndexOfScalar(u8, stat, ')') orelse return null;
    var process: Process = .{ .parent = 0, .born = 0 };
    var fields = std.mem.tokenizeAny(u8, stat[name_end + 1 ..], " \n");
    var number: usize = first_after_name;
    while (fields.next()) |field| : (number += 1) {
        if (number == 4) process.parent = std.fmt.parseInt(i32, field, 10) catch return null;
        if (number != 22) continue;
        process.born = std.fmt.parseInt(u64, field, 10) catch return null;
        return process;
    }
    return null;
}

fn is_claude(io: std.Io, gpa: std.mem.Allocator, pid: i32) !bool {
    const comm = try shell.proc_file(io, gpa, pid, "comm") orelse return false;
    if (std.mem.eql(u8, std.mem.trimEnd(u8, comm, "\n"), "claude")) return true;
    // a background session's process is named by its version alone
    const exe_path = try std.fmt.allocPrint(gpa, "/proc/{d}/exe", .{pid});
    var buffer: [std.Io.Dir.max_path_bytes]u8 = undefined;
    const length = std.Io.Dir.readLinkAbsolute(io, exe_path, &buffer) catch return false;
    return std.mem.indexOf(u8, buffer[0..length], "/claude/versions/") != null;
}

/// every session still running that has a state file
pub fn live(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) ![]const Session {
    var dir = root.openDir(io, state_dir, .{ .iterate = true }) catch |err| switch (err) {
        error.FileNotFound => return &.{},
        else => return err,
    };
    defer dir.close(io);
    var sessions: std.ArrayList(Session) = .empty;
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| {
        if (!std.mem.endsWith(u8, entry.name, ".json")) continue;
        const name = try gpa.dupe(u8, entry.name);
        const session = store.load(Session, io, gpa, dir, name) catch continue;
        const process = try process_of(io, gpa, session.pid);
        if (process != null and process.?.born == session.born) {
            try sessions.append(gpa, session);
        } else dir.deleteFile(io, name) catch {};
    }
    return sessions.items;
}

/// the state of a session, empty before its first claim
pub fn state_of(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, id: Id) !Session {
    for (try live(io, gpa, root)) |session| if (session.is(id)) return session;
    return .{ .pid = id.pid, .born = id.born };
}

/// the other sessions at work here; outside a session (id null) every one is another
pub fn others(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    id: ?Id,
) ![]const Session {
    var working: std.ArrayList(Session) = .empty;
    for (try live(io, gpa, root)) |session| {
        if (id != null and session.is(id.?)) continue;
        if (session.works()) try working.append(gpa, session);
    }
    return working.items;
}

/// what a path is held as: all code as one, a scratch or page folder whole, else the file
/// itself; null for the files every session writes
pub fn area_of(path: []const u8) ?[]const u8 {
    for (shared_paths) |shared| if (within(path, shared)) return null;
    for (code_paths) |part| if (within(path, part)) return code;
    for (folder_roots) |folder_root| {
        const below = std.mem.cutPrefix(u8, path, folder_root) orelse continue;
        const slash = std.mem.indexOfScalar(u8, below, '/') orelse return path;
        return path[0 .. folder_root.len + slash + 1];
    }
    return path;
}

fn within(path: []const u8, area: []const u8) bool {
    if (std.mem.eql(u8, path, area)) return true;
    return std.mem.endsWith(u8, area, "/") and std.mem.startsWith(u8, path, area);
}

fn overlap(a: []const u8, b: []const u8) bool {
    return within(a, b) or within(b, a);
}

/// the session among these that holds a path
pub fn holder_of(sessions: []const Session, path: []const u8) ?Session {
    const area = area_of(path) orelse return null;
    for (sessions) |session| for (session.holds) |held| if (overlap(area, held)) return session;
    return null;
}

/// writes what the session wants into its state, or changes nothing and names who is in the way
pub fn claim(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    id: Id,
    want: Want,
) !?Refusal {
    const before = try state_of(io, gpa, root, id);
    if (want.name == null and want.job == null and covers(before.holds, want.paths)) return null;

    const turn = try store.lock(io, root, lock_name);
    defer turn.close(io);
    var state = try state_of(io, gpa, root, id);
    for (try others(io, gpa, root, id)) |other| {
        if (want.name) |name| if (std.mem.eql(u8, name, other.name))
            return .{ .holder = other, .what = name };
        if (want.job) |job| if (std.mem.eql(u8, job, other.job))
            return .{ .holder = other, .what = job };
        for (want.paths) |path| if (holder_of(&.{other}, path) != null)
            return .{ .holder = other, .what = area_of(path).? };
    }
    if (want.name) |name| state.name = name;
    if (want.job) |job| {
        state.job = job;
        state.holds = &.{};
    }
    var holds: std.ArrayList([]const u8) = .empty;
    try holds.appendSlice(gpa, state.holds);
    for (want.paths) |path| {
        const area = area_of(path) orelse continue;
        if (!covers(holds.items, &.{path})) try holds.append(gpa, area);
    }
    state.holds = holds.items;
    try save(io, gpa, root, state);
    return null;
}

fn covers(holds: []const []const u8, paths: []const []const u8) bool {
    for (paths) |path| {
        const area = area_of(path) orelse continue;
        for (holds) |held| {
            if (within(area, held)) break;
        } else return false;
    }
    return true;
}

/// the session's job and claims go, its name stays
pub fn drop(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, id: Id) !void {
    const turn = try store.lock(io, root, lock_name);
    defer turn.close(io);
    var state = try state_of(io, gpa, root, id);
    state.job = "";
    state.holds = &.{};
    try save(io, gpa, root, state);
}

/// a started session's transcript joins its state; one that goes on with the conversation of
/// `before` takes over its name, job and claims, and the process left behind holds nothing
pub fn begin(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    id: Id,
    transcript: []const u8,
    before: ?Session,
) !void {
    const turn = try store.lock(io, root, lock_name);
    defer turn.close(io);
    var state = before orelse try state_of(io, gpa, root, id);
    state.pid = id.pid;
    state.born = id.born;
    state.transcript = transcript;
    try save(io, gpa, root, state);
    const left = before orelse return;
    try save(io, gpa, root, .{ .pid = left.pid, .born = left.born, .transcript = left.transcript });
}

fn save(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, state: Session) !void {
    try root.createDirPath(io, state_dir);
    const path = try std.fmt.allocPrint(gpa, state_dir ++ "/{d}.json", .{state.pid});
    // renamed into place: another session never reads half a file
    const part = try std.fmt.allocPrint(gpa, "{s}.part", .{path});
    try root.writeFile(io, .{ .sub_path = part, .data = try store.render(gpa, state) });
    try root.rename(part, root, path, io);
}

/// one line: who, its job, what it holds
pub fn print(session: Session, out: *std.Io.Writer) !void {
    try out.print("{s} (pid {d}", .{ session.called(), session.pid });
    if (session.job.len > 0) try out.print(", job {s}", .{session.job});
    try out.writeAll(")");
    for (session.holds, 0..) |held, i| {
        try out.print("{s}{s}", .{ if (i == 0) " holds " else ", ", held });
    }
    try out.writeAll("\n");
}

test "parse_stat: a name with spaces and brackets, the parent and the start time" {
    const stat = "42 (a (b) c) S 7 42 42 0 -1 4194304 1 0 0 0 3 1 0 0 20 0 9 0 33934851 5 6\n";
    const process = parse_stat(stat).?;
    try std.testing.expectEqual(7, process.parent);
    try std.testing.expectEqual(33_934_851, process.born);
    try std.testing.expectEqual(null, parse_stat("42 (a) S 7"));
}

test "area_of: code is one seat, a scratch folder whole, the shared files nobody's" {
    try std.testing.expectEqualStrings(code, area_of("src/game/Player.zig").?);
    try std.testing.expectEqualStrings(code, area_of("assets/sheet.png").?);
    try std.testing.expectEqualStrings(code, area_of("build.zig").?);
    try std.testing.expectEqualStrings("agent/tool/px.zig", area_of("agent/tool/px.zig").?);
    try std.testing.expectEqualStrings("agent/scratch/a/", area_of("agent/scratch/a/b/c.txt").?);
    try std.testing.expectEqualStrings("agent/scratch/a.txt", area_of("agent/scratch/a.txt").?);
    try std.testing.expectEqual(null, area_of("agent/open.json"));
    try std.testing.expectEqual(null, area_of("agent/kb/design/dev.txt"));
}

// two live processes stand in for two sessions: the test and its parent
const Pair = struct {
    tmp: std.testing.TmpDir,
    arena: std.heap.ArenaAllocator,
    a: Id,
    b: Id,

    fn init() !Pair {
        const io = std.testing.io;
        var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
        const gpa = arena.allocator();
        const a = (try of_pid(io, gpa, std.os.linux.getpid())).?;
        const b = (try of_pid(io, gpa, std.os.linux.getppid())).?;
        return .{
            .tmp = std.testing.tmpDir(.{}),
            .arena = arena,
            .a = a,
            .b = b,
        };
    }

    fn deinit(self: *Pair) void {
        self.tmp.cleanup();
        self.arena.deinit();
    }

    fn ask(self: *Pair, id: Id, want: Want) !?Refusal {
        return claim(std.testing.io, self.arena.allocator(), self.tmp.dir, id, want);
    }
};

test "claim: one session a code seat, an area, a job and a name; free again after drop" {
    var pair: Pair = try .init();
    defer pair.deinit();
    const forms: Want = .{ .name = "bodies", .job = "forms", .paths = &.{"src/a.zig"} };
    try std.testing.expectEqual(null, try pair.ask(pair.a, forms));

    const refusal = (try pair.ask(pair.b, .{ .paths = &.{"assets/sheet.png"} })).?;
    try std.testing.expectEqualStrings(code, refusal.what);
    try std.testing.expectEqualStrings("bodies", refusal.holder.called());
    try std.testing.expect(try pair.ask(pair.b, .{ .job = "forms" }) != null);
    try std.testing.expect(try pair.ask(pair.b, .{ .name = "bodies" }) != null);
    try std.testing.expectEqual(null, try pair.ask(pair.b, .{ .paths = &.{"agent/open.json"} }));
    try std.testing.expectEqual(null, try pair.ask(pair.b, .{ .paths = &.{"agent/web/a.js"} }));
    try std.testing.expect(try pair.ask(pair.a, .{ .paths = &.{"agent/web/"} }) != null);

    const gpa = pair.arena.allocator();
    try drop(std.testing.io, gpa, pair.tmp.dir, pair.a);
    try std.testing.expectEqual(null, try pair.ask(pair.b, .{ .paths = &.{"src/a.zig"} }));
    const state = try state_of(std.testing.io, gpa, pair.tmp.dir, pair.a);
    try std.testing.expectEqualStrings("bodies", state.name);
    try std.testing.expect(!state.works());
}

test "claim: a refused one changes nothing, a job starts the claims anew" {
    var pair: Pair = try .init();
    defer pair.deinit();
    const gpa = pair.arena.allocator();
    try std.testing.expectEqual(null, try pair.ask(pair.a, .{ .paths = &.{"src/a.zig"} }));
    const both: Want = .{ .job = "x", .paths = &.{ "agent/web/a.js", "src/b.zig" } };
    try std.testing.expect(try pair.ask(pair.b, both) != null);
    try std.testing.expect(!(try state_of(std.testing.io, gpa, pair.tmp.dir, pair.b)).works());

    try std.testing.expectEqual(null, try pair.ask(pair.a, .{ .job = "y" }));
    try std.testing.expectEqual(null, try pair.ask(pair.b, both));
}

test "begin: a conversation gone on in another process takes its claims along" {
    var pair: Pair = try .init();
    defer pair.deinit();
    const io = std.testing.io;
    const gpa = pair.arena.allocator();
    try begin(io, gpa, pair.tmp.dir, pair.a, "a.jsonl", null);
    const forms: Want = .{ .name = "bodies", .job = "forms", .paths = &.{"src/a.zig"} };
    try std.testing.expectEqual(null, try pair.ask(pair.a, forms));
    const before = try state_of(io, gpa, pair.tmp.dir, pair.a);
    try std.testing.expectEqualStrings("a.jsonl", before.transcript);

    try begin(io, gpa, pair.tmp.dir, pair.b, "b.jsonl", before);
    try std.testing.expect(!(try state_of(io, gpa, pair.tmp.dir, pair.a)).works());
    const after = try state_of(io, gpa, pair.tmp.dir, pair.b);
    try std.testing.expectEqualStrings("bodies", after.name);
    try std.testing.expectEqualStrings("b.jsonl", after.transcript);
    try std.testing.expect(try pair.ask(pair.a, .{ .paths = &.{"src/b.zig"} }) != null);
}

test "a session whose process is gone, or whose pid is another process now, holds nothing" {
    var pair: Pair = try .init();
    defer pair.deinit();
    const gone: Id = .{ .pid = pair.b.pid, .born = pair.b.born + 1 };
    try std.testing.expectEqual(null, try pair.ask(gone, .{ .paths = &.{"src/a.zig"} }));
    try std.testing.expectEqual(null, try pair.ask(pair.a, .{ .paths = &.{"src/a.zig"} }));
}
