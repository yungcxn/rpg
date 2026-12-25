//! the werewolf's iron jaw: notches wound by what he bites, let off one by one or all in a leap

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const WolfStand = @import("Stand.zig");
const acts = @import("acts.zig");

pub const sheet: wolf_pack.Sheet = .jaw;
const Strips = wolf_pack.Of(sheet);

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 3,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = offs, .let_go = stops },
        .heavy = .{ .tap = .heavy, .hold = digs, .let_go = .heavy },
    },
};

/// light held: the spring lets a notch off and throws him, again and again; then he stands
pub const offs: combat.Move = .arm_light1;
pub const stops: combat.Move = .arm_light2;
/// heavy held: the jaw in the ground he winds a notch after the other
pub const digs: combat.Move = .arm_heavy1;

pub const Act = enum { aside, over, under, offs, stops, digs, leap0, leap1, leap2, leap3 };
pub const act_of = acts.Of(Act, .init(.{
    .aside = .light1,
    .over = .light2,
    .under = .light3,
    .offs = offs,
    .stops = stops,
    .digs = digs,
    .leap0 = .heavy,
    .leap1 = .arm_heavy2,
    .leap2 = .arm_heavy3,
    .leap3 = .arm_heavy4,
})).act;

const lights = [_]combat.Move{ .light1, .light2, .light3 };
/// the leap of as many notches
const leaps = [_]combat.Move{ .heavy, .arm_heavy2, .arm_heavy3, .arm_heavy4 };
const leap_strips = [leaps.len]Strips.Move{ .burst0, .burst1, .burst2, .burst3 };

/// notches it holds by level
pub const most = [wolf_pack.levels]u2{ 2, 3, 3 };

pub fn pressed(move: combat.Move, how: WolfStand) combat.Move {
    if (move == .light1) return lights[how.turn];
    return if (move == .heavy) leaps[how.count] else move;
}

/// a held key does nothing with a spring that is not wound
pub fn holds(held: combat.Move, how: WolfStand) bool {
    return held != offs or how.count > 0;
}

/// the notches of a leap, null: it is none
pub fn leapt(move: combat.Move) ?u2 {
    const at = std.mem.indexOfScalar(combat.Move, &leaps, move) orelse return null;
    return @intCast(at);
}

/// ticks a notch let off throws him, those the dig takes and each notch wound in it
pub const off_ticks = 20;
const dig_ticks = 14;
/// the tick of a light the notch it won snaps in
const won_at = 22;

/// the notches from tick `ticks` of a move on, null: as before it
pub fn stands(move: combat.Move, how: WolfStand, landed: bool, ticks: u32, gain: usize) ?u2 {
    return switch (act_of(move) orelse return null) {
        .aside, .over, .under => if (landed and ticks == won_at)
            @min(how.count +| 1, most[gain])
        else
            null,
        .offs => if (part_of(ticks, off_ticks).tick == 1) how.count -| 1 else null,
        .digs => blk: {
            // what he had he keeps: it winds on from there
            const part = part_of(ticks, dig_ticks);
            if (part.tick != 1 or part.nth <= how.count or part.nth > most[gain]) break :blk null;
            break :blk @intCast(part.nth);
        },
        .leap0, .leap1, .leap2, .leap3 => if (ticks == lands_at(strip_of(move).?, gain))
            0
        else
            null,
        .stops => null,
    };
}

/// a stretch of the held throws is over
pub fn round_over(ticks: u32) bool {
    return part_of(ticks, off_ticks).tick == 0;
}

/// which stretch of `long` ticks a held move is in, and its tick there
pub const Part = struct { nth: u32, tick: u32 };
pub fn part_of(ticks: u32, long: u32) Part {
    var out: Part = .{ .nth = 0, .tick = ticks };
    // a hold goes on for a few dozen at most: cheaper than a divide
    while (out.tick >= long) : (out.nth += 1) out.tick -= long;
    return out;
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, _: WolfStand, _: bool, ticks: u32, gain: usize) Pose {
    const act = act_of(move) orelse return .{ .move = .idle, .tick = ticks };
    switch (act) {
        .offs => return .{ .move = .off, .tick = part_of(ticks, off_ticks).tick },
        .digs => {
            const part = part_of(ticks, dig_ticks);
            const wound = @min(part.nth, most[gain]);
            const strips = [_]Strips.Move{ .dig, .dig1, .dig2, .dig3 };
            const tick = if (part.nth > wound) dig_ticks - 1 else part.tick;
            return .{ .move = strips[wound], .tick = tick };
        },
        .aside, .over, .under, .stops, .leap0, .leap1, .leap2, .leap3 => {},
    }
    const strip = strip_of(move).?;
    const whole = ticks_of(strip, gain);
    if (ticks < whole) return .{ .move = strip, .tick = ticks };
    return .{ .tick = ticks - whole, .move = switch (act) {
        .aside => .light1_end,
        .over => .light2_end,
        .under => .light3_end,
        .offs, .stops, .digs, .leap0, .leap1, .leap2, .leap3 => .idle,
    } };
}

fn strip_of(move: combat.Move) ?Strips.Move {
    if (leapt(move)) |notches| return leap_strips[notches];
    return switch (act_of(move) orelse return null) {
        .aside => .light1,
        .over => .light2,
        .under => .light3,
        .stops => .off_end,
        .offs, .digs, .leap0, .leap1, .leap2, .leap3 => null,
    };
}

/// what he shows out of a move
pub fn stance(gait: wolf_pack.Gait, _: WolfStand) Strips.Move {
    return switch (gait) {
        inline else => |tag| @field(Strips.Move, @tagName(tag)),
    };
}

/// px ahead of his feet and behind them, px to each side of the way he looks; `round`: that far
/// all around where the jaw shuts, `side` up and down
pub const Blow = struct { at: u16, reach: i32, back: i32 = 0, side: i32, round: bool = false };

const light_reach = [3]i32{ 30, 34, 42 };
const light_side = 14;
const off_reach = [3]i32{ 20, 23, 28 };
const off_back = 13;
const off_side = 12;
const leap_round = 12;
const leap_round_more = 7;
const leap_side = 16;
/// ticks a blow may meet from the one it lands on
const out_ticks = 4;

/// the blow whose ticks these are, null: none is out
pub fn blow_at(move: combat.Move, ticks: u32, gain: usize) ?Blow {
    if (move == offs) {
        const part = part_of(ticks, off_ticks);
        const at = lands_at(.off, gain);
        if (part.tick < at) return null;
        return .{ .at = at, .reach = off_reach[gain], .back = off_back, .side = off_side };
    }
    if (move == stops or move == digs) return null;
    const at = lands_at(strip_of(move) orelse return null, gain);
    if (ticks < at or ticks >= at + out_ticks) return null;
    if (leapt(move)) |notches| {
        const far = leap_round + leap_round_more * @as(i32, notches);
        return .{ .at = at, .reach = far, .side = leap_side, .round = true };
    }
    return .{ .at = at, .reach = light_reach[gain], .side = light_side };
}

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

fn table(comptime gain: usize) Moves {
    const more = 2 * gain;
    return .{
        .light1 = snap(.light1, 11 + more, 1, gain),
        .light2 = snap(.light2, 11 + more, 1, gain),
        .light3 = blk: {
            var out = snap(.light3, 15 + more, 2, gain);
            out.recover += last_rests;
            break :blk out;
        },
        .arm_light1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cancel_from = 1,
            .cast = .none,
            .damage = 14 + more,
            .poise = 2,
            .chain_from = 1,
            .knock = ([3]i32{ fixed.sub(1.8), fixed.sub(3), fixed.sub(3.6) })[gain],
            .niche = .{ .turns = true },
        },
        .arm_light2 = .{
            .windup = 1,
            .active = 1,
            .recover = ticks_of(.off_end, gain) - 2,
            .chain = .light1,
            .chain_from = 4,
            .cancel_from = 2,
        },
        .arm_heavy1 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1 },
        .heavy = leap(0, gain),
        .arm_heavy2 = leap(1, gain),
        .arm_heavy3 = leap(2, gain),
        .arm_heavy4 = leap(if (most[gain] > 2) 3 else 2, gain),
    };
}

// the jaw comes home over these after a light, the last of the three stands a moment longer
const home = 12;
const last_rests = 4;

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
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
    arm_heavy4: Swing,
};

fn snap(strip: Strips.Move, damage: u16, poise: u8, gain: usize) Swing {
    const at = lands_at(strip, gain);
    const whole = ticks_of(strip, gain);
    return .{
        .windup = at,
        .active = out_ticks,
        .recover = whole + home - at - out_ticks,
        .cast = .none,
        .damage = damage,
        .poise = poise,
        .stamina = 4,
        .chain = .light1,
        .chain_from = whole,
        .cancel_from = at + out_ticks + 2,
    };
}

// he crouches until he is off the ground: a heavy still held then digs instead
fn leap(notches: u16, gain: usize) Swing {
    const strip = leap_strips[notches];
    const off = Strips.leaps(strip, @intCast(gain + 1), .right).?;
    const at = lands_at(strip, gain);
    const damage: u16 = @intCast(16 + 2 * gain);
    return .{
        .windup = off,
        .active = at + out_ticks - off,
        .recover = ticks_of(strip, gain) - at - out_ticks,
        .cast = .none,
        .damage = damage + 12 * notches,
        .poise = @intCast(2 + notches),
        .stamina = 9,
        .knock = fixed.sub(3),
        .chain = .light1,
        .chain_from = ticks_of(strip, gain) - 6,
        .cancel_from = at + out_ticks + 6,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .wolf_jaw_swing_1,
    .hit = .wolf_jaw_bites1_1,
    .clink = .wolf_scrape,
};
pub const hit_sprays = Spray.none;

/// the strips run alike to every side
fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}

test "a light that lands winds a notch up to the level's most, one that misses none" {
    const t = std.testing;
    for (most, 0..) |full, gain| {
        var how: WolfStand = .{};
        for (0..5) |nth| {
            how.turn = @intCast(nth % 3);
            const move = pressed(.light1, how);
            try t.expectEqual(null, stands(move, how, false, won_at, gain));
            how.count = stands(move, how, true, won_at, gain).?;
        }
        try t.expectEqual(full, how.count);
        try t.expectEqual(leaps[full], pressed(.heavy, how));
        try t.expect(holds(offs, how) and !holds(offs, .{}) and holds(digs, .{}));
    }
}

test "held light lets a notch off each throw, held heavy winds one each stretch, all it holds" {
    const t = std.testing;
    var how: WolfStand = .{ .count = 3 };
    for (0..3 * off_ticks) |tick| {
        how.count = stands(offs, how, false, @intCast(tick), 1) orelse how.count;
    }
    try t.expectEqual(0, how.count);
    for (most, 0..) |full, gain| {
        how.count = 1;
        for (0..2 * dig_ticks) |tick| {
            how.count = stands(digs, how, false, @intCast(tick), gain) orelse how.count;
        }
        try t.expectEqual(1, how.count);
        for (0..200) |tick| {
            how.count = stands(digs, how, false, @intCast(tick), gain) orelse how.count;
        }
        try t.expectEqual(full, how.count);
        const at = pose(digs, how, false, 200, gain);
        try t.expectEqual(@as(Pose, .{ .move = if (full == 2) .dig2 else .dig3, .tick = 13 }), at);
    }
}

test "the held moves' stretches are as long as their strips, to every side" {
    const t = std.testing;
    for (0..wolf_pack.levels) |gain| for (std.enums.values(wolf_pack.Facing)) |facing| {
        const level: u2 = @intCast(gain + 1);
        try t.expectEqual(off_ticks, Strips.ticks(.off, level, facing));
        for ([_]Strips.Move{ .dig, .dig1, .dig2 }) |strip| {
            try t.expectEqual(dig_ticks, Strips.ticks(strip, level, facing));
        }
    };
}
