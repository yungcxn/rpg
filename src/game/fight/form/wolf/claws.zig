//! the werewolf's claws: how high he stands, the moves by it, where each blow lands

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const WolfStand = @import("Stand.zig");
const acts = @import("acts.zig");

pub const sheet: wolf_pack.Sheet = .claws;
const Strips = wolf_pack.Of(sheet);

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 3,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = sinks, .let_go = rakes },
        .heavy = .{ .tap = .heavy, .hold = rears, .let_go = high_fall },
    },
};

/// light held: he sinks into the last rake, let go it goes off
pub const sinks: combat.Move = .arm_light1;
pub const rakes: combat.Move = .arm_light2;
/// heavy held: he rears up and swats on, let go he falls from up there
pub const rears: combat.Move = .arm_heavy2;
pub const high_fall: combat.Move = .arm_heavy1;

pub const Act = enum { low, mid, top, sinks, rakes, rears, low_fall, half_fall, high_fall };
pub const act_of = acts.Of(Act, .init(.{
    .low = .light1,
    .mid = .light2,
    .top = .light3,
    .sinks = sinks,
    .rakes = rakes,
    .rears = rears,
    .low_fall = .heavy,
    .half_fall = .heavy2,
    .high_fall = high_fall,
})).act;

/// on all fours, half risen, upright
pub const upright = 2;
const lights = [_]combat.Move{ .light1, .light2, .light3 };
const falls = [_]combat.Move{ .heavy, .heavy2, high_fall };

/// the move a press gives by how high he stands
pub fn pressed(move: combat.Move, how: WolfStand) combat.Move {
    if (move == .light1) return lights[how.count];
    return if (move == .heavy) falls[how.count] else move;
}

pub fn holds(_: combat.Move, _: WolfStand) bool {
    return true;
}

/// how high he stands from tick `ticks` of a move on, null: as before it
pub fn stands(move: combat.Move, how: WolfStand, landed: bool, ticks: u32, gain: usize) ?u2 {
    if (move == rears) return if (ticks == ticks_of(.rear, gain)) upright else null;
    const strip = strip_of(move) orelse return null;
    if (ticks != ticks_of(strip, gain) - @as(u32, if (falls_in(move)) 1 else 0)) return null;
    if (falls_in(move)) return 0;
    if (move == rakes) return if (landed) upright else 0;
    return if (landed) @min(how.count + 1, upright) else how.count;
}

pub fn falls_in(move: combat.Move) bool {
    return std.mem.indexOfScalar(combat.Move, &falls, move) != null;
}

/// how high he stood before a fall
pub fn fall_height(move: combat.Move) usize {
    return std.mem.indexOfScalar(combat.Move, &falls, move).?;
}

fn strip_of(move: combat.Move) ?Strips.Move {
    return switch (act_of(move) orelse return null) {
        .low => .light1,
        .mid => .light2,
        .top => .light3,
        .rakes => .last,
        .low_fall => .fall,
        .half_fall => .half_fall,
        .high_fall => .up_fall,
        .sinks, .rears => null,
    };
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, how: WolfStand, landed: bool, ticks: u32, gain: usize) Pose {
    if (move == rears) return rearing(how.count, ticks, gain);
    if (move == sinks) return .{ .tick = ticks, .move = ([_]Strips.Move{
        .held, .half_held, .up_held,
    })[how.count] };
    const blow = strip_of(move) orelse return .{ .move = .idle, .tick = ticks };
    const whole = ticks_of(blow, gain);
    if (ticks < whole or falls_in(move)) return .{ .move = blow, .tick = ticks };
    return .{ .tick = ticks - whole, .move = switch (act_of(move).?) {
        .low => if (landed) .light1_rise else .light1_miss,
        .mid => if (landed) .light2_rise else .light2_miss,
        .rakes => if (landed) .last_rise else .last_miss,
        .top, .sinks, .rears, .low_fall, .half_fall, .high_fall => .light3_end,
    } };
}

// up on his legs first, then a paw after the other
fn rearing(height: u2, ticks: u32, gain: usize) Pose {
    const up = ticks_of(.rear, gain);
    if (ticks < up) return .{ .move = if (height == 0) .rear else .half_rear, .tick = ticks };
    const swat = swat_at(ticks, gain).?;
    return .{ .move = if (swat.nth % 2 == 0) .swat1 else .swat2, .tick = swat.tick };
}

/// which swat of the held heavy runs and its tick, null: he still rises
const Swat = struct { nth: u32, tick: u32 };
pub fn swat_at(ticks: u32, gain: usize) ?Swat {
    const up = ticks_of(.rear, gain);
    if (ticks < up) return null;
    const long = ticks_of(.swat1, gain);
    var out: Swat = .{ .nth = 0, .tick = ticks - up };
    // a hold goes on for a few dozen swats at most: cheaper than a divide
    while (out.tick >= long) : (out.nth += 1) out.tick -= long;
    return out;
}

/// what he shows out of a move
pub fn stance(gait: wolf_pack.Gait, how: WolfStand) Strips.Move {
    return switch (gait) {
        .idle => ([_]Strips.Move{ .idle, .half_idle, .up_idle })[how.count],
        .walk => ([_]Strips.Move{ .walk, .half_walk, .up_walk })[how.count],
        .tired => ([_]Strips.Move{ .tired, .half_idle, .up_idle })[how.count],
        .run => .run,
        .dash => .dash,
        .land => .land,
        .halt => .halt,
        .hurt => .hurt,
    };
}

/// px ahead of his feet, px to each side of the way he looks; `round`: that far all around the
/// point he comes down on
pub const Blow = struct { at: u16, reach: i32, side: i32 = 12, round: bool = false };

const reach = [3]i32{ 25, 30, 38 };
const last_more = 3;
const round = [3]i32{ 16, 24, 33 };
const round_a_level = 3;
/// ticks a blow may meet from the one it lands on
const out_ticks = 4;

/// the blow whose ticks these are, null: none is out
pub fn blow_at(move: combat.Move, ticks: u32, gain: usize) ?Blow {
    if (move == rears) {
        const swat = swat_at(ticks, gain) orelse return null;
        const at = lands_at(.swat1, gain);
        if (swat.tick < at or swat.tick >= at + out_ticks) return null;
        return .{ .at = at, .reach = reach[gain] };
    }
    const at = lands_at(strip_of(move) orelse return null, gain);
    if (ticks < at or ticks >= at + out_ticks) return null;
    if (std.mem.indexOfScalar(combat.Move, &falls, move)) |height| {
        const far = round[height] + round_a_level * @as(i32, @intCast(gain));
        return .{ .at = at, .reach = far, .round = true };
    }
    return .{ .at = at, .reach = reach[gain] + @as(i32, if (move == rakes) last_more else 0) };
}

/// the tick a blow's air is heard from; a fall has none, he himself comes down
pub fn swings_on(move: combat.Move, ticks: u32, gain: usize) bool {
    const ahead = 6;
    if (move == rears) {
        const swat = swat_at(ticks, gain) orelse return false;
        return swat.tick == lands_at(.swat1, gain) - ahead;
    }
    const strip = strip_of(move) orelse return false;
    return !falls_in(move) and ticks == lands_at(strip, gain) -| ahead;
}

/// what the fifth claw tears out of a foe, and how many stay in it before that
pub const torn_harm = [3]u16{ 30, 36, 44 };
pub const claws_most = 5;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

// a tick later than the strip's own: the pose comes home over these
const home = 10;

fn table(comptime gain: usize) Moves {
    const more = 2 * gain;
    return .{
        .light1 = swipe(.light1, 10 + more, gain),
        .light2 = swipe(.light2, 12 + more, gain),
        .light3 = blk: {
            var out = swipe(.light3, 16 + more, gain);
            out.poise = 2;
            break :blk out;
        },
        .arm_light1 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1 },
        .arm_light2 = blk: {
            var out = swipe(.last, 20 + 2 * more, gain);
            out.poise = 3;
            out.stamina = 7;
            out.knock = ([3]i32{ fixed.sub(1.6), fixed.sub(2.4), fixed.sub(3) })[gain];
            break :blk out;
        },
        .heavy = fall(.fall, 18 + more, 2, gain),
        .heavy2 = fall(.half_fall, 24 + 2 * more, 3, gain),
        .arm_heavy1 = fall(.up_fall, 34 + 3 * more, 4, gain),
        .arm_heavy2 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cancel_from = 1,
            .cast = .none,
            .damage = 10 + more,
            .poise = 2,
            .chain_from = 1,
            .knock = fixed.sub(2.4),
            // a swat in 34 ticks costs what a light does
            .niche = .{ .drain = 9 },
        },
    };
}

const Swing = struct {
    windup: u16,
    active: u16,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    damage: u16 = 0,
    poise: u8 = 0,
    knock: i32 = 0,
    stamina: u16 = 0,
    // his strips say themselves how far he goes in them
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
    arm_light1: Swing,
    arm_light2: Swing,
    heavy: Swing,
    heavy2: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn swipe(strip: Strips.Move, damage: u16, gain: usize) Swing {
    const at = lands_at(strip, gain);
    const whole = ticks_of(strip, gain);
    return .{
        .windup = at,
        .active = out_ticks,
        .recover = whole + home - at - out_ticks,
        .cast = .none,
        .damage = damage,
        .poise = 1,
        .stamina = 4,
        .chain = .light1,
        .chain_from = whole,
        .cancel_from = at + out_ticks + 2,
    };
}

// he crouches until he is off the ground: a heavy still held then rears instead
fn fall(strip: Strips.Move, damage: u16, poise: u8, gain: usize) Swing {
    const off = Strips.leaps(strip, @intCast(gain + 1), .right).?;
    const at = lands_at(strip, gain);
    return .{
        .windup = off,
        .active = at + out_ticks - off,
        .recover = ticks_of(strip, gain) - at - out_ticks,
        .cast = .none,
        .damage = damage,
        .poise = poise,
        .stamina = 9,
        .knock = fixed.sub(2),
        .chain = .light1,
        .chain_from = ticks_of(strip, gain) - 1,
        .cancel_from = at + out_ticks + 6,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .wolf_claws_swing1_1,
    .hit = .wolf_claws_light1_1,
    .clink = .wolf_scrape,
};
pub const hit_sprays = Spray.none;

/// the strips run alike to every side but the swats up the field, two ticks shorter there
fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}

test "landed lights climb: low, half risen, upright, and each press gives the next one" {
    const t = std.testing;
    var how: WolfStand = .{};
    for (lights, [_]u2{ 1, 2, 2 }) |want, after| {
        const move = pressed(.light1, how);
        try t.expectEqual(want, move);
        const whole = ticks_of(strip_of(move).?, 0);
        try t.expectEqual(null, stands(move, how, true, whole - 1, 0));
        try t.expectEqual(how.count, stands(move, how, false, whole, 0).?);
        how.count = stands(move, how, true, whole, 0).?;
        try t.expectEqual(after, how.count);
    }
    try t.expectEqual(high_fall, pressed(.heavy, how));
    try t.expectEqual(0, stands(high_fall, how, true, ticks_of(.up_fall, 0) - 1, 0).?);
    try t.expectEqual(0, stands(rakes, .{ .count = 1 }, false, ticks_of(.last, 0), 0).?);
    try t.expectEqual(2, stands(rakes, .{}, true, ticks_of(.last, 0), 0).?);
}

test "every blow is out from the tick its strip lands it, at every level" {
    const t = std.testing;
    for (0..wolf_pack.levels) |gain| for (lights ++ falls ++ .{rakes}) |move| {
        const at = lands_at(strip_of(move).?, gain);
        try t.expectEqual(null, blow_at(move, at - 1, gain));
        try t.expect(blow_at(move, at, gain).?.round == falls_in(move));
        try t.expectEqual(null, blow_at(move, at + out_ticks, gain));
    };
    const first = ticks_of(.rear, 0) + lands_at(.swat1, 0);
    try t.expect(blow_at(rears, first, 0) != null and blow_at(rears, first - 1, 0) == null);
    try t.expect(blow_at(rears, first + ticks_of(.swat1, 0), 0) != null);
}
