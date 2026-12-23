//! session handoff: the start texts sessions leave for the next one, each under a name

const std = @import("std");

const dir_path = "agent/handoff";
// a text once given lies here: no second session reads it, an interrupted start still finds it
const given_path = "agent/scratch/handoff";
/// the text of a session nobody named
pub const unnamed = "main";

pub fn is_name(name: []const u8) bool {
    for (name) |char| switch (char) {
        'a'...'z', '0'...'9', '-' => {},
        else => return false,
    };
    return name.len > 0;
}

/// prints the text of that name and moves it away; false when there is none
pub fn give(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    name: []const u8,
    out: *std.Io.Writer,
) !bool {
    const from = try std.fmt.allocPrint(gpa, dir_path ++ "/{s}.txt", .{name});
    const to = try std.fmt.allocPrint(gpa, given_path ++ "/{s}.txt", .{name});
    // moved first: of two sessions asking at once one gets it
    try root.createDirPath(io, given_path);
    root.rename(from, root, to, io) catch |err| switch (err) {
        error.FileNotFound => return false,
        else => return err,
    };
    const text = try root.readFileAlloc(io, to, gpa, .unlimited);
    try out.print("== handoff {s}, the last session's start text (now {s})\n{s}\n", .{
        name, to, std.mem.trimEnd(u8, text, "\n"),
    });
    return true;
}

/// the names of the texts still waiting
pub fn names(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir) ![]const []const u8 {
    var dir = root.openDir(io, dir_path, .{ .iterate = true }) catch |err| switch (err) {
        error.FileNotFound => return &.{},
        else => return err,
    };
    defer dir.close(io);
    var found: std.ArrayList([]const u8) = .empty;
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| {
        const name = std.mem.cutSuffix(u8, entry.name, ".txt") orelse continue;
        try found.append(gpa, try gpa.dupe(u8, name));
    }
    return found.items;
}

/// a line for each text still waiting: its name and first line
pub fn list(io: std.Io, gpa: std.mem.Allocator, root: std.Io.Dir, out: *std.Io.Writer) !void {
    for (try names(io, gpa, root)) |name| {
        const path = try std.fmt.allocPrint(gpa, dir_path ++ "/{s}.txt", .{name});
        // another session may take it in this moment
        const text = root.readFileAlloc(io, path, gpa, .unlimited) catch continue;
        const line = text[0 .. std.mem.indexOfScalar(u8, text, '\n') orelse text.len];
        try out.print("handoff waiting: {s}: {s}\n", .{ name, line });
    }
}

test "a text is given once by its name and kept, the others wait" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var buf: [512]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try list(io, gpa, tmp.dir, &w);
    try std.testing.expect(!try give(io, gpa, tmp.dir, "bodies", &w));
    try std.testing.expectEqualStrings("", w.buffered());

    try tmp.dir.createDirPath(io, dir_path);
    const bodies = "resume the bodies\nmore\n";
    try tmp.dir.writeFile(io, .{ .sub_path = dir_path ++ "/bodies.txt", .data = bodies });
    try tmp.dir.writeFile(io, .{ .sub_path = dir_path ++ "/main.txt", .data = "rest" });
    try std.testing.expect(try give(io, gpa, tmp.dir, "bodies", &w));
    try std.testing.expect(std.mem.endsWith(u8, w.buffered(), ")\nresume the bodies\nmore\n"));
    try std.testing.expect(!try give(io, gpa, tmp.dir, "bodies", &w));
    const kept = try tmp.dir.readFileAlloc(io, given_path ++ "/bodies.txt", gpa, .unlimited);
    try std.testing.expectEqualStrings(bodies, kept);
    const told = w.end;
    try list(io, gpa, tmp.dir, &w);
    try std.testing.expectEqualStrings("handoff waiting: main: rest\n", w.buffered()[told..]);
}

test "is_name: no path gets through" {
    try std.testing.expect(is_name("cyborg-2"));
    try std.testing.expect(!is_name(""));
    try std.testing.expect(!is_name("../x"));
    try std.testing.expect(!is_name("Bodies"));
}
