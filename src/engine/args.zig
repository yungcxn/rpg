//! unix style command line options parsed into the fields of a struct

const std = @import("std");

pub const Error = error{
    UnknownOption,
    MissingValue,
    InvalidValue,
    UnexpectedValue,
    UnexpectedPositional,
};

// long options for the fields of `T`: `--long-name`, `--long-name=v`, `--long-name v`. bool
// fields are flags, other fields take a value (int, float, enum, []const u8); `_` maps to `-`
pub fn parse(comptime T: type, argv: []const [:0]const u8) Error!T {
    var out: T = .{};
    var i: usize = 0;
    while (i < argv.len) : (i += 1) {
        const arg: []const u8 = argv[i];
        if (!std.mem.startsWith(u8, arg, "--")) return error.UnexpectedPositional;
        const body = arg[2..];
        const eq = std.mem.indexOfScalar(u8, body, '=');
        const name = body[0 .. eq orelse body.len];
        const inline_val: ?[]const u8 = if (eq) |e| body[e + 1 ..] else null;
        i = try set_long(T, &out, name, inline_val, argv, i);
    }
    return out;
}

fn long_name(comptime field: []const u8) []const u8 {
    comptime {
        var buf: [field.len]u8 = field[0..field.len].*;
        std.mem.replaceScalar(u8, &buf, '_', '-');
        const final = buf;
        return &final;
    }
}

fn set_long(
    comptime T: type,
    out: *T,
    name: []const u8,
    inline_val: ?[]const u8,
    argv: []const [:0]const u8,
    i: usize,
) Error!usize {
    const info = @typeInfo(T).@"struct";
    inline for (info.field_names, info.field_types) |fname, FT| {
        if (std.mem.eql(u8, name, comptime long_name(fname))) {
            if (FT == bool) {
                if (inline_val != null) return error.UnexpectedValue;
                @field(out, fname) = true;
                return i;
            }
            if (inline_val) |v| {
                @field(out, fname) = try parse_value(FT, v);
                return i;
            }
            if (i + 1 >= argv.len) return error.MissingValue;
            @field(out, fname) = try parse_value(FT, argv[i + 1]);
            return i + 1;
        }
    }
    return error.UnknownOption;
}

fn parse_value(comptime V: type, s: []const u8) Error!V {
    return switch (@typeInfo(V)) {
        .int => std.fmt.parseInt(V, s, 0) catch error.InvalidValue,
        .float => std.fmt.parseFloat(V, s) catch error.InvalidValue,
        .@"enum" => std.meta.stringToEnum(V, s) orelse error.InvalidValue,
        .optional => |o| try parse_value(o.child, s),
        .pointer => if (V == []const u8) s else @compileError("unsupported " ++ @typeName(V)),
        else => @compileError("unsupported option type " ++ @typeName(V)),
    };
}

const Test = struct {
    intscale: bool = false,
    frame_cap: u32 = 60,
    mode: enum { a, b } = .a,
    name: []const u8 = "",
};

test "flags and the three value forms" {
    const t = std.testing;
    const a = try parse(Test, &.{ "--intscale", "--frame-cap=30", "--mode", "b", "--name=x" });
    try t.expect(a.intscale and a.frame_cap == 30 and a.mode == .b);
    try t.expectEqualStrings("x", a.name);
    const b = try parse(Test, &.{ "--frame-cap", "0x10" });
    try t.expect(!b.intscale and b.frame_cap == 16);
    const d = try parse(Test, &.{});
    try t.expect(!d.intscale and d.frame_cap == 60);
}

test "errors" {
    const t = std.testing;
    try t.expectError(error.UnknownOption, parse(Test, &.{"--nope"}));
    try t.expectError(error.UnexpectedPositional, parse(Test, &.{"-x"}));
    try t.expectError(error.MissingValue, parse(Test, &.{"--frame-cap"}));
    try t.expectError(error.InvalidValue, parse(Test, &.{"--frame-cap=abc"}));
    try t.expectError(error.InvalidValue, parse(Test, &.{"--mode=c"}));
    try t.expectError(error.UnexpectedValue, parse(Test, &.{"--intscale=1"}));
    try t.expectError(error.UnexpectedPositional, parse(Test, &.{"file"}));
}
