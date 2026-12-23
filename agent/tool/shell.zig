//! shell: what the dev loop tools share: their end, command lines, joined output, tails, medians

const std = @import("std");

pub const Ran = struct { ok: bool, out: []const u8 };

/// a tool's end, called by its main alone (kb/design/code.txt tools): error.Help
/// prints `usage`, error.Usage prints it and exits 2, error.Failed (a check whose lines are
/// printed) exits 1; any other error goes on to zig's trace
pub fn end(err: anyerror, usage: []const u8) anyerror!void {
    switch (err) {
        error.Help => std.debug.print("{s}", .{usage}),
        error.Usage => {
            std.debug.print("{s}", .{usage});
            std.process.exit(2);
        },
        error.Failed => std.process.exit(1),
        else => return err,
    }
}

/// --help or -h among the arguments
pub fn asks_help(args: []const []const u8) bool {
    for (args) |arg| if (std.mem.eql(u8, arg, "--help") or std.mem.eql(u8, arg, "-h")) return true;
    return false;
}

/// a command line split on spaces (no quoting: the tools' own command lines need none)
pub fn argv(gpa: std.mem.Allocator, line: []const u8) ![]const []const u8 {
    var words: std.ArrayList([]const u8) = .empty;
    var tokens = std.mem.tokenizeScalar(u8, line, ' ');
    while (tokens.next()) |word| try words.append(gpa, word);
    return words.items;
}

/// runs a command line; out is its stdout then its stderr
pub fn run(io: std.Io, gpa: std.mem.Allocator, line: []const u8) !Ran {
    const result = try std.process.run(gpa, io, .{ .argv = try argv(gpa, line) });
    const ok = result.term == .exited and result.term.exited == 0;
    return .{ .ok = ok, .out = try std.mem.concat(gpa, u8, &.{ result.stdout, result.stderr }) };
}

/// a process's file in /proc ("stat", "comm"), null when the process is gone; streamed, since
/// their size reads as 0 and readFileAlloc takes them for empty
pub fn proc_file(io: std.Io, gpa: std.mem.Allocator, pid: i32, comptime name: []const u8) !?[]u8 {
    const path = try std.fmt.allocPrint(gpa, "/proc/{d}/" ++ name, .{pid});
    const file = std.Io.Dir.openFileAbsolute(io, path, .{}) catch return null;
    defer file.close(io);
    var buffer: [1024]u8 = undefined;
    var reader = file.readerStreaming(io, &buffer);
    return reader.interface.allocRemaining(gpa, .unlimited) catch null;
}

/// the last n lines of a text, without its final newline
pub fn tail(text: []const u8, count: usize) []const u8 {
    const t = std.mem.trimEnd(u8, text, "\n");
    var seen: usize = 0;
    var i = t.len;
    while (i > 0) : (i -= 1) if (t[i - 1] == '\n') {
        seen += 1;
        if (seen == count) return t[i..];
    };
    return t;
}

/// the middle value, sorting values; an even count takes the mean of the two middles (ints
/// rounded half up)
pub fn median(comptime T: type, values: []T) T {
    std.mem.sort(T, values, {}, std.sort.asc(T));
    const mid = values.len / 2;
    if (values.len % 2 == 1) return values[mid];
    return switch (@typeInfo(T)) {
        .float => (values[mid - 1] + values[mid]) / 2,
        else => (values[mid - 1] + values[mid] + 1) / 2,
    };
}

/// a size written WxH, as in 1280x720
pub fn size(comptime T: type, text: []const u8) ![2]T {
    const x = std.mem.indexOfScalar(u8, text, 'x') orelse return error.BadSize;
    return .{
        try std.fmt.parseInt(T, text[0..x], 10),
        try std.fmt.parseInt(T, text[x + 1 ..], 10),
    };
}

/// a png's width and height from its header: the signature, then the IHDR chunk's length and
/// name, then the two sizes
pub fn png_size(bytes: []const u8) ![2]u32 {
    const signature = "\x89PNG\r\n\x1a\n";
    const size_at = 16;
    if (bytes.len < size_at + 8 or !std.mem.startsWith(u8, bytes, signature)) return error.NotPng;
    return .{
        std.mem.readInt(u32, bytes[size_at..][0..4], .big),
        std.mem.readInt(u32, bytes[size_at + 4 ..][0..4], .big),
    };
}

test "png_size reads the header" {
    const head = "\x89PNG\r\n\x1a\n\x00\x00\x00\x0dIHDR\x00\x00\x05\x00\x00\x00\x02\xd0";
    try std.testing.expectEqual([2]u32{ 1280, 720 }, try png_size(head));
    const not_png = "P6\n2 1\n255\n\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b\x0c\x0d";
    try std.testing.expectError(error.NotPng, png_size(not_png));
}

test "proc_file reads a live process, null once it is gone" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const stat = (try proc_file(std.testing.io, gpa, std.os.linux.getpid(), "stat")).?;
    try std.testing.expect(std.mem.indexOfScalar(u8, stat, ')') != null);
    const no_pid = std.math.maxInt(i32);
    try std.testing.expectEqual(null, try proc_file(std.testing.io, gpa, no_pid, "stat"));
}

test "argv splits on runs of spaces" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const words = try argv(arena.allocator(), "zig  build px");
    try std.testing.expectEqual(3, words.len);
    try std.testing.expectEqualStrings("px", words[2]);
}

test "tail keeps the last lines without the final newline" {
    try std.testing.expectEqualStrings("c\nd", tail("a\nb\nc\nd\n", 2));
    try std.testing.expectEqualStrings("a\nb", tail("a\nb", 5));
}

test "median: the middle, or the mean of the two middles" {
    var odd = [_]u32{ 9, 1, 5 };
    try std.testing.expectEqual(5, median(u32, &odd));
    var even = [_]u32{ 1, 3, 4, 10 };
    try std.testing.expectEqual(4, median(u32, &even));
    var floats = [_]f32{ 2, 1, 4, 3 };
    try std.testing.expectEqual(2.5, median(f32, &floats));
}

test "size reads WxH" {
    try std.testing.expectEqual([2]u32{ 1280, 720 }, try size(u32, "1280x720"));
    try std.testing.expectError(error.BadSize, size(u32, "1280"));
}
