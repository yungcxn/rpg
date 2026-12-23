//! what a page's checks found: errors and warnings, each naming its spec file and line

const std = @import("std");

const Report = @This();

gpa: std.mem.Allocator,
spec_path: []const u8,
text: std.ArrayList(u8) = .empty,
errors: u32 = 0,
// lines count on over every file the spec includes; no run: the spec's own
runs: std.ArrayList(Run) = .empty,

/// from the first counted line on they are path's, line its own number there
const Run = struct { first: u32, path: []const u8, line: u32 };

const Place = struct { path: []const u8, line: u32 };

pub fn place(self: Report, line: u32) Place {
    var i = self.runs.items.len;
    while (i > 0) {
        i -= 1;
        const run = self.runs.items[i];
        if (run.first <= line) return .{ .path = run.path, .line = run.line + (line - run.first) };
    }
    return .{ .path = self.spec_path, .line = line };
}

/// a path as the spec writes it: from the folder of the file the line stands in, agent/ from
/// the repo
pub fn path_of(self: Report, line: u32, source: []const u8) ![]const u8 {
    if (std.mem.startsWith(u8, source, "agent/") or std.fs.path.isAbsolute(source)) return source;
    // join keeps a folder's last slash: a prefix of nothing but numbers
    const folder = std.fs.path.dirname(self.place(line).path) orelse "";
    return std.fs.path.join(self.gpa, &.{ folder, source });
}

pub fn fail(self: *Report, line: u32, comptime fmt: []const u8, args: anytype) !void {
    self.errors += 1;
    try self.say(line, fmt, args);
}

pub fn warn(self: *Report, line: u32, comptime fmt: []const u8, args: anytype) !void {
    try self.say(line, "warning: " ++ fmt, args);
}

fn say(self: *Report, line: u32, comptime fmt: []const u8, args: anytype) !void {
    const at = self.place(line);
    try self.text.print(self.gpa, "{s}:{d}: " ++ fmt ++ "\n", .{ at.path, at.line } ++ args);
}

pub fn has(self: Report, part: []const u8) bool {
    return std.mem.indexOf(u8, self.text.items, part) != null;
}
