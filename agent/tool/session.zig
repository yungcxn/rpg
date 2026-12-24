//! session: sessions side by side: who works where, claims, handoffs by name

const std = @import("std");
const shell = @import("shell.zig");
const store = @import("store.zig");
const work = @import("work.zig");
const handoff = @import("session/handoff.zig");
const hold = @import("session/hold.zig");

const usage =
    \\usage: zig run agent/tool/session.zig -- list | resume [<name>] | take <id> [<path>..]
    \\         | drop | alone
    \\  list:   this session, the others at work in this checkout, the handoffs waiting
    \\  resume: names this session and prints the handoff of that name (agent/handoff/<name>.txt,
    \\          main when none is given), moved to agent/scratch/handoff/
    \\  take:   claims a job (a sub's id: its job) and every path its work must reach, before the
    \\          first edit; claims of the job before go. refused (exit 1, nothing claimed) when
    \\          another session has the job, a path, or, for any path of the game's code, tests,
    \\          tool/ or assets/, the one code seat: then the two jobs do not run side by side
    \\  drop:   gives the job and the claims back, the name stays
    \\  alone:  exit 1 while another session works here
    \\  an edit claims its file by itself; the hook refuses one where another session works. A
    \\  session ends with its process, its claims with it
    \\
;

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    if (args.len < 2) return error.Usage;
    var buf: [4096]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    const out = &stdout.interface;
    defer out.flush() catch {};
    const root = std.Io.Dir.cwd();
    const id = try hold.current(io, arena);
    const cmd = args[1];

    if (std.mem.eql(u8, cmd, "list")) return list(io, arena, root, id, out);
    if (std.mem.eql(u8, cmd, "alone")) {
        const others = try hold.others(io, arena, root, id);
        for (others) |other| try hold.print(other, out);
        return if (others.len > 0) error.Failed;
    }
    const me = id orelse {
        std.debug.print("session {s}: no claude process above this one\n", .{cmd});
        return error.Failed;
    };
    if (std.mem.eql(u8, cmd, "drop") and args.len == 2) return hold.drop(io, arena, root, me);
    if (std.mem.eql(u8, cmd, "resume") and args.len <= 3) {
        const name = if (args.len == 3) args[2] else handoff.unnamed;
        return resume_named(io, arena, root, me, name, out);
    }
    if (std.mem.eql(u8, cmd, "take") and args.len >= 3)
        return take(io, arena, root, me, args[2], args[3..], out);
    return error.Usage;
}

fn list(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    id: ?hold.Id,
    out: *std.Io.Writer,
) !void {
    if (id) |me| {
        try out.writeAll("this session: ");
        try hold.print(try hold.state_of(io, gpa, root, me), out);
    }
    for (try hold.others(io, gpa, root, id)) |other| {
        try out.writeAll("also at work: ");
        try hold.print(other, out);
    }
    try handoff.list(io, gpa, root, out);
}

fn resume_named(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    me: hold.Id,
    name: []const u8,
    out: *std.Io.Writer,
) !void {
    if (!handoff.is_name(name)) {
        std.debug.print("session resume: a name is a-z, 0-9 and - only\n", .{});
        return error.Failed;
    }
    if (try hold.claim(io, gpa, root, me, .{ .name = name })) |refusal| return refuse(refusal, out);
    if (try handoff.give(io, gpa, root, name, out)) return;
    try out.print("no handoff {s} waits; this session has the name now\n", .{name});
    try handoff.list(io, gpa, root, out);
}

fn take(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    me: hold.Id,
    id: []const u8,
    args: []const []const u8,
    out: *std.Io.Writer,
) !void {
    const open = try store.load(work.Open, io, gpa, root, work.open_path);
    const place = work.find(open.jobs, id) orelse {
        std.debug.print("session take: no open job or sub has the id {s}\n", .{id});
        return error.Failed;
    };
    const paths = try gpa.alloc([]const u8, args.len);
    for (args, paths) |arg, *path| path.* = try as_area(io, gpa, root, arg);
    const want: hold.Want = .{ .job = open.jobs[place.job].id, .paths = paths };
    if (try hold.claim(io, gpa, root, me, want)) |refusal| return refuse(refusal, out);
    try hold.print(try hold.state_of(io, gpa, root, me), out);
}

/// a folder ends in / however it was typed; a new path without an extension is a folder to be
fn as_area(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    path: []const u8,
) ![]const u8 {
    if (std.mem.endsWith(u8, path, "/")) return path;
    const is_folder = if (root.statFile(io, path, .{})) |stat|
        stat.kind == .directory
    else |_|
        std.fs.path.extension(path).len == 0;
    return if (is_folder) std.mem.concat(gpa, u8, &.{ path, "/" }) else path;
}

fn refuse(refusal: hold.Refusal, out: *std.Io.Writer) !void {
    try out.print("refused, nothing claimed: {s} belongs to ", .{refusal.what});
    try hold.print(refusal.holder, out);
    try out.writeAll("take a job apart from it, or tell the user the two do not run in parallel\n");
    return error.Failed;
}

test "as_area: a folder, there or to be, gets its slash, a file stays" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try tmp.dir.createDirPath(io, "src");
    try std.testing.expectEqualStrings("src/", try as_area(io, gpa, tmp.dir, "src"));
    try std.testing.expectEqualStrings("src/", try as_area(io, gpa, tmp.dir, "src/"));
    try std.testing.expectEqualStrings("art/new/", try as_area(io, gpa, tmp.dir, "art/new"));
    try std.testing.expectEqualStrings("new.txt", try as_area(io, gpa, tmp.dir, "new.txt"));
}

test {
    std.testing.refAllDecls(@This());
}
