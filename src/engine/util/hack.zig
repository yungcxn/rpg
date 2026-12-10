//! comptime type helpers: sub structs, struct mixes, function checks
// FIXME: 239 lines of which one fn has users (conditioned_build_arr, three lists in vk/Base.zig);
// has_func, SubStruct, StructMix, tupled_init, PrefFatPtr, complex_parsetostruct are dead.
// Base.zig writes its lists plainly ((if (debug) [_]T{a} else .{}) ++ ...) and the file goes

const std = @import("std");
const ContainerLayout = std.lang.Type.ContainerLayout;
const Endian = std.lang.Endian;

fn comptime_assert(comptime cond: bool, comptime msg: []const u8) void {
    if (!cond) @compileError(msg);
}

pub fn has_func(
    comptime T: type,
    comptime name: []const u8,
    comptime Fn: type,
) bool {
    if (!@hasDecl(T, name)) return false;
    return @TypeOf(@field(T, name)) == Fn;
}

pub fn SubStruct(
    comptime T: type,
    comptime slicestart: ?usize,
    comptime sliceend: ?usize,
    layout: ContainerLayout,
) type {
    const s = @typeInfo(T).@"struct";
    const s_start = slicestart orelse 0;
    const s_end = sliceend orelse s.field_names.len;

    comptime_assert(s_start <= s_end, "slice start <= slice end");
    comptime_assert(s_end <= s.field_names.len, "slice end <= field count");

    return @Struct(
        layout,
        null,
        s.field_names[s_start..s_end],
        s.field_types[s_start..s_end],
        s.field_attrs[s_start..s_end],
    );
}

pub fn PSubStruct(
    comptime T: type,
    comptime slicestart: ?usize,
    comptime sliceend: ?usize,
) type {
    return SubStruct(T, slicestart, sliceend, .@"packed");
}

pub fn ESubStruct(
    comptime T: type,
    comptime slicestart: ?usize,
    comptime sliceend: ?usize,
) type {
    return SubStruct(T, slicestart, sliceend, .@"extern");
}

pub fn StructMix(
    comptime A: type,
    comptime B: type,
    layout: ContainerLayout,
) type {
    const a = @typeInfo(A).@"struct";
    const b = @typeInfo(B).@"struct";
    return @Struct(
        layout,
        null,
        a.field_names ++ b.field_names,
        a.field_types ++ b.field_types,
        a.field_attrs ++ b.field_attrs,
    );
}

pub fn PStructMix(comptime A: type, comptime B: type) type {
    return StructMix(A, B, .@"packed");
}

pub fn EStructMix(comptime A: type, comptime B: type) type {
    return StructMix(A, B, .@"extern");
}

pub fn tupled_init(comptime T: type, args: anytype) T {
    const s = @typeInfo(T).@"struct";
    const argc = comptime std.meta.fieldNames(@TypeOf(args)).len;

    comptime_assert(argc <= s.field_names.len, "too many arguments");

    var result: T = undefined;
    comptime var arg_i = 0;
    inline for (s.field_names, s.field_types, s.field_attrs) |name, FT, attrs| {
        if (comptime attrs.defaultValue(FT)) |dv| {
            @field(result, name) = dv;
        } else {
            if (arg_i >= argc)
                @compileError("not enough arguments for field '" ++ name ++ "'");
            @field(result, name) = args[arg_i];
            arg_i += 1;
        }
    }
    return result;
}

pub fn PrefFatPtr(comptime L: type, comptime E: type) type {
    return struct {
        pub const is_pref_fat_ptr = true; // for reflection

        len: L,
        ptr: [*]const E,

        pub fn LenType() type {
            return L;
        }
        pub fn ElemType() type {
            return E;
        }

        pub fn slice(self: @This()) []const E {
            return self.ptr[0..self.len];
        }
    };
}

pub fn is_preffatptr(comptime T: type) bool {
    return switch (@typeInfo(T)) {
        .@"struct" => @hasDecl(T, "is_pref_fat_ptr"),
        else => false,
    };
}

pub fn complex_parsetostruct(
    cursor: *[]const u8,
    comptime T: type,
    endian: Endian,
) T {
    const inner = struct {
        fn read_next(comptime I: type, sc: *[]const u8, en: Endian) I {
            const readfunc = switch (@typeInfo(I)) {
                .int => std.mem.readInt,
                .float => std.mem.readFloat,
                .bool => std.mem.readInt, // bools are stored as u8
                else => @compileError(
                    "unsupported type for parsing: " ++ @typeName(I),
                ),
            };

            const size = @sizeOf(I);
            comptime var to_read: type = I;
            if (@typeInfo(I) == .bool) {
                to_read = u8;
            }
            const value = readfunc(to_read, sc.*[0..size], en);
            sc.* = sc.*[size..];
            return if (I == bool) value != 0 else value;
        }
    };

    var toret: T = undefined;
    const s = @typeInfo(T).@"struct";
    inline for (s.field_names, s.field_types) |name, FT| {
        if (comptime is_preffatptr(FT)) {
            const len = inner.read_next(FT.LenType(), cursor, endian);
            @field(toret, name) = .{
                .len = len,
                .ptr = cursor.ptr,
            };
            cursor.* = cursor.*[len..];
        } else {
            @field(toret, name) = inner.read_next(FT, cursor, endian);
        }
    }
    return toret;
}

fn ConditionedBuildArr(T: type, comptime cond_arr_ziptuple: anytype) type {
    var count: comptime_int = 0;
    inline for (cond_arr_ziptuple, 0..) |item, i| {
        if (comptime i % 2 == 0) { // condition
            if (item) {
                const elemtuple = cond_arr_ziptuple[i + 1];
                inline for (elemtuple) |_| {
                    count += 1;
                }
            }
        }
    }
    return [count]T;
}

pub fn conditioned_build_arr(
    ArrType: type,
    comptime cond_arr_ziptuple: anytype, // .{cond, .{arr}, cond, .{arr}, ...}
) ConditionedBuildArr(ArrType, cond_arr_ziptuple) {
    var result: ConditionedBuildArr(ArrType, cond_arr_ziptuple) = undefined;
    comptime var count: comptime_int = 0;
    inline for (cond_arr_ziptuple, 0..) |item, i| {
        if (comptime i % 2 == 0) { // condition
            if (item) {
                const elemtuple = cond_arr_ziptuple[i + 1];
                inline for (elemtuple) |elem| {
                    result[count] = elem;
                    count += 1;
                }
            }
        }
    }
    return result;
}

test "conditioned_build_arr" {
    const arr = conditioned_build_arr(u8, .{
        (true),  .{ 1, 2 },
        (false), .{ 3, 4, 5 },
        (true),  .{6},
    });
    try std.testing.expect(std.mem.eql(u8, &arr, &[_]u8{ 1, 2, 6 }));
}

test "struct reflection helpers" {
    const S = extern struct { a: u8, b: u16 = 7, c: u32 };
    const Sub = ESubStruct(S, 1, null);
    try std.testing.expectEqualSlices(
        [:0]const u8,
        &.{ "b", "c" },
        std.meta.fieldNames(Sub),
    );
    const Mix = EStructMix(S, extern struct { d: u8 });
    try std.testing.expect(std.meta.fieldNames(Mix).len == 4);

    const v = tupled_init(S, .{ @as(u8, 1), @as(u32, 3) });
    try std.testing.expect(v.a == 1 and v.b == 7 and v.c == 3);

    const P = struct { x: u16, s: PrefFatPtr(u8, u8), ok: bool };
    const bytes = [_]u8{ 0x01, 0x02, 2, 'h', 'i', 1 };
    var cur: []const u8 = &bytes;
    const p = complex_parsetostruct(&cur, P, .little);
    try std.testing.expect(p.x == 0x0201 and p.ok);
    try std.testing.expectEqualStrings("hi", p.s.slice());
    try std.testing.expect(cur.len == 0);
}
