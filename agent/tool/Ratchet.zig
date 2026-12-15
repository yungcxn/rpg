//! an allow list of hit counts that only go down: layer.zig and style.zig keep their rules on it

const std = @import("std");
const Ratchet = @This();

// "<key> <count>" a line, the key a rule's kind and its file or folder edge
path: []const u8,
// the tool run that lowers the list, named in the message asking for it
command: []const u8,
allowed: std.StringArrayHashMapUnmanaged(Allowed) = .empty,

// key: the allow-list line without its count; text: the file:line: message printed
pub const Hit = struct { key: []const u8, text: []const u8 };

const Allowed = struct { count: usize, line: usize };

// a missing file allows nothing
pub fn load(io: std.Io, arena: std.mem.Allocator, path: []const u8, command: []const u8) !Ratchet {
    var ratchet: Ratchet = .{ .path = path, .command = command };
    const limit: std.Io.Limit = .unlimited;
    const data = std.Io.Dir.cwd().readFileAlloc(io, path, arena, limit) catch |err| switch (err) {
        error.FileNotFound => return ratchet,
        else => return err,
    };
    try ratchet.parse(arena, data);
    return ratchet;
}

fn parse(ratchet: *Ratchet, arena: std.mem.Allocator, data: []const u8) !void {
    var line_number: usize = 0;
    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        line_number += 1;
        const space = std.mem.lastIndexOfScalar(u8, line, ' ') orelse continue;
        const count = try std.fmt.parseInt(usize, line[space + 1 ..], 10);
        try ratchet.allowed.put(arena, line[0..space], .{ .count = count, .line = line_number });
    }
}

// a key over its allowed count prints its hits; one under it asks to lower the list
pub fn check(
    ratchet: *const Ratchet,
    arena: std.mem.Allocator,
    out: *std.Io.Writer,
    hits: []const Hit,
    lower: bool,
) !usize {
    var fails: usize = 0;
    var counted: std.StringArrayHashMapUnmanaged(usize) = .empty;
    for (hits) |hit| {
        const entry = try counted.getOrPut(arena, hit.key);
        entry.value_ptr.* = if (entry.found_existing) entry.value_ptr.* + 1 else 1;
    }

    for (counted.keys(), counted.values()) |key, count| {
        const limit = if (ratchet.allowed.get(key)) |entry| entry.count else 0;
        if (count <= limit) continue;
        for (hits) |hit| if (std.mem.eql(u8, hit.key, key)) try out.print("{s}\n", .{hit.text});
        try out.print("{s}: {s}: {d} hits, {d} allowed (counts only go down; a new one needs " ++
            "the user's OK)\n", .{ ratchet.path, key, count, limit });
        fails += 1;
    }
    if (lower) return fails;
    for (ratchet.allowed.keys(), ratchet.allowed.values()) |key, entry| {
        const count = counted.get(key) orelse 0;
        if (count >= entry.count) continue;
        try out.print("{s}:{d}: {s} is down to {d}: lower it ({s} -- --lower)\n", .{
            ratchet.path, entry.line, key, count, ratchet.command,
        });
        fails += 1;
    }
    return fails;
}

pub fn write_lowered(
    ratchet: *const Ratchet,
    io: std.Io,
    arena: std.mem.Allocator,
    hits: []const Hit,
) !void {
    var text: std.ArrayList(u8) = .empty;
    for (ratchet.allowed.keys(), ratchet.allowed.values()) |key, entry| {
        var count: usize = 0;
        for (hits) |hit| count += @intFromBool(std.mem.eql(u8, hit.key, key));
        const kept = @min(count, entry.count);
        if (kept == 0) continue;
        try text.print(arena, "{s} {d}\n", .{ key, kept });
    }
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = ratchet.path, .data = text.items });
}

test "over the list fails with its hits, under it asks to lower, lower never raises" {
    var state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    var ratchet: Ratchet = .{ .path = "allow.txt", .command = "layer.zig" };
    try ratchet.parse(arena, "name a.zig 2\ngame b.zig 3\n");
    const hits = [_]Hit{
        .{ .key = "name a.zig", .text = "a.zig:1: x" },
        .{ .key = "name a.zig", .text = "a.zig:2: y" },
        .{ .key = "name a.zig", .text = "a.zig:3: z" },
        .{ .key = "game b.zig", .text = "b.zig:1: g" },
    };
    var w: std.Io.Writer.Allocating = .init(arena);
    try std.testing.expectEqual(2, try ratchet.check(arena, &w.writer, &hits, false));
    try std.testing.expect(std.mem.indexOf(u8, w.written(), "a.zig:3: z") != null);
    try std.testing.expect(std.mem.indexOf(u8, w.written(), "down to 1") != null);
    try std.testing.expectEqual(1, try ratchet.check(arena, &w.writer, &hits, true));
}
