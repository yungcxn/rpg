//! comptime data as bytes: a build tool writes a value, the game reads it back at comptime

// zig reads a reinterpreted slice of an embedded file one comptime pointer step at a time
// (kb/perf.txt, the texels trap); readInt over the bytes is the cheap path; a blob opens with
// the layout stamp of its type, so a tool and a game built from different type versions fail
// the build instead of reading garbage
const std = @import("std");

pub const stamp_bytes = 8;

pub fn stamp(comptime T: type) u64 {
    return comptime blk: {
        @setEvalBranchQuota(100_000);
        var hasher = std.hash.Fnv1a_64.init();
        describe(&hasher, T);
        break :blk hasher.final();
    };
}

fn describe(comptime hasher: *std.hash.Fnv1a_64, comptime T: type) void {
    switch (@typeInfo(T)) {
        .int, .float, .bool => hasher.update(@typeName(T)),
        .array => |info| {
            hasher.update(std.fmt.comptimePrint("[{d}]", .{info.len}));
            describe(hasher, info.child);
        },
        .pointer => |info| {
            if (info.size != .slice) @compileError("blob: only slices, not " ++ @typeName(T));
            hasher.update("[]");
            describe(hasher, info.child);
        },
        .@"enum" => |info| {
            hasher.update("enum");
            describe(hasher, info.tag_type);
            for (info.field_names, info.field_values) |field_name, field_value| {
                hasher.update(std.fmt.comptimePrint("{s}={d};", .{ field_name, field_value }));
            }
        },
        .@"struct" => |info| {
            hasher.update(if (info.layout == .@"packed") "packed{" else "struct{");
            for (info.field_names, info.field_types) |field_name, field_type| {
                hasher.update(field_name);
                hasher.update(":");
                describe(hasher, field_type);
            }
            hasher.update("}");
        },
        else => @compileError("blob: no layout for " ++ @typeName(T)),
    }
}

fn Bits(comptime T: type) type {
    return @Int(.unsigned, @sizeOf(T) * 8);
}

fn Scalar(comptime T: type) type {
    return switch (@typeInfo(T)) {
        .@"enum" => |info| @Int(.unsigned, @sizeOf(info.tag_type) * 8),
        .bool => u8,
        else => Bits(T),
    };
}

fn scalar(comptime T: type) bool {
    return switch (@typeInfo(T)) {
        .int, .float, .bool, .@"enum" => true,
        .@"struct" => |info| info.layout == .@"packed",
        else => false,
    };
}

/// bytes in memory as in the blob: a value of it is read whole, whatever it holds (a decoded
/// overworld took 4.8 s element by element at comptime); a long list is one of extern structs
/// without gaps
fn plain(comptime T: type) bool {
    if (@import("builtin").cpu.arch.endian() != .little) return false;
    return switch (@typeInfo(T)) {
        .int, .float => @sizeOf(T) * 8 == @bitSizeOf(T),
        .bool => true,
        .@"enum" => |info| plain(info.tag_type),
        .array => |info| plain(info.child),
        .@"struct" => |info| switch (info.layout) {
            .auto => false,
            .@"packed" => @sizeOf(T) * 8 == @bitSizeOf(T),
            // no gap between its fields: the blob has none
            .@"extern" => fields: {
                var bytes = 0;
                for (info.field_types) |Field| {
                    if (!plain(Field)) break :fields false;
                    bytes += @sizeOf(Field);
                }
                break :fields bytes == @sizeOf(T);
            },
        },
        else => false,
    };
}

pub fn write(gpa: std.mem.Allocator, out: *std.ArrayList(u8), value: anytype) !void {
    const T = @TypeOf(value);
    if (comptime scalar(T)) {
        const raw: Scalar(T) = switch (@typeInfo(T)) {
            .@"enum" => @backingInt(value),
            .bool => @intFromBool(value),
            else => @bitCast(value),
        };
        var buf: [@sizeOf(Scalar(T))]u8 = undefined;
        std.mem.writeInt(Scalar(T), &buf, raw, .little);
        return out.appendSlice(gpa, &buf);
    }
    switch (@typeInfo(T)) {
        .array => for (value) |item| try write(gpa, out, item),
        .pointer => {
            try write(gpa, out, @as(u32, @intCast(value.len)));
            for (value) |item| try write(gpa, out, item);
        },
        .@"struct" => |info| inline for (info.field_names) |field| {
            try write(gpa, out, @field(value, field));
        },
        else => @compileError("blob: cannot write " ++ @typeName(@TypeOf(value))),
    }
}

pub fn with_stamp(gpa: std.mem.Allocator, value: anytype) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    try write(gpa, &out, stamp(@TypeOf(value)));
    try write(gpa, &out, value);
    return out.toOwnedSlice(gpa);
}

/// a build tool's value written to `path` as a blob, its round trip checked first
pub fn bake(gpa: std.mem.Allocator, io: std.Io, path: []const u8, value: anytype) !void {
    const bytes = try with_stamp(gpa, value);
    try std.testing.expectEqualDeep(value, try read(@TypeOf(value), bytes, gpa));
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = bytes });
}

/// a blob's value: at comptime (gpa null, slices become comptime arrays) or at run time
pub fn read(comptime T: type, bytes: []const u8, gpa: ?std.mem.Allocator) !T {
    if (std.mem.readInt(u64, bytes[0..stamp_bytes], .little) != stamp(T)) return error.Stamp;
    var at: usize = stamp_bytes;
    const value = try value_of(T, bytes, &at, gpa);
    if (at != bytes.len) return error.Trailing;
    return value;
}

fn value_of(comptime T: type, bytes: []const u8, at: *usize, gpa: ?std.mem.Allocator) !T {
    if (comptime scalar(T)) {
        const size = @sizeOf(Scalar(T));
        const raw = std.mem.readInt(Scalar(T), bytes[at.*..][0..size], .little);
        at.* += size;
        return switch (@typeInfo(T)) {
            .@"enum" => |info| @fromBackingInt(@intCast(@as(info.tag_type, @intCast(raw)))),
            .bool => raw != 0,
            else => @bitCast(raw),
        };
    }
    switch (@typeInfo(T)) {
        .array => |info| {
            var value: T = undefined;
            if (comptime plain(T)) {
                value = whole(T, bytes, at);
            } else for (&value) |*item| {
                item.* = try value_of(info.child, bytes, at, gpa);
            }
            return value;
        },
        .pointer => |info| {
            const len = try value_of(u32, bytes, at, gpa);
            if (!@inComptime()) {
                const value = try gpa.?.alloc(info.child, len);
                for (value) |*item| item.* = try value_of(info.child, bytes, at, gpa);
                return value;
            }
            var value: [len]info.child = undefined;
            if (comptime plain(info.child)) {
                value = whole([len]info.child, bytes, at);
            } else for (&value) |*item| item.* = try value_of(info.child, bytes, at, gpa);
            const final = value;
            return &final;
        },
        .@"struct" => |info| {
            if (comptime plain(T)) return whole(T, bytes, at);
            var value: T = undefined;
            inline for (info.field_names, info.field_types) |field_name, field_type| {
                @field(value, field_name) = try value_of(field_type, bytes, at, gpa);
            }
            return value;
        },
        else => @compileError("blob: cannot read " ++ @typeName(T)),
    }
}

// through a pointer: zig casts no bytes to a bool or an extern struct by value
fn whole(comptime T: type, bytes: []const u8, at: *usize) T {
    const copy: [@sizeOf(T)]u8 align(@alignOf(T)) = bytes[at.*..][0..@sizeOf(T)].*;
    at.* += @sizeOf(T);
    return @as(*const T, @ptrCast(&copy)).*;
}

test "a struct without gaps is read as its fields are, at comptime and at run time" {
    const Flags = packed struct(u8) { seen: bool = false, over: bool = false, _: u6 = 0 };
    const Tight = extern struct {
        at: [2]i16,
        share: f32,
        high: u8,
        flags: Flags,
        low: [2]i16,
        on: [2]bool,
    };
    const Gaps = extern struct { high: u8, at: i16 };
    try std.testing.expect(comptime plain(Tight) and !plain(Gaps));
    const T = struct { tight: []const Tight, gaps: [2]Gaps, one: Tight };
    const first: Tight = .{
        .at = .{ -2, 300 },
        .share = 0.5,
        .high = 7,
        .flags = .{ .over = true },
        .low = .{ -9, 4 },
        .on = .{ false, true },
    };
    var second = first;
    second.flags = .{ .seen = true };
    const value: T = .{
        .tight = &.{ first, second },
        .gaps = .{ .{ .high = 1, .at = -1 }, .{ .high = 2, .at = 5 } },
        .one = second,
    };
    const gpa = std.testing.allocator;
    const bytes = try with_stamp(gpa, value);
    defer gpa.free(bytes);
    var arena = std.heap.ArenaAllocator.init(gpa);
    defer arena.deinit();
    try std.testing.expectEqualDeep(value, try read(T, bytes, arena.allocator()));

    const written = comptime written: {
        var out: [stamp_bytes + @sizeOf(Tight)]u8 = undefined;
        std.mem.writeInt(u64, out[0..stamp_bytes], stamp(Tight), .little);
        out[stamp_bytes..].* = std.mem.asBytes(&first).*;
        break :written out;
    };
    try std.testing.expectEqual(first, comptime read(Tight, &written, null) catch unreachable);
}

test "a value round trips, a changed layout is refused" {
    const E = enum(u8) { a, b, c };
    const P = packed struct(u16) { lo: u4, hi: u12 };
    const S = struct { e: E, f: f32, b: bool, p: P, list: []const [2]i32, grid: [3]u16 };
    const s: S = .{
        .e = .c,
        .f = -1.5,
        .b = true,
        .p = .{ .lo = 3, .hi = 999 },
        .list = &.{ .{ 1, -2 }, .{ 3, 4 } },
        .grid = .{ 7, 8, 9 },
    };
    const gpa = std.testing.allocator;
    const bytes = try with_stamp(gpa, s);
    defer gpa.free(bytes);
    var arena = std.heap.ArenaAllocator.init(gpa);
    defer arena.deinit();
    try std.testing.expectEqualDeep(s, try read(S, bytes, arena.allocator()));
    const T = struct { e: E, f: f32, b: bool, p: P, list: []const [2]i32, grid: [4]u16 };
    try std.testing.expectError(error.Stamp, read(T, bytes, arena.allocator()));
    try std.testing.expect(stamp(S) != stamp(struct { e: E, g: f32 }));
    var one: [stamp_bytes + 2]u8 = @splat(1);
    std.mem.writeInt(u64, one[0..stamp_bytes], stamp(u8), .little);
    try std.testing.expectEqual(1, try read(u8, one[0 .. stamp_bytes + 1], null));
    try std.testing.expectError(error.Trailing, read(u8, &one, null));
}
