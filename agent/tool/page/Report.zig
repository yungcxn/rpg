//! what a page's checks found: errors and warnings, each naming its spec line

const std = @import("std");

const Report = @This();

gpa: std.mem.Allocator,
spec_path: []const u8,
text: std.ArrayList(u8) = .empty,
errors: u32 = 0,

pub fn fail(self: *Report, line: u32, comptime fmt: []const u8, args: anytype) !void {
    self.errors += 1;
    try self.text.print(self.gpa, "{s}:{d}: " ++ fmt ++ "\n", .{ self.spec_path, line } ++ args);
}

pub fn warn(self: *Report, line: u32, comptime fmt: []const u8, args: anytype) !void {
    const prefix = "{s}:{d}: warning: ";
    try self.text.print(self.gpa, prefix ++ fmt ++ "\n", .{ self.spec_path, line } ++ args);
}

pub fn has(self: Report, part: []const u8) bool {
    return std.mem.indexOf(u8, self.text.items, part) != null;
}
