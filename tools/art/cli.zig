//! command line helpers of the art and agent tools: fail, number and flag parsing

const std = @import("std");

pub fn fail(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print(fmt ++ "\n", args);
    std.process.exit(2);
}

pub fn number(comptime T: type, s: []const u8) !T {
    return std.fmt.parseInt(T, s, 10) catch {
        std.debug.print("not a number: {s}\n", .{s});
        return error.Usage;
    };
}

pub fn float(comptime T: type, s: []const u8) !T {
    return std.fmt.parseFloat(T, s) catch {
        std.debug.print("not a number: {s}\n", .{s});
        return error.Usage;
    };
}

pub fn choice(comptime E: type, s: []const u8) !E {
    return std.meta.stringToEnum(E, s) orelse {
        std.debug.print("not one of {s}: {s}\n", .{ @typeName(E), s });
        return error.Usage;
    };
}

pub fn usage(out: *std.Io.Writer, text: []const u8) !void {
    try out.writeAll(text);
    return error.Usage;
}

pub fn flag_value(args: []const []const u8, i: *usize) ![]const u8 {
    if (i.* + 1 >= args.len) return error.MissingValue;
    i.* += 1;
    return args[i.*];
}

// FIXME: five tests for five one line wrappers of std (parseInt, parseFloat, stringToEnum, a
// write, an index step): they test std and trivia; keep at most one for the error mapping
test "number parses or says usage" {
    try std.testing.expectEqual(@as(u8, 42), try number(u8, "42"));
    try std.testing.expectError(error.Usage, number(u8, "x"));
    try std.testing.expectError(error.Usage, number(u8, "300"));
}

test "float parses or says usage" {
    try std.testing.expectEqual(@as(f64, 0.5), try float(f64, "0.5"));
    try std.testing.expectError(error.Usage, float(f64, "half"));
}

test "choice names an enum value" {
    const Side = enum { left, right };
    try std.testing.expectEqual(Side.right, try choice(Side, "right"));
    try std.testing.expectError(error.Usage, choice(Side, "up"));
}

test "usage writes the text and fails" {
    var buf: [16]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try std.testing.expectError(error.Usage, usage(&w, "use it\n"));
    try std.testing.expectEqualStrings("use it\n", w.buffered());
}

test "flag_value takes the word after the flag" {
    const args = [_][]const u8{ "--par", "3", "--opus" };
    var i: usize = 0;
    try std.testing.expectEqualStrings("3", try flag_value(&args, &i));
    try std.testing.expectEqual(@as(usize, 1), i);
    i = 2;
    try std.testing.expectError(error.MissingValue, flag_value(&args, &i));
}
