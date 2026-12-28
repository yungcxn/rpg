//! the ways of what leaves the buster: how far after how many ticks, the box it strikes in

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const load = @import("../../../fight/form/cyborg/load.zig");

/// a frame of the picked strips
pub const frame_ticks = 2;
const stages = load.stages + 1;
const longest = 128;

/// px a shot flies, by stage, the tap first
pub const ranges = [stages]f32{ 100, 110, 120, 135, 150, 170 };

// the strips' flights: px and frames to the foe, how steep it speeds up (the picked weights)
const Flight = struct { px: f64, frames: f64, weight: f64, top: f64 };
const flights = [stages]Flight{
    .{ .px = 46, .frames = 5, .weight = 1.1, .top = 5 },
    .{ .px = 36, .frames = 7, .weight = 1.3, .top = 4 },
    .{ .px = 37, .frames = 8, .weight = 1.5, .top = 4.5 },
    .{ .px = 36, .frames = 8, .weight = 1.8, .top = 5 },
    .{ .px = 40, .frames = 9, .weight = 2.1, .top = 5.5 },
    .{ .px = 38, .frames = 10, .weight = 2.5, .top = 6 },
};

const light_ways = blk: {
    @setEvalBranchQuota(200_000);
    var out: [stages][longest]f32 = undefined;
    for (&out, flights) |*row, flight| {
        var at: f64 = 0;
        for (row, 0..) |*px, tick| {
            const u = @as(f64, @floatFromInt(tick)) / (flight.frames * frame_ticks);
            const wanted = flight.px * (0.1 * u + 0.9 * std.math.pow(f64, u, flight.weight));
            at = @min(wanted, at + flight.top);
            px.* = @floatCast(at);
        }
    }
    break :blk out;
};

/// px a shot of a stage has flown after so many ticks
pub fn light(stage: u3, ticks: u16) f32 {
    return light_ways[stage][@min(ticks, longest - 1)];
}

/// px a tick of the struck sphere: at full speed at once
pub const struck_speed = 3.5;
/// px the sphere goes, struck or left to itself
pub const sphere_range = 110;

// left to itself: 3 px in the first 15 frames, then faster all the way
const creep_ways = blk: {
    @setEvalBranchQuota(100_000);
    var out: [longest]f32 = undefined;
    const slow = 15 * frame_ticks;
    var at: f64 = 0;
    for (&out, 0..) |*px, tick| {
        const wanted = 3 * std.math.pow(f64, @as(f64, @floatFromInt(tick)) / slow, 4.76);
        at = @min(wanted, at + struck_speed);
        px.* = @floatCast(at);
    }
    break :blk out;
};

pub fn creep(ticks: u16) f32 {
    return creep_ways[@min(ticks, longest - 1)];
}

// from its ground to where it is seen as it leaves his fist, which is not over his feet's middle
const lifts: std.EnumArray(SheetStrip.Dir, [2]f32) = .init(.{
    .right = .{ 0, -11 },
    .left = .{ 0, -11 },
    // low before his feet, clear of his body, and into the foe it meets
    .down = .{ -4, -5 },
    // over his shoulder, where his raised fist is
    .up = .{ 6, -9 },
});

// then over the middle of what it is about to meet
const flying: std.EnumArray(SheetStrip.Dir, [2]f32) = .init(.{
    .right = .{ 0, -11 },
    .left = .{ 0, -11 },
    .down = .{ 0, -2 },
    .up = .{ 0, -9 },
});
/// px of its way till it is over its lane
const drifts = 24;

/// where the sphere over this ground px is seen, `way` px from where it left him
pub fn seen(ground: [2]f32, dir: SheetStrip.Dir, way: f32) [2]f64 {
    return drifts_from(lifts.get(dir), ground, dir, way);
}

/// the same for what left him `from` px off its ground
pub fn drifts_from(from: [2]f32, ground: [2]f32, dir: SheetStrip.Dir, way: f32) [2]f64 {
    const to = flying.get(dir);
    const share = @min(1, way / drifts);
    return .{
        ground[0] + from[0] + (to[0] - from[0]) * share,
        ground[1] + from[1] + (to[1] - from[1]) * share,
    };
}

/// on the ground from `behind` px behind a flying thing to `front` px before it, `half` to a side
pub fn lane(at: [2]f32, dir: SheetStrip.Dir, behind: f32, front: f32, half: i32) [4]i32 {
    const x: i32 = @intFromFloat(@round(at[0]));
    const y: i32 = @intFromFloat(@round(at[1]));
    const back: i32 = @intFromFloat(@ceil(behind));
    const on: i32 = @intFromFloat(@ceil(front));
    const long = back + on;
    // a body stands up from its feet: a little higher than wide
    return switch (dir) {
        .right => .{ x - back, y - half - 4, long, 2 * half + 4 },
        .left => .{ x - on, y - half - 4, long, 2 * half + 4 },
        .down => .{ x - half, y - back, 2 * half, long },
        .up => .{ x - half, y - on, 2 * half, long },
    };
}

test "buster: seen from the front and behind a shot leaves his hand and ends over its lane" {
    const t = std.testing;
    const ground = [2]f32{ 50, 70 };
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        const side = dir == .right or dir == .left;
        try t.expectEqual(side, seen(ground, dir, 0)[0] == ground[0]);
        for ([_]f32{ drifts, 100 }) |way| {
            const at = seen(ground, dir, way);
            try t.expect(at[0] == ground[0] and at[1] < ground[1]);
        }
    }
}

test "buster: every shot flies from slow to fast to its range, the sphere creeps, then runs" {
    const t = std.testing;
    for (light_ways, ranges) |row, range| {
        try t.expect(row[longest - 1] > range);
        try t.expectEqual(0, row[0]);
        for (row[2..], 2..) |px, i| {
            try t.expect(px - row[i - 1] > row[i - 1] - row[i - 2] - 0.01);
        }
    }
    try t.expectApproxEqAbs(@as(f32, 3), creep(15 * frame_ticks), 0.01);
    try t.expect(creep(25 * frame_ticks) > 30 and creep(longest - 1) > sphere_range);
}
