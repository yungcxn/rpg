//! the load buster and punch share: a hold's stages, the moves a release goes off as

const std = @import("std");
const combat = @import("../../combat.zig");
const Body = @import("../../../art/form/cyborg/Body.zig");

pub const stages = 5;
/// ticks of holding each stage takes: 0.6, 1.4, 2.4, 3.6, 5.0 s; before the first it is the tap
pub const at = [stages]u16{ 36, 84, 144, 216, 300 };
/// held this long the arm shows its load: a tap never does
pub const shown_from = 8;
/// the body shown under a load by its stage, the first before any is reached
pub const Bodies = [stages + 1]*const Body;
/// the stages a weapon level opens
const opened = [3]u3{ 1, 3, stages };

pub fn cap(level: u2) u3 {
    return opened[@max(level, 1) - 1];
}

pub fn stage_of(held: u16, level: u2) u3 {
    var stage: u3 = 0;
    for (at[0..cap(level)], 1..) |ticks, k| {
        if (held >= ticks) stage = @intCast(k);
    }
    return stage;
}

/// the most ticks a hold counts: past it nothing changes
pub fn top(level: u2) u16 {
    return at[cap(level) - 1];
}

// release and stage_of_move count on stage1 to stage5 standing in a row
comptime {
    for (1..stages + 1) |k| {
        const name = std.fmt.comptimePrint("stage{d}", .{k});
        const index = @backingInt(@field(combat.Move, name));
        if (index != @backingInt(combat.Move.stage1) + k - 1) @compileError(name ++ " out of row");
    }
}

pub fn release(stage: u3) combat.Move {
    if (stage == 0) return .light1;
    return @fromBackingInt(@intCast(@backingInt(combat.Move.stage1) + @min(stage, stages) - 1));
}

/// 0: no charged release
pub fn stage_of_move(move: combat.Move) u3 {
    const index = @backingInt(move) -% @backingInt(combat.Move.stage1);
    return if (index < stages) @intCast(index + 1) else 0;
}

pub fn Moves(comptime Spec: type) type {
    return struct {
        light1: Spec,
        stage1: Spec,
        stage2: Spec,
        stage3: Spec,
        stage4: Spec,
        stage5: Spec,
    };
}

test "a hold reaches each stage at its tick, never past what the weapon level opens" {
    const t = std.testing;
    for (0..top(3) + 2) |held| for (1..4) |n| {
        const level: u2 = @intCast(n);
        const stage = stage_of(@intCast(held), level);
        try t.expect(stage <= cap(level));
        if (stage > 0) try t.expect(held >= at[stage - 1]);
        if (stage < cap(level)) try t.expect(held < at[stage]);
        try t.expectEqual(stage, stage_of(@min(@as(u16, @intCast(held)), top(level)), level));
    };
    try t.expectEqual([3]u3{ 1, 3, 5 }, [3]u3{ cap(1), cap(2), cap(3) });
}

test "the release moves map to their stages and back" {
    for (0..stages + 1) |k| {
        try std.testing.expectEqual(@as(u3, @intCast(k)), stage_of_move(release(@intCast(k))));
    }
    try std.testing.expectEqual(@as(u3, 0), stage_of_move(.finisher));
}
