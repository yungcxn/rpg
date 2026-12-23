//! the agent's json files (open, debt, budgets): load, the pretty print they keep, time stamps

const std = @import("std");

/// the local time stamp "YYYY-MM-DD HH:MM" (std has no time zones: the date tool knows)
pub fn now(io: std.Io, gpa: std.mem.Allocator) ![]const u8 {
    const result = try std.process.run(gpa, io, .{ .argv = &.{ "date", "+%Y-%m-%d %H:%M" } });
    return std.mem.trimEnd(u8, result.stdout, "\n");
}

/// waits for this name's turn among all sessions; closing the file, or the process's end, passes
/// it on. held around a read, change and write of a file more than one session writes
pub fn lock(io: std.Io, root: std.Io.Dir, comptime name: []const u8) !std.Io.File {
    const folder = "agent/scratch/lock";
    try root.createDirPath(io, folder);
    return root.createFile(io, folder ++ "/" ++ name, .{ .truncate = false, .lock = .exclusive });
}

pub fn load(
    comptime T: type,
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    path: []const u8,
) !T {
    const text = try root.readFileAlloc(io, path, gpa, .unlimited);
    return std.json.parseFromSliceLeaky(T, gpa, text, .{});
}

/// pretty json, one field a line, null fields left out, a final newline
pub fn render(gpa: std.mem.Allocator, value: anytype) ![]u8 {
    const body = try std.json.Stringify.valueAlloc(gpa, value, .{
        .whitespace = .indent_2,
        .emit_null_optional_fields = false,
    });
    return std.mem.concat(gpa, u8, &.{ body, "\n" });
}
