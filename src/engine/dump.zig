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

    pub fn same(self: Report) bool {
        return self.added == 0 and self.gone == 0 and self.retyped == 0;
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
pub fn write(writer: *std.Io.Writer, root: anytype) Error!void {
    const Root = @TypeOf(root);
    comptime check_root(Root);
    try writer.writeAll(&magic);
    inline for (@typeInfo(Root).@"struct".field_names) |name| {
        try write_record(writer, @field(root, name).*);
    }
}

/// fills each part `root` points at from a dump of the same root shape
pub fn read(bytes: []const u8, root: anytype) Error!Report {
    const Root = @TypeOf(root);
    comptime check_root(Root);
    var reader: std.Io.Reader = .fixed(bytes);
    if (!std.mem.eql(u8, try reader.take(magic.len), &magic)) return error.NotADump;

    var report: Report = .{};
    inline for (@typeInfo(Root).@"struct".field_names) |name| {
        try read_record(&reader, @field(root, name), name, &report);
    }
    return report;
}

fn check_root(comptime Root: type) void {
    const root = @typeInfo(Root).@"struct";
    for (root.field_names, root.field_types) |name, Part| {
        const info = @typeInfo(Part);
        const points_at_record = info == .pointer and info.pointer.size == .one and
            is_record(info.pointer.child);
        if (!points_at_record) @compileError("dump root ." ++ name ++ " must point at a struct");
        check(info.pointer.child, name);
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
    inline for (@typeInfo(T).@"struct".field_names) |name| {
        if (comptime !skipped(T, name)) out = out ++ [_][:0]const u8{name};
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
            for (skips) |name| {
                if (!@hasField(T, name)) {
                    @compileError(path ++ ".dump_skip names no field " ++ name);
                }
                const reason = @field(T.dump_skip, name);
                if (reason.len == 0) {
                    @compileError(path ++ ".dump_skip." ++ name ++ " needs a reason");
                }
            }
        }

        for (fields(T)) |name| check(@FieldType(T, name), path ++ "." ++ name);
        return;
    }

    switch (@typeInfo(T)) {
        .int, .float, .bool, .void, .@"enum" => {},
        .array => |array| check(array.child, path ++ "[]"),
        .vector => |vector| check(vector.child, path ++ "[]"),
        .optional => |optional| check(optional.child, path ++ "?"),
        .@"struct" => |info| for (info.field_names, info.field_types) |name, Field| {
            check(Field, path ++ "." ++ name);
        },
        .@"union" => |info| {
            if (info.tag_type == null) @compileError(path ++ ": an untagged union no value " ++
                "dump reads; a tagged union, or dump_skip with the reason");
            for (info.field_names, info.field_types) |name, Field| {
                check(Field, path ++ "|" ++ name);
            }
        },
        else => @compileError(path ++ ": a " ++ @tagName(@typeInfo(T)) ++ " (" ++ @typeName(T) ++
            ") no value dump fits; a handle in the code, or dump_skip with the reason"),
    }
}

fn record_size(comptime T: type) comptime_int {
    comptime var total = 2;
    inline for (comptime fields(T)) |name| {
        total += 1 + name.len + 8 + 4 + payload_size(@FieldType(T, name));
    }
    return total;
}

fn payload_size(comptime F: type) comptime_int {
    return if (is_record(F)) record_size(F) else @sizeOf(F);
}

fn sig_of(comptime F: type) u64 {
    return comptime if (is_record(F)) record_sig else fnv(signature(F));
}

fn write_record(writer: *std.Io.Writer, value: anytype) Error!void {
    const T = @TypeOf(value);
    const names = comptime fields(T);
    try writer.writeInt(u16, names.len, .little);
    inline for (names) |name| {
        const F = @FieldType(T, name);
        try writer.writeByte(name.len);
        try writer.writeAll(name);
        try writer.writeInt(u64, sig_of(F), .little);
        try writer.writeInt(u32, payload_size(F), .little);
        if (comptime is_record(F)) {
            try write_record(writer, @field(value, name));
        } else try writer.writeAll(std.mem.asBytes(&@field(value, name)));
    }
}

fn read_record(
    reader: *std.Io.Reader,
    into: anytype,
    comptime path: []const u8,
    report: *Report,
) Error!void {
    const T = Child(@TypeOf(into));
    const names = comptime fields(T);
    var seen: std.StaticBitSet(names.len) = .empty;
    const count = try reader.takeInt(u16, .little);
    for (0..count) |_| {
        const name = try reader.take(try reader.takeByte());
        const sig = try reader.takeInt(u64, .little);
        const payload = try reader.take(try reader.takeInt(u32, .little));
        const index = inline for (names, 0..) |field_name, i| {
            if (std.mem.eql(u8, name, field_name)) break @as(usize, i);
        } else {
            // FIXME perf: the three std.log.info calls in read_record get their own log.scoped.info
            //   and Writer.print instance per comptime field and llvm inlines each:
            //   dump.read_record and write_record are 662973 of 947298 instructions of the release
            //   lib (70 %, measured 2026-12-18); 1068 of the 1183 __tls_get_addr sites come from
            //   these log calls (Io cancel protection); the debug lib holds 1077 log.scoped.info
            //   and 1270 Writer.print instances; write_record also takes whole records by value (up
            //   to 43872 B copied per dump)
            //   fix: one runtime helper `fn note(comptime what: []const u8, path: []const u8, name:
            //   []const u8) void` with the three messages (3 instances in all;
            //   probe/micro-binary/logprobe: 1947 -> 23 instructions for 4 fields); write_record
            //   takes `*const T`
            //   gain: ~550k fewer instructions in the lib: measure the release fast edit to run
            //   time (kb/perf.txt ~21 s an edit, llvm) and `size librpg.so`; a smaller debug
            //   library also shortens the reload copy (Reload.zig FIXME); no frame changes
            std.log.info("dump: {s}.{s} gone, dropped", .{ path, name });
            report.gone += 1;
            continue;
        };

        seen.set(index);
        inline for (names, 0..) |field_name, i| if (i == index) {
            const F = @FieldType(T, field_name);
            const record = comptime is_record(F);
            const retyped = sig != sig_of(F) or (!record and payload.len != @sizeOf(F));
            if (retyped) {
                std.log.info("dump: {s}.{s} retyped, kept as it was", .{ path, field_name });
                report.retyped += 1;
            } else if (record) {
                var inner: std.Io.Reader = .fixed(payload);
                const inner_path = path ++ "." ++ field_name;
                try read_record(&inner, &@field(into, field_name), inner_path, report);
            } else @memcpy(std.mem.asBytes(&@field(into, field_name)), payload);
        };
    }

    inline for (names, 0..) |field_name, i| if (!seen.isSet(i)) {
        std.log.info("dump: {s}.{s} new, kept as it was", .{ path, field_name });
        report.added += 1;
    };
}

// the type's shape as text: a changed width, order, enum tag or nested field changes it
fn signature(comptime T: type) []const u8 {
    @setEvalBranchQuota(1_000_000);
    return switch (@typeInfo(T)) {
        .int, .float, .bool, .void => @typeName(T),
        .@"enum" => |info| blk: {
            var out: []const u8 = "enum(" ++ @typeName(info.tag_type) ++ "){";
            for (info.field_names, info.field_values) |name, value| {
                out = out ++ name ++ std.fmt.comptimePrint("={d},", .{value});
            }
            break :blk out ++ "}";
        },
        .array => |array| std.fmt.comptimePrint("[{d}]", .{array.len}) ++ signature(array.child),
        .vector => |vector| std.fmt.comptimePrint("@Vector({d})", .{vector.len}) ++
            signature(vector.child),
        .optional => |optional| "?" ++ signature(optional.child),
        .@"struct" => |info| blk: {
            var out: []const u8 = @tagName(info.layout) ++ " struct{";
            for (info.field_names, info.field_types) |name, Field| {
                out = out ++ name ++ ":" ++ signature(Field) ++ ",";
            }
            break :blk out ++ "}";
        },
        .@"union" => |info| blk: {
            var out: []const u8 = "union(" ++ signature(info.tag_type.?) ++ "){";
            for (info.field_names, info.field_types) |name, Field| {
                out = out ++ name ++ ":" ++ signature(Field) ++ ",";
            }
            break :blk out ++ "}";
        },
        else => @compileError("dump: no signature for " ++ @typeName(T)),
    };
}

fn fnv(comptime text: []const u8) u64 {
    @setEvalBranchQuota(100 * text.len + 1000);
    var hash: u64 = 0xcbf29ce484222325;
    for (text) |byte| hash = (hash ^ byte) *% 0x100000001b3;
    return hash;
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
    var writer: std.Io.Writer = .fixed(&buf);
    try write(&writer, .{ .a = &old });
    var back: Old = .{ .cache = 42 };
    const report = try read(writer.buffered(), .{ .a = &back });
    try t.expect(report.same());
    try t.expectEqual(@as(u8, 42), back.cache);
    back.cache = old.cache;
    try t.expect(std.meta.eql(old, back));
    try t.expectEqual(buf.len, writer.buffered().len);
}

test "a struct edit: fields matched by name in any order, new kept, gone and retyped counted" {
    const t = std.testing;
    var old: Old = .{ .inner = .{ .hp = 1, .at = .{ 5, 6 } }, .kept = 70 };
    var buf: [size(struct { a: *Old })]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buf);
    try write(&writer, .{ .a = &old });
    var now: New = .{};
    const report = try read(writer.buffered(), .{ .a = &now });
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
    var writer: std.Io.Writer = .fixed(&buf);
    try write(&writer, .{ .a = &old });
    try t.expectError(error.EndOfStream, read(writer.buffered()[0 .. buf.len - 3], .{ .a = &old }));
}
