//! the agent's json files (open, debt, budgets): load, the pretty print they keep, time stamps

const std = @import("std");

/// the local time stamp "YYYY-MM-DD HH:MM" (std has no time zones: the date tool knows)
pub fn now(io: std.Io, gpa: std.mem.Allocator) ![]const u8 {
    const result = try std.process.run(gpa, io, .{ .argv = &.{ "date", "+%Y-%m-%d %H:%M" } });
    return std.mem.trimEnd(u8, result.stdout, "\n");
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
