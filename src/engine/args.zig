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
        const equals_at = std.mem.indexOfScalar(u8, body, '=');
        const name = body[0 .. equals_at orelse body.len];
        const inline_value: ?[]const u8 = if (equals_at) |at| body[at + 1 ..] else null;
        i = try set_long(T, &out, name, inline_value, argv, i);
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
    inline_value: ?[]const u8,
    argv: []const [:0]const u8,
    i: usize,
) Error!usize {
    const info = @typeInfo(T).@"struct";
    inline for (info.field_names, info.field_types) |field_name, Field| {
        if (std.mem.eql(u8, name, comptime long_name(field_name))) {
            if (Field == bool) {
                if (inline_value != null) return error.UnexpectedValue;
                @field(out, field_name) = true;
                return i;
            }
            if (inline_value) |value| {
                @field(out, field_name) = try parse_value(Field, value);
                return i;
            }
            if (i + 1 >= argv.len) return error.MissingValue;
            @field(out, field_name) = try parse_value(Field, argv[i + 1]);
            return i + 1;
        }
    }
    return error.UnknownOption;
}

fn parse_value(comptime Value: type, text: []const u8) Error!Value {
    return switch (@typeInfo(Value)) {
        .int => std.fmt.parseInt(Value, text, 0) catch error.InvalidValue,
        .float => std.fmt.parseFloat(Value, text) catch error.InvalidValue,
        .@"enum" => std.meta.stringToEnum(Value, text) orelse error.InvalidValue,
        .optional => |optional| try parse_value(optional.child, text),
        .pointer => if (Value == []const u8) text else @compileError("unsupported " ++
            @typeName(Value)),
        else => @compileError("unsupported option type " ++ @typeName(Value)),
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
