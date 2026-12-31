//! Driven Through: the sword stays in him, every blow he takes drives it further out at his chest

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const sunk_sword = @import("../../../art/form/zombie/sunk_sword.zig");
const acts = @import("../wolf/acts.zig");

pub const Strips = zombie_pack.Tables.Of(.sword);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 3,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = leans, .hold_from = .light1, .let_go = shrugs },
        .heavy = .{ .tap = .heavy, .hold = props, .let_go = falls },
    },
};

/// light held: he leans on who hangs on the point and walks on; let go, he heaves them off
pub const leans: combat.Move = .arm_light1;
pub const shrugs: combat.Move = .arm_light2;
/// heavy held: he leans back till the hilt props him; let go, he falls on it like a felled tree
pub const props: combat.Move = .arm_heavy1;
pub const falls: combat.Move = .arm_heavy2;

pub const Act = enum { thrusts, second, heaves, leans, shrugs, hauls, props, falls };
pub const act_of = acts.Of(Act, .init(.{
    .thrusts = .light1,
    .second = .light2,
    .heaves = .light3,
    .leans = leans,
    .shrugs = shrugs,
    .hauls = .heavy,
    .props = props,
    .falls = falls,
})).act;

/// how far it is driven out: 0 it sits in him, 1 in to the guard, each more a barb on the point
pub const steps_most = [levels]u8{ 3, 4, 5 };
/// what a haul has out for a moment, however deep it sat
pub const hauled = [levels]f32{ 3.6, 5.6, 7 };
/// ticks without a blow till it sinks back a step, and from one step to the next
pub const sinks_after = 480;
pub const sinks_every = 90;
/// ticks its barbs gleam once a blow drove it
pub const gleams = 12;

/// the ticks of the haul from which it is out, and from which it is back but for one step
pub const hauls_at = lands_at(.haul);
/// from the second level on: the tick it goes on up through them
pub const hauls_up_at = ticks_of(.haul) - 2;
pub fn hauled_till(gain: usize) u16 {
    return ticks_of(.haul) + if (gain == 0) 0 else ticks_of(.haul_up2);
}

/// the ticks of the fall on which it is on the ground, and on which the ground has driven it back
pub const falls_at = lands_at(.topple);
pub const spent_at = 12;
pub const throws_at = lands_at(.shrug);

/// px from his feet a blow meets at, the point `out` steps out of him
pub fn reach(gain: usize, out: f32) i32 {
    // his chest strikes too
    const chest = 15;
    const point: i32 = @intFromFloat(@round(sunk_sword.reach_of(@intCast(gain + 1), out)[1]));
    return @max(chest, point + 2);
}

/// what he meets with it, his feet at `at`: the point `far` px ahead
pub fn box_of(at: [2]i32, dir: SheetStrip.Dir, far: i32) [4]i32 {
    const side = 7;
    const wide = 2 * side;
    return switch (dir) {
        .right => .{ at[0], at[1] - side - 4, far, wide },
        .left => .{ at[0] - far, at[1] - side - 4, far, wide },
        .down => .{ at[0] - side, at[1] - 4, wide, far },
        .up => .{ at[0] - side, at[1] - far, wide, far },
    };
}

/// ticks a blow may meet from the one it lands on
const out_ticks = 4;

/// the blow is out on that tick of the move
pub fn strikes(move: combat.Move, ticks: u32, gain: usize) bool {
    const at = switch (act_of(move) orelse return false) {
        .thrusts, .second, .heaves, .hauls => windup_of(move, gain),
        .leans, .shrugs, .props, .falls => return false,
    };
    return ticks >= at and ticks < at + out_ticks;
}

fn windup_of(move: combat.Move, gain: usize) u16 {
    return switch (act_of(move).?) {
        .thrusts => lands_at(.chest),
        // the first level thrusts again
        .second => lands_at(if (gain == 0) .chest_again else .rip),
        .heaves => lands_at(.heave),
        .hauls => hauls_at,
        .shrugs => throws_at,
        .falls => falls_at,
        .leans, .props => 0,
    };
}

/// foes it takes along, and what one that hangs on it takes, how often
pub const takes_along = [levels]u8{ 1, 2, 3 };
pub const drags_harm = 4;
pub const drags_every = 24;
/// px from one that hangs on it to the next
pub const apart = 13;

/// stages of leaning back, ticks each, the last few of them he stands still
pub const stages = [levels]u2{ 1, 2, 3 };
pub const stage_ticks = 28;
const leans_back = 22;
/// frames of the strip each stage gets to: at the first level all of it in one
const stage_ends = [levels][3]u16{ .{ 33, 33, 33 }, .{ 22, 33, 33 }, .{ 11, 22, 33 } };
const frame_ticks = 2;

/// the stage reached after `ticks` of leaning back, 0: none yet
pub fn stage_of(ticks: u32, gain: usize) u2 {
    return @intCast(@min(stages[gain], (ticks + stage_ticks - leans_back) / stage_ticks));
}

/// what the fall takes: more a stage, more a barb it breaks
pub fn fall_damage(gain: usize, stage: u2, barbs: u8) u16 {
    return falls_harm[gain] + 6 * @as(u16, stage) + 4 * @as(u16, barbs);
}
const falls_harm = [levels]u16{ 20, 22, 24 };
/// px past the point the turf is cut, the last level's cut runs on that far at so many px a tick
pub const cut_past = 6;
pub const chasm_past = 34;
pub const chasm_speed = 5;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const Swing = struct {
    windup: u16,
    active: u16 = out_ticks,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .none,
    damage: u16 = 0,
    poise: u8 = 0,
    knock: i32 = 0,
    stamina: u16 = 0,
    // his strips say how far he goes
    step: i32 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    roll_attack: Swing,
    sprint_attack: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn table(comptime gain: usize) Moves {
    const more = 2 * gain;
    const thrust = blow(.light1, gain, 12 + more, 1, .light2);
    return .{
        .light1 = thrust,
        .light2 = blk: {
            var second = blow(.light2, gain, 14 + more, 1, .light1);
            if (gain > 0) second.knock = fixed.sub(2);
            // all his weight goes over at the last level
            if (gain == levels - 1) second.chain = .light3;
            break :blk second;
        },
        .light3 = blk: {
            var third = blow(.light3, gain, 20 + more, 3, .light1);
            third.knock = fixed.sub(3);
            third.stamina = 6;
            break :blk third;
        },
        // never pressed: his keys name his moves
        .roll_attack = thrust,
        .sprint_attack = thrust,
        .arm_light1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cast = .own,
            .cancel_from = 1,
        },
        .arm_light2 = .{
            .windup = throws_at,
            .recover = ticks_of(.shrug) - throws_at - out_ticks,
            .cast = .own,
            .damage = 12 + more,
            .poise = 2,
            .chain = .light1,
            .chain_from = ticks_of(.shrug) - 10,
            .cancel_from = throws_at + out_ticks,
        },
        .heavy = .{
            .windup = hauls_at,
            .recover = length_of(.heavy, gain) - hauls_at - out_ticks,
            .damage = 24 + 2 * more,
            .poise = 3,
            .knock = fixed.sub(3),
            .stamina = 9,
            .chain = .light1,
            .chain_from = length_of(.heavy, gain) - ticks_of(.haul_end),
            .cancel_from = hauled_till(gain),
        },
        .arm_heavy1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cast = .own,
            .cancel_from = 1,
        },
        .arm_heavy2 = .{
            .windup = falls_at,
            .recover = length_of(falls, gain) - falls_at - out_ticks,
            .cast = .own,
            .damage = falls_harm[gain],
            .poise = 6,
            .stamina = 6,
            .chain = .light1,
            .chain_from = length_of(falls, gain) - 14,
            // it is spent, and he is slow to get up
            .cancel_from = ticks_of(.topple) + 18,
        },
    };
}

fn blow(
    move: combat.Move,
    gain: usize,
    damage: u16,
    poise: u8,
    chain: combat.Move,
) Swing {
    const at = windup_of(move, gain);
    const plays = play(move, gain);
    const struck = ticks_of(plays[0].?);
    return .{
        .windup = at,
        .recover = length_of(move, gain) - at - out_ticks,
        .damage = damage,
        .poise = poise,
        .stamina = 4,
        .knock = fixed.sub(1.4),
        .chain = chain,
        // the next one begins in the pose this one ends in
        .chain_from = struck,
        .cancel_from = at + out_ticks + 2,
    };
}

// the strips of a move, one after the other
fn play(move: combat.Move, gain: usize) [4]?Strips.Move {
    return switch (act_of(move).?) {
        .thrusts => .{ .chest, .chest_end, null, null },
        .second => if (gain == 0)
            .{ .chest_again, .chest_end, null, null }
        else
            .{ .rip, .rip_end, null, null },
        .heaves => .{ .heave, .heave_end, null, null },
        .shrugs => .{ .shrug, null, null, null },
        .hauls => switch (gain) {
            0 => .{ .haul, .haul_low1, .haul_end, null },
            1 => .{ .haul, .haul_up2, .haul_low2, .haul_end },
            else => .{ .haul, .haul_up3, .haul_low3, .haul_end },
        },
        .falls => .{ .topple, .rise, null, null },
        .leans, .props => .{ null, null, null, null },
    };
}

fn length_of(move: combat.Move, gain: usize) u16 {
    var sum: u16 = 0;
    for (play(move, gain)) |strip| sum += ticks_of(strip orelse break);
    return sum;
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, ticks: u32, gain: usize) Pose {
    switch (act_of(move) orelse return .{ .move = .chest, .tick = 0 }) {
        .leans => {
            const into = ticks_of(.lean_in);
            if (ticks < into) return .{ .move = .lean_in, .tick = ticks };
            const round = ticks_of(.lean);
            var tick = ticks - into;
            // a hold goes on for a few rounds at most: cheaper than a divide
            while (tick >= round) tick -= round;
            return .{ .move = .lean, .tick = tick };
        },
        .props => return prop_pose(ticks, gain),
        .thrusts, .second, .heaves, .shrugs, .hauls, .falls => {},
    }
    var tick = ticks;
    const plays = play(move, gain);
    for (plays, 0..) |strip, i| {
        const own = ticks_of(strip.?);
        const is_last = i + 1 == plays.len or plays[i + 1] == null;
        if (tick < own or is_last) return .{ .move = strip.?, .tick = @min(tick, own - 1) };
        tick -= own;
    }
    unreachable;
}

/// the ticks of a strip the blade smears itself in, null: it does not
pub fn smears(strip: Strips.Move) ?[2]u32 {
    return switch (strip) {
        .chest, .heave => .{ 14, 20 },
        .chest_again => .{ 12, 18 },
        .rip, .shrug => .{ 10, 16 },
        .haul => .{ 18, 22 },
        .haul_up2, .haul_up3 => .{ 0, 6 },
        .topple => .{ 0, 8 },
        .chest_end, .rip_end, .heave_end, .haul_end, .lean_in, .lean, .back, .held => null,
        .haul_low1, .haul_low2, .haul_low3, .rise => null,
    };
}

fn prop_pose(ticks: u32, gain: usize) Pose {
    const most = stages[gain];
    const over = ticks >= @as(u32, most) * stage_ticks - (stage_ticks - leans_back);
    if (over) return .{ .move = .held, .tick = ticks % ticks_of(.held) };
    const stage = ticks / stage_ticks;
    const in: u32 = @min(ticks % stage_ticks, leans_back);
    const from: u32 = if (stage == 0) 0 else stage_ends[gain][stage - 1];
    const span = stage_ends[gain][stage] - from;
    const tick = frame_ticks * from + in * frame_ticks * span / leans_back;
    return .{ .move = .back, .tick = @min(tick, ticks_of(.back) - 1) };
}

/// how far it is out goes to where it belongs: `steps` driven, but for a haul
pub fn out_goal(move: combat.Move, ticks: u32, gain: usize, steps: u8) f32 {
    const pulled = move == .heavy and ticks >= hauls_at and ticks < hauled_till(gain);
    return if (pulled) hauled[gain] else @floatFromInt(steps);
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .sunk_sword_thrust_1, .hit = .sunk_sword_hit1_1 };
pub const hit_sprays = Spray.none;

/// the strips run alike at every level and to every side (test)
fn ticks_of(strip: Strips.Move) u16 {
    return Strips.ticks(strip, 1, .right);
}
fn lands_at(strip: Strips.Move) u16 {
    return Strips.lands(strip, 1, .right).?;
}

test "driven: his strips take as long at every level and to every side, land on the same tick" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |level| for (facings) |facing| {
        const own: u2 = @intCast(level);
        try t.expectEqual(ticks_of(move), Strips.ticks(move, own, facing));
        try t.expectEqual(Strips.lands(move, 1, .right), Strips.lands(move, own, facing));
    };
}

test "driven: every tick of every move shows a frame, a blow is out on the one that lands it" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..levels) |gain| {
        for (0..400) |tick| {
            const now = pose(move, @intCast(tick), gain);
            try t.expect(now.tick < ticks_of(now.move));
            const strikes_now = strikes(move, @intCast(tick), gain);
            if (!strikes_now or tick != windup_of(move, gain)) continue;
            try t.expectEqual(lands_at(now.move), now.tick);
        }
    };
}

test "driven: he leans back a stage at a time, never forward again, and stands at the last" {
    const t = std.testing;
    for (0..levels) |gain| {
        var was: u32 = 0;
        const most: u32 = @as(u32, stages[gain]) * stage_ticks;
        for (0..most + 20) |tick| {
            const now = pose(props, @intCast(tick), gain);
            if (now.move == .held) {
                try t.expectEqual(stages[gain], stage_of(@intCast(tick), gain));
                continue;
            }
            try t.expect(now.tick >= was);
            was = now.tick;
        }
        try t.expectEqual(0, stage_of(0, gain));
        try t.expectEqual(1, stage_of(leans_back, gain));
        try t.expectEqual(.held, pose(props, most, gain).move);
    }
}

test "driven: the point reaches further with every step, his chest at the least" {
    const t = std.testing;
    for (0..levels) |gain| {
        try t.expectEqual(15, reach(gain, 0));
        var last = reach(gain, 0);
        for (1..steps_most[gain] + 1) |step| {
            const now = reach(gain, @floatFromInt(step));
            try t.expect(now > last);
            last = now;
        }
        try t.expect(reach(gain, hauled[gain]) > last);
    }
}
