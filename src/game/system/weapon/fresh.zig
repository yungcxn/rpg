//! a system set back to its defaults in place: no whole copy of kilobytes out of the binary

const std = @import("std");

/// every field of `system` as it is before its first use
pub fn put(system: anytype) void {
    write(system, .{});
}

/// all but the fields `own`, which the caller sets back in a cheaper way
pub fn put_but(system: anytype, comptime own: []const []const u8) void {
    const value: @TypeOf(system.*) = comptime .{};
    inline for (comptime std.meta.fieldNames(@TypeOf(value))) |name| {
        if (comptime is_one(own, name)) continue;
        write(&@field(system, name), comptime @field(value, name));
    }
}

fn is_one(comptime names: []const []const u8, comptime name: []const u8) bool {
    for (names) |one| if (std.mem.eql(u8, one, name)) return true;
    return false;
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
    system = .{ .awake = true, .next = 9 };
    put_but(&system, &.{"next"});
    try std.testing.expectEqual(System{ .next = 9 }, system);
}
