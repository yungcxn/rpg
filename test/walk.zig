//! the exhaustive walks: every reachable state of a logic checked, a proof, not a sample

const std = @import("std");
const sim = @import("sim");

pub const center = [2]f32{ 48 * 16, 32 * 16 };
pub const empty: sim.world_grid.Tiles.Solid = .empty;
pub const Fail = error{Invariant};

/// every field of `T` is `keyed` (the walk's key reads it) or `left_out` (a struct of field name
/// = the reason the key may drop it), and both name only fields: a new field fails the build
/// until its walk places it, so a walk never turns silently unsound
pub fn covers(
    comptime T: type,
    comptime keyed: []const []const u8,
    comptime left_out: anytype,
) void {
    @setEvalBranchQuota(4000);
    for (std.meta.fieldNames(T)) |f| {
        var placed = @hasField(@TypeOf(left_out), f);
        for (keyed) |k| placed = placed or std.mem.eql(u8, k, f);
        if (!placed) @compileError(@typeName(T) ++ "." ++ f ++ ": neither keyed nor left out");
    }
    for (keyed) |k| if (!@hasField(T, k)) @compileError(k ++ ": no field of " ++ @typeName(T));
    for (std.meta.fieldNames(@TypeOf(left_out))) |k| {
        if (!@hasField(T, k)) @compileError(k ++ ": no field of " ++ @typeName(T));
    }
}

test {
    _ = @import("walk/player.zig");
    _ = @import("walk/mob.zig");
    _ = @import("walk/card.zig");
    _ = @import("walk/worn.zig");
    _ = @import("walk/frontier.zig");
}
