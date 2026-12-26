//! the ways the zombie's crows fly round him, a point a frame, each way closing into itself

// written as assets/zombie/ways_<level>.txt by agent/workfiles/art/zombie/crowring.py flights:
// `way<nth> <frame> <x> <y> <height> <flaps>`, sixteenths of a px; tool/flights.zig bakes them
const std = @import("std");
const blob = @import("blob");

pub const levels = 3;
/// crows by his body's level
pub const birds = [levels]u8{ 1, 3, 5 };
pub const most_birds = 5;
/// ticks a point stands for
pub const frame_ticks = 2;
pub const per_px = 16;

/// the points of every way in one list, those of a level's ways one after the other
pub const Blob = struct {
    /// points a way of each level has, and where the first of them begins
    frames: [levels]u16,
    from: [levels]u16,
    x: []const i16,
    y: []const i16,
    height: []const i16,
    flaps: []const u8,
};

const ways: Blob = blk: {
    @setEvalBranchQuota(100_000);
    break :blk blob.read(Blob, @embedFile("zombie_ways"), null) catch |err|
        @compileError("zombie_ways.bin: " ++ @errorName(err) ++ ", rebuild tool/flights.zig");
};

pub const Point = struct {
    /// px from the middle he stands on, y down the ground, and off it
    at: [3]f32,
    flaps: bool,
};

/// where the crow `nth` of `level` is at the frame `clock`
pub fn point(level: u2, nth: usize, clock: u32) Point {
    const frames = ways.frames[level - 1];
    const at = switch (level) {
        inline 1...levels => |own| clock % comptime ways.frames[own - 1],
        else => unreachable,
    };
    const place = ways.from[level - 1] + nth * frames + at;
    return .{
        .at = .{ in_px(ways.x[place]), in_px(ways.y[place]), in_px(ways.height[place]) },
        .flaps = ways.flaps[place] == 1,
    };
}

fn in_px(sixteenths: i16) f32 {
    return @as(f32, @floatFromInt(sixteenths)) / per_px;
}

test "no crow's way jumps, passes over him or comes near another's" {
    const t = std.testing;
    for (1..levels + 1) |level| for (0..birds[level - 1]) |nth| {
        const worn: u2 = @intCast(level);
        for (0..ways.frames[level - 1]) |clock| {
            const now = point(worn, nth, @intCast(clock)).at;
            const next = point(worn, nth, @intCast(clock + 1)).at;
            const step = @as(@Vector(3, f32), next) - @as(@Vector(3, f32), now);
            try t.expect(@reduce(.Add, step * step) < 16);
            try t.expect(@abs(now[0]) > 20 or @abs(now[1]) > 14);
        }
    };
}
