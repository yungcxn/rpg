//! command line helpers of the art and agent tools: fail, number and flag parsing

const std = @import("std");

pub fn fail(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print(fmt ++ "\n", args);
    std.process.exit(2);
}

pub fn number(comptime T: type, text: []const u8) !T {
    return std.fmt.parseInt(T, text, 10) catch {
        std.debug.print("not a number: {s}\n", .{text});
        return error.Usage;
    };
}

pub fn float(comptime T: type, text: []const u8) !T {
    return std.fmt.parseFloat(T, text) catch {
        std.debug.print("not a number: {s}\n", .{text});
        return error.Usage;
    };
}

pub fn choice(comptime E: type, text: []const u8) !E {
    return std.meta.stringToEnum(E, text) orelse {
        std.debug.print("not one of {s}: {s}\n", .{ @typeName(E), text });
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

test "a bad number, float or choice says usage" {
    try std.testing.expectError(error.Usage, number(u8, "300"));
    try std.testing.expectError(error.Usage, float(f64, "half"));
    try std.testing.expectError(error.Usage, choice(enum { left, right }, "up"));
}
