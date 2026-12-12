//! a state in ram by comptime reflection: fields tagged by name and type, a load matches by name

const std = @import("std");

pub const Error = std.Io.Writer.Error || std.Io.Reader.Error || error{NotADump};

const magic = "dmp1".*;
const record_sig = fnv("record");

/// a load's changes against the type it fills: fields the dump lacks keep the value they had
pub const Report = struct {
    added: u16 = 0,
    gone: u16 = 0,
    retyped: u16 = 0,

    pub fn same(r: Report) bool {
        return r.added == 0 and r.gone == 0 and r.retyped == 0;
    }
};

/// the bytes a dump of `Root` takes at most (a struct whose fields point at the parts)
pub fn size(comptime Root: type) usize {
    comptime check_root(Root);
    var total: usize = magic.len;
    inline for (@typeInfo(Root).@"struct".field_types) |P| total += record_size(Child(P));
    return total;
}

/// writes each part `root` points at, under the root's field names
pub fn write(w: *std.Io.Writer, root: anytype) Error!void {
    const Root = @TypeOf(root);
    comptime check_root(Root);
    try w.writeAll(&magic);
    inline for (@typeInfo(Root).@"struct".field_names) |name| {
        try write_record(w, @field(root, name).*);
    }
}

/// fills each part `root` points at from a dump of the same root shape
pub fn read(bytes: []const u8, root: anytype) Error!Report {
    const Root = @TypeOf(root);
    comptime check_root(Root);
    var r: std.Io.Reader = .fixed(bytes);
    if (!std.mem.eql(u8, try r.take(magic.len), &magic)) return error.NotADump;
    var report: Report = .{};
    inline for (@typeInfo(Root).@"struct".field_names) |name| {
        try read_record(&r, @field(root, name), name, &report);
    }
    return report;
}

fn check_root(comptime Root: type) void {
    for (@typeInfo(Root).@"struct".field_names, @typeInfo(Root).@"struct".field_types) |n, P| {
        const info = @typeInfo(P);
        if (info != .pointer or info.pointer.size != .one or !is_record(info.pointer.child)) {
            @compileError("dump root ." ++ n ++ " must point at a struct");
        }
        check(info.pointer.child, n);
    }
}

fn Child(comptime P: type) type {
    return @typeInfo(P).pointer.child;
}

// walked field by field; every other value is a leaf, copied whole under its signature
fn is_record(comptime T: type) bool {
    const info = @typeInfo(T);
    return info == .@"struct" and info.@"struct".layout == .auto and !info.@"struct".is_tuple;
}

fn skipped(comptime T: type, comptime name: []const u8) bool {
    return @hasDecl(T, "dump_skip") and @hasField(@TypeOf(T.dump_skip), name);
}

fn fields(comptime T: type) []const [:0]const u8 {
    comptime var out: []const [:0]const u8 = &.{};
    inline for (@typeInfo(T).@"struct".field_names) |n| {
        if (comptime !skipped(T, n)) out = out ++ [_][:0]const u8{n};
    }
    return out;
}

// the build fails on a value no plain copy fits, naming its path; dump_skip names the
// fields left out, each with its reason, and only fields that exist
fn check(comptime T: type, comptime path: []const u8) void {
    @setEvalBranchQuota(1_000_000);
    if (is_record(T)) {
        if (@hasDecl(T, "dump_skip")) {
            const skips = @typeInfo(@TypeOf(T.dump_skip)).@"struct".field_names;
            for (skips) |n| {
                if (!@hasField(T, n)) @compileError(path ++ ".dump_skip names no field " ++ n);
                const reason = @field(T.dump_skip, n);
                if (reason.len == 0) @compileError(path ++ ".dump_skip." ++ n ++ " needs a reason");
            }
        }
        for (fields(T)) |n| check(@FieldType(T, n), path ++ "." ++ n);
        return;
    }
    switch (@typeInfo(T)) {
        .int, .float, .bool, .void, .@"enum" => {},
        .array => |a| check(a.child, path ++ "[]"),
        .vector => |v| check(v.child, path ++ "[]"),
        .optional => |o| check(o.child, path ++ "?"),
        .@"struct" => |s| for (s.field_names, s.field_types) |n, F| check(F, path ++ "." ++ n),
        .@"union" => |u| {
            if (u.tag_type == null) @compileError(path ++ ": an untagged union no value dump " ++
                "reads; a tagged union, or dump_skip with the reason");
            for (u.field_names, u.field_types) |n, F| check(F, path ++ "|" ++ n);
        },
        else => @compileError(path ++ ": a " ++ @tagName(@typeInfo(T)) ++ " (" ++ @typeName(T) ++
            ") no value dump fits; a handle in the code, or dump_skip with the reason"),
    }
}

fn record_size(comptime T: type) comptime_int {
    comptime var total = 2;
    inline for (comptime fields(T)) |n| total += 1 + n.len + 8 + 4 + payload_size(@FieldType(T, n));
    return total;
}

fn payload_size(comptime F: type) comptime_int {
    return if (is_record(F)) record_size(F) else @sizeOf(F);
}

fn sig_of(comptime F: type) u64 {
    return comptime if (is_record(F)) record_sig else fnv(signature(F));
}

fn write_record(w: *std.Io.Writer, value: anytype) Error!void {
    const T = @TypeOf(value);
    const names = comptime fields(T);
    try w.writeInt(u16, names.len, .little);
    inline for (names) |n| {
        const F = @FieldType(T, n);
        try w.writeByte(n.len);
        try w.writeAll(n);
        try w.writeInt(u64, sig_of(F), .little);
        try w.writeInt(u32, payload_size(F), .little);
        if (comptime is_record(F)) {
            try write_record(w, @field(value, n));
        } else try w.writeAll(std.mem.asBytes(&@field(value, n)));
    }
}

fn read_record(
    r: *std.Io.Reader,
    into: anytype,
    comptime path: []const u8,
    report: *Report,
) Error!void {
    const T = Child(@TypeOf(into));
    const names = comptime fields(T);
    var seen: std.StaticBitSet(names.len) = .empty;
    const count = try r.takeInt(u16, .little);
    for (0..count) |_| {
        const name = try r.take(try r.takeByte());
        const sig = try r.takeInt(u64, .little);
        const payload = try r.take(try r.takeInt(u32, .little));
        const at = inline for (names, 0..) |n, i| {
            if (std.mem.eql(u8, name, n)) break @as(usize, i);
        } else {
            std.log.info("dump: {s}.{s} gone, dropped", .{ path, name });
            report.gone += 1;
            continue;
        };
        seen.set(at);
        inline for (names, 0..) |n, i| if (i == at) {
            const F = @FieldType(T, n);
            const record = comptime is_record(F);
            if (sig != sig_of(F) or (!record and payload.len != @sizeOf(F))) {
                std.log.info("dump: {s}.{s} retyped, kept as it was", .{ path, n });
                report.retyped += 1;
            } else if (record) {
                var inner: std.Io.Reader = .fixed(payload);
                try read_record(&inner, &@field(into, n), path ++ "." ++ n, report);
            } else @memcpy(std.mem.asBytes(&@field(into, n)), payload);
        };
    }
    inline for (names, 0..) |n, i| if (!seen.isSet(i)) {
        std.log.info("dump: {s}.{s} new, kept as it was", .{ path, n });
        report.added += 1;
    };
}

// the type's shape as text: a changed width, order, enum tag or nested field changes it
fn signature(comptime T: type) []const u8 {
    @setEvalBranchQuota(1_000_000);
    return switch (@typeInfo(T)) {
        .int, .float, .bool, .void => @typeName(T),
        .@"enum" => |e| blk: {
            var out: []const u8 = "enum(" ++ @typeName(e.tag_type) ++ "){";
            for (e.field_names, e.field_values) |n, v| {
                out = out ++ n ++ std.fmt.comptimePrint("={d},", .{v});
            }
            break :blk out ++ "}";
        },
        .array => |a| std.fmt.comptimePrint("[{d}]", .{a.len}) ++ signature(a.child),
        .vector => |v| std.fmt.comptimePrint("@Vector({d})", .{v.len}) ++ signature(v.child),
        .optional => |o| "?" ++ signature(o.child),
        .@"struct" => |s| blk: {
            var out: []const u8 = @tagName(s.layout) ++ " struct{";
            for (s.field_names, s.field_types) |n, F| out = out ++ n ++ ":" ++ signature(F) ++ ",";
            break :blk out ++ "}";
        },
        .@"union" => |u| blk: {
            var out: []const u8 = "union(" ++ signature(u.tag_type.?) ++ "){";
            for (u.field_names, u.field_types) |n, F| out = out ++ n ++ ":" ++ signature(F) ++ ",";
            break :blk out ++ "}";
        },
        else => unreachable,
    };
}

fn fnv(comptime text: []const u8) u64 {
    @setEvalBranchQuota(100 * text.len + 1000);
    var h: u64 = 0xcbf29ce484222325;
    for (text) |c| h = (h ^ c) *% 0x100000001b3;
    return h;
}

const Inner = struct { hp: u8 = 3, at: @Vector(2, f32) = .{ 1, 2 } };
const Old = struct {
    inner: Inner = .{},
    kept: u32 = 7,
    gone: u16 = 9,
    turned: u8 = 1,
    kind: enum { a, b } = .b,
    maybe: ?[2]u8 = .{ 4, 5 },
    cache: u8 = 99,

    pub const dump_skip = .{ .cache = "rebuilt each tick" };
};
const New = struct {
    kind: enum { a, b, c } = .a,
    inner: struct { at: @Vector(2, f32) = .{ 0, 0 }, hp: u8 = 0, mana: u8 = 50 } = .{},
    kept: u32 = 0,
    turned: u16 = 2,
    added: bool = true,
    maybe: ?[2]u8 = null,
};

test "round trip: every field back, the skipped one untouched" {
    const t = std.testing;
    var old: Old = .{ .kept = 70, .inner = .{ .hp = 1, .at = .{ 5, 6 } }, .cache = 1 };
    var buf: [size(struct { a: *Old })]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try write(&w, .{ .a = &old });
    var back: Old = .{ .cache = 42 };
    const report = try read(w.buffered(), .{ .a = &back });
    try t.expect(report.same());
    try t.expectEqual(@as(u8, 42), back.cache);
    back.cache = old.cache;
    try t.expect(std.meta.eql(old, back));
    try t.expectEqual(buf.len, w.buffered().len);
}

test "a struct edit: fields matched by name in any order, new kept, gone and retyped counted" {
    const t = std.testing;
    var old: Old = .{ .inner = .{ .hp = 1, .at = .{ 5, 6 } }, .kept = 70 };
    var buf: [size(struct { a: *Old })]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try write(&w, .{ .a = &old });
    var now: New = .{};
    const report = try read(w.buffered(), .{ .a = &now });
    try t.expectEqual(Report{ .added = 2, .gone = 1, .retyped = 2 }, report);
    try t.expectEqual(@as(u32, 70), now.kept);
    try t.expectEqual(@as(u8, 1), now.inner.hp);
    try t.expectEqual(@Vector(2, f32){ 5, 6 }, now.inner.at);
    try t.expectEqual(@as(u8, 50), now.inner.mana);
    try t.expectEqual(@as(u16, 2), now.turned);
    try t.expect(now.kind == .a and now.added);
    try t.expectEqual(@as(?[2]u8, .{ 4, 5 }), now.maybe);
}

test "not a dump, or cut short: an error, never a partial fill passed as whole" {
    const t = std.testing;
    var old: Old = .{};
    try t.expectError(error.NotADump, read("nope", .{ .a = &old }));
    var buf: [size(struct { a: *Old })]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try write(&w, .{ .a = &old });
    try t.expectError(error.EndOfStream, read(w.buffered()[0 .. buf.len - 3], .{ .a = &old }));
}
