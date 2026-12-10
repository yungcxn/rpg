//! unix style command line options parsed into the fields of a struct

const std = @import("std");

pub const Error = error{
    UnknownOption,
    MissingValue,
    InvalidValue,
    UnexpectedValue,
    UnexpectedPositional,
};

// unix style options for the fields of `T`: `--long-name`, `--long-name=v`, `--long-name v`,
// `-s`, `-abc`, `-sv`, `-s v`, `--` stops parsing. bool fields are flags, other fields take
// a value (int, float, enum, []const u8). field `_` maps to `-`. short names come from an
// optional `pub const short = .{ .field = 'c' }` decl in `T`.
pub fn parse(comptime T: type, argv: []const [:0]const u8) Error!T {
    var out: T = .{};
    var i: usize = 0;
    while (i < argv.len) : (i += 1) {
        const arg: []const u8 = argv[i];
        if (std.mem.eql(u8, arg, "--")) {
            if (i + 1 < argv.len) return error.UnexpectedPositional;
            break;
        }
        if (std.mem.startsWith(u8, arg, "--")) {
            const body = arg[2..];
            const eq = std.mem.indexOfScalar(u8, body, '=');
            const name = body[0 .. eq orelse body.len];
            const inline_val: ?[]const u8 = if (eq) |e| body[e + 1 ..] else null;
            i = try set_long(T, &out, name, inline_val, argv, i);
        } else if (arg.len > 1 and arg[0] == '-') {
            i = try set_shorts(T, &out, arg[1..], argv, i);
        } else return error.UnexpectedPositional;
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

// FIXME: short options (short_of, set_shorts, -abc, -sv, the short decl: ~40 lines and their
// test lines) have no user: main.zig, the only caller, declares no short. Cut them; and `--`
// accepts nothing after it, so it can go too
fn short_of(comptime T: type, comptime field: []const u8) ?u8 {
    if (!@hasDecl(T, "short") or !@hasField(@TypeOf(T.short), field)) return null;
    return @field(T.short, field);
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

fn set_shorts(
    comptime T: type,
    out: *T,
    chars: []const u8,
    argv: []const [:0]const u8,
    i: usize,
) Error!usize {
    var k: usize = 0;
    outer: while (k < chars.len) : (k += 1) {
        const info = @typeInfo(T).@"struct";
        inline for (info.field_names, info.field_types) |fname, FT| {
            if (comptime short_of(T, fname)) |s| if (chars[k] == s) {
                if (FT == bool) {
                    @field(out, fname) = true;
                    continue :outer;
                }
                if (k + 1 < chars.len) {
                    @field(out, fname) = try parse_value(FT, chars[k + 1 ..]);
                    return i;
                }
                if (i + 1 >= argv.len) return error.MissingValue;
                @field(out, fname) = try parse_value(FT, argv[i + 1]);
                return i + 1;
            };
        }
        return error.UnknownOption;
    }
    return i;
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
    verbose: bool = false,
    pub const short = .{ .intscale = 'i', .verbose = 'v', .frame_cap = 'f' };
};

test "long, short, combined and value forms" {
    const t = std.testing;
    const a = try parse(Test, &.{ "--intscale", "--frame-cap=30", "--mode", "b", "--name=x" });
    try t.expect(a.intscale and a.frame_cap == 30 and a.mode == .b);
    try t.expectEqualStrings("x", a.name);
    const b = try parse(Test, &.{ "-iv", "-f", "0x10" });
    try t.expect(b.intscale and b.verbose and b.frame_cap == 16);
    const c = try parse(Test, &.{ "-vf7", "--" });
    try t.expect(c.verbose and c.frame_cap == 7 and !c.intscale);
    const d = try parse(Test, &.{});
    try t.expect(!d.intscale and d.frame_cap == 60);
}

test "errors" {
    const t = std.testing;
    try t.expectError(error.UnknownOption, parse(Test, &.{"--nope"}));
    try t.expectError(error.UnknownOption, parse(Test, &.{"-x"}));
    try t.expectError(error.MissingValue, parse(Test, &.{"--frame-cap"}));
    try t.expectError(error.InvalidValue, parse(Test, &.{"--frame-cap=abc"}));
    try t.expectError(error.InvalidValue, parse(Test, &.{"--mode=c"}));
    try t.expectError(error.UnexpectedValue, parse(Test, &.{"--intscale=1"}));
    try t.expectError(error.UnexpectedPositional, parse(Test, &.{"file"}));
    try t.expectError(error.UnexpectedPositional, parse(Test, &.{ "--", "file" }));
}
