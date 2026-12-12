//! comptime data as bytes: a build tool writes a value, the game reads it back at comptime

// zig reads a reinterpreted slice of an embedded file one comptime pointer step at a time
// (kb/perf.txt, the texels trap); readInt over the bytes is the cheap path. A blob opens with
// the layout stamp of its type, so a tool and a game built from different type versions fail
// the build instead of reading garbage.
const std = @import("std");

pub const stamp_bytes = 8;

pub fn stamp(comptime T: type) u64 {
    return comptime blk: {
        @setEvalBranchQuota(100_000);
        var h = std.hash.Fnv1a_64.init();
        describe(&h, T);
        break :blk h.final();
    };
}

fn describe(comptime h: *std.hash.Fnv1a_64, comptime T: type) void {
    switch (@typeInfo(T)) {
        .int, .float, .bool => h.update(@typeName(T)),
        .array => |a| {
            h.update(std.fmt.comptimePrint("[{d}]", .{a.len}));
            describe(h, a.child);
        },
        .pointer => |p| {
            if (p.size != .slice) @compileError("blob: only slices, not " ++ @typeName(T));
            h.update("[]");
            describe(h, p.child);
        },
        .@"enum" => |e| {
            h.update("enum");
            describe(h, e.tag_type);
            for (e.field_names, e.field_values) |n, v| {
                h.update(std.fmt.comptimePrint("{s}={d};", .{ n, v }));
            }
        },
        .@"struct" => |s| {
            h.update(if (s.layout == .@"packed") "packed{" else "struct{");
            for (s.field_names, s.field_types) |n, t| {
                h.update(n);
                h.update(":");
                describe(h, t);
            }
            h.update("}");
        },
        else => @compileError("blob: no layout for " ++ @typeName(T)),
    }
}

fn Bits(comptime T: type) type {
    return @Int(.unsigned, @sizeOf(T) * 8);
}

fn Scalar(comptime T: type) type {
    return switch (@typeInfo(T)) {
        .@"enum" => |e| @Int(.unsigned, @sizeOf(e.tag_type) * 8),
        .bool => u8,
        else => Bits(T),
    };
}

fn scalar(comptime T: type) bool {
    return switch (@typeInfo(T)) {
        .int, .float, .bool, .@"enum" => true,
        .@"struct" => |s| s.layout == .@"packed",
        else => false,
    };
}

/// bytes in memory as in the blob: the value is one @bitCast of a copy (a decoded overworld
/// took 4.8 s element by element at comptime). Not bool: zig refuses to bitcast bytes to it.
fn plain(comptime T: type) bool {
    if (@import("builtin").cpu.arch.endian() != .little) return false;
    return switch (@typeInfo(T)) {
        .int => @sizeOf(T) * 8 == @bitSizeOf(T),
        .@"enum" => |e| plain(e.tag_type),
        .array => |a| plain(a.child),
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
        .array => for (value) |v| try write(gpa, out, v),
        .pointer => {
            try write(gpa, out, @as(u32, @intCast(value.len)));
            for (value) |v| try write(gpa, out, v);
        },
        .@"struct" => |s| inline for (s.field_names) |n| try write(gpa, out, @field(value, n)),
        else => comptime unreachable,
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
    const v = try value_of(T, bytes, &at, gpa);
    if (at != bytes.len) return error.Trailing;
    return v;
}

fn value_of(comptime T: type, bytes: []const u8, at: *usize, gpa: ?std.mem.Allocator) !T {
    if (comptime scalar(T)) {
        const n = @sizeOf(Scalar(T));
        const raw = std.mem.readInt(Scalar(T), bytes[at.*..][0..n], .little);
        at.* += n;
        return switch (@typeInfo(T)) {
            .@"enum" => |e| @fromBackingInt(@intCast(@as(e.tag_type, @intCast(raw)))),
            .bool => raw != 0,
            else => @bitCast(raw),
        };
    }
    switch (@typeInfo(T)) {
        .array => |a| {
            var v: T = undefined;
            if (comptime plain(T)) {
                v = @bitCast(bytes[at.*..][0..@sizeOf(T)].*);
                at.* += @sizeOf(T);
            } else if (a.child == bool) {
                const raw: [a.len]u8 = bytes[at.*..][0..a.len].*;
                for (&v, raw) |*e, r| e.* = r != 0;
                at.* += a.len;
            } else for (&v) |*e| {
                e.* = try value_of(a.child, bytes, at, gpa);
            }
            return v;
        },
        .pointer => |p| {
            const len = try value_of(u32, bytes, at, gpa);
            if (!@inComptime()) {
                const v = try gpa.?.alloc(p.child, len);
                for (v) |*e| e.* = try value_of(p.child, bytes, at, gpa);
                return v;
            }
            var v: [len]p.child = undefined;
            if (comptime plain(p.child)) {
                v = @bitCast(bytes[at.*..][0..@sizeOf([len]p.child)].*);
                at.* += @sizeOf([len]p.child);
            } else for (&v) |*e| e.* = try value_of(p.child, bytes, at, gpa);
            const final = v;
            return &final;
        },
        .@"struct" => |s| {
            var v: T = undefined;
            inline for (s.field_names, s.field_types) |n, t| {
                @field(v, n) = try value_of(t, bytes, at, gpa);
            }
            return v;
        },
        else => comptime unreachable,
    }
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
