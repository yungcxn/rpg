//! a system set back to its defaults in place: no whole copy of kilobytes out of the binary

const std = @import("std");

/// every field of `system` as it is before its first use
pub fn put(system: anytype) void {
    write(system, .{});
}

fn write(at: anytype, comptime value: @TypeOf(at.*)) void {
    const Value = @TypeOf(value);
    if (comptime std.meta.activeTag(@typeInfo(Value)) == .@"struct") {
        inline for (comptime std.meta.fieldNames(Value)) |name| {
            write(&@field(at, name), comptime @field(value, name));
        }
    } else if (comptime alike(value)) {
        for (at) |*one| write(one, value[0]);
    } else at.* = value;
}

// a list of one default over and over; one like a pair of px is written whole
fn alike(comptime value: anytype) bool {
    if (std.meta.activeTag(@typeInfo(@TypeOf(value))) != .array) return false;
    @setEvalBranchQuota(100_000);
    for (value) |one| if (!std.meta.eql(one, value[0])) return false;
    return true;
}

test "every field is back, those in lists and in structs in them too" {
    const Spark = struct { at: [2]f32 = .{ 1, 0.5 }, mob: ?u8 = null, age: u16 = 7 };
    const System = struct { awake: bool = false, sparks: [40]Spark = @splat(.{}), next: u8 = 3 };
    var system: System = undefined;
    @memset(std.mem.asBytes(&system), 0);
    system.awake = true;
    for (&system.sparks) |*spark| spark.* = .{ .at = .{ 9, 9 }, .mob = 4, .age = 0 };
    put(&system);
    try std.testing.expectEqual(System{}, system);
}
