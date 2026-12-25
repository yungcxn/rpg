//! the ring: his pack circles him, his blows push foes out to its teeth

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const WolfStand = @import("Stand.zig");
const acts = @import("acts.zig");

pub const sheet: wolf_pack.Sheet = .ring;
/// out of a move he wears nothing: the bare body
pub const rest_sheet: wolf_pack.Sheet = .base;
const Strips = wolf_pack.Of(sheet);

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 3,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = shoves, .let_go = flings },
        .heavy = .{ .tap = barks, .hold = joins, .let_go = breaks },
    },
};

const lights = [_]combat.Move{ .light1, .light2, .light3 };
const light_strips = [lights.len]Strips.Move{ .light1, .light2, .light3 };
const light_ends = [lights.len]Strips.Move{ .light1_end, .light2_end, .light3_end };

/// light held: shoulder first he runs, small ones go along; let go they fly on
pub const shoves: combat.Move = .arm_light1;
pub const flings: combat.Move = .arm_light2;
/// heavy: one bark, he drops flat and they go over him
pub const barks: combat.Move = .heavy;
/// heavy held: he runs on the ring; let go he breaks out through its middle
pub const joins: combat.Move = .arm_heavy1;
pub const breaks: combat.Move = .arm_heavy2;

pub const Act = enum { shoves, flings, barks, joins, breaks };
/// null: a light
pub const act_of = acts.Of(Act, .init(.{
    .shoves = shoves,
    .flings = flings,
    .barks = barks,
    .joins = joins,
    .breaks = breaks,
})).act;

/// which of his lights it is, null: none
pub fn light_of(move: combat.Move) ?u2 {
    return @intCast(std.mem.indexOfScalar(combat.Move, &lights, move) orelse return null);
}

/// the closest step of the ring
pub const nearest = 3;
/// ticks he runs on it until it is a stage closer, the first stage comes sooner; most of them
const stage_ticks = 18;
const first_stage = 8;
const most_stages = [wolf_pack.levels]u2{ 1, 2, 3 };

/// the stages he has run on the ring by tick `ticks` of the move
pub fn stage_at(ticks: u32, gain: usize) u2 {
    const run = ticks -| (ticks_of(.join_in, gain) + first_stage);
    if (ticks < ticks_of(.join_in, gain) + first_stage) return 0;
    return @intCast(@min(1 + part_of(run, stage_ticks).nth, most_stages[gain]));
}

pub fn pressed(move: combat.Move, how: WolfStand) combat.Move {
    return if (move == .light1) lights[how.turn] else move;
}

/// what he shoves is at the rim: the key held on does no more
pub fn holds(_: combat.Move, how: WolfStand) bool {
    return !how.spent;
}

/// how close the ring is lies with the pack (system/weapon/Ring.zig)
pub fn stands(_: combat.Move, _: WolfStand, _: bool, _: u32, _: usize) ?u2 {
    return null;
}

const Part = struct { nth: u32, tick: u32 };
fn part_of(ticks: u32, long: u32) Part {
    var out: Part = .{ .nth = 0, .tick = ticks };
    // a hold goes on for a few dozen at most: cheaper than a divide
    while (out.tick >= long) : (out.nth += 1) out.tick -= long;
    return out;
}

/// ticks he lies flat while they go over him
const lies_ticks = [wolf_pack.levels]u16{ 28, 40, 54 };
/// the tick of the bark, he drops, he gets up
pub const barks_at = 10;
pub fn drops_at(gain: usize) u16 {
    return ticks_of(.bark, gain);
}
pub fn rises_at(gain: usize) u16 {
    return drops_at(gain) + ticks_of(.flat, gain) + lies_ticks[gain];
}

/// ticks he takes to be on the ring
pub const join_run_in = 18;

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, _: WolfStand, _: bool, ticks: u32, gain: usize) Pose {
    if (light_of(move)) |nth| return after(light_strips[nth], light_ends[nth], ticks, gain);
    return switch (act_of(move) orelse unreachable) {
        .shoves => rounds(.shove_in, .shove, ticks, gain),
        .joins => rounds(.join_in, .join, ticks, gain),
        .flings => .{ .move = .shove_end, .tick = ticks },
        .breaks => after(.out, .out_end, ticks, gain),
        .barks => blk: {
            if (ticks < drops_at(gain)) break :blk .{ .move = .bark, .tick = ticks };
            const up = rises_at(gain);
            if (ticks >= up) break :blk .{ .move = .flat_end, .tick = ticks - up };
            break :blk .{ .move = .flat, .tick = ticks - drops_at(gain) };
        },
    };
}

// a strip, then the one that ends it
fn after(first: Strips.Move, end: Strips.Move, ticks: u32, gain: usize) Pose {
    const whole = ticks_of(first, gain);
    if (ticks < whole) return .{ .move = first, .tick = ticks };
    return .{ .move = end, .tick = ticks - whole };
}

// a strip, then one that goes round
fn rounds(first: Strips.Move, round: Strips.Move, ticks: u32, gain: usize) Pose {
    const whole = ticks_of(first, gain);
    if (ticks < whole) return .{ .move = first, .tick = ticks };
    return .{ .move = round, .tick = part_of(ticks - whole, ticks_of(round, gain)).tick };
}

/// what he shows out of a move
pub fn stance(gait: wolf_pack.Gait, _: WolfStand) wolf_pack.Of(rest_sheet).Move {
    return switch (gait) {
        inline else => |tag| @field(wolf_pack.Of(rest_sheet).Move, @tagName(tag)),
    };
}

/// subpixels he goes ahead in tick `ticks` of a move drawn on the spot: his run in the shove
pub fn walks(move: combat.Move, ticks: u32, gain: usize) i32 {
    const from = ticks_of(.shove_in, gain);
    if (move != shoves or ticks < from) return 0;
    const run: i32 = @intCast(@min(ticks - from, shove_grows));
    return shove_pace + run * @divTrunc(shove_most - shove_pace, shove_grows);
}
const shove_pace = fixed.sub(0.6);
const shove_most = fixed.sub(1.8);
const shove_grows = 14;
/// the tick he runs at who is before him
pub fn shoves_from(gain: usize) u16 {
    return ticks_of(.shove_in, gain);
}

/// px round `ahead` px before his feet, `side` up and down
pub const Blow = struct { at: u16, ahead: i32, reach: i32, side: i32 };
const light_reach = [lights.len]i32{ 26, 26, 30 };
const light_side = 12;
/// ticks a light may meet from the one it lands on
const out_ticks = 4;
/// his claws through all in his way as he breaks out
const breaks_from = 12;
const breaks_until = 23;

/// the blow whose ticks these are, null: none is out
pub fn blow_at(move: combat.Move, ticks: u32, gain: usize) ?Blow {
    if (move == breaks) {
        if (ticks < breaks_from or ticks >= breaks_until) return null;
        return .{ .at = breaks_from, .ahead = 8, .reach = 16, .side = 15 };
    }
    const nth = light_of(move) orelse return null;
    const at = lands_at(light_strips[nth], gain);
    if (ticks < at or ticks >= at + out_ticks) return null;
    const half = @divTrunc(light_reach[nth], 2);
    return .{ .at = at, .ahead = half, .reach = half, .side = light_side };
}

/// hp a wolf's bite at the rim takes, one of the leaps over him, and his own claws breaking out
pub fn rim_harm(gain: usize) u16 {
    return @intCast(12 + 3 * gain);
}
pub fn leap_harm(gain: usize, near: usize) u16 {
    return @intCast(12 + 3 * gain + 3 * near);
}
fn breaks_harm(gain: usize) u16 {
    return @intCast(20 + 4 * gain);
}

/// bites of one bark after which a small foe is broken, by how close the ring was; `never_breaks`
/// where one wolf alone goes over him
pub fn breaks_after(gain: usize, near: usize) usize {
    return switch (gain) {
        0 => never_breaks,
        1 => if (near >= 2) 2 else 3,
        else => if (near >= 2) 1 else 2,
    };
}
const never_breaks = std.math.maxInt(usize);

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

fn table(comptime gain: usize) Moves {
    const lies = rises_at(gain);
    const out = ticks_of(.out, gain);
    return .{
        .light1 = light(0, 10 + 2 * gain, 1, 5, gain),
        .light2 = light(1, 11 + 2 * gain, 1, 5, gain),
        .light3 = light(2, 16 + 2 * gain, 3, 7, gain),
        .arm_light1 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1, .niche = held },
        .arm_light2 = .{
            .windup = 1,
            .active = 1,
            .recover = ticks_of(.shove_end, gain) - 2,
            .stamina = 5,
            .chain = .light1,
            .chain_from = 12,
            .cancel_from = 8,
        },
        // done by his wolves, not by a blade: the harm of one of their leaps
        .heavy = .{
            .damage = leap_harm(gain, 0),
            .windup = holds_at,
            .active = drops_at(gain) - holds_at,
            .recover = lies + ticks_of(.flat_end, gain) - drops_at(gain),
            .stamina = 9,
            .chain = .light1,
            .chain_from = lies + 6,
            .cancel_from = lies,
        },
        .arm_heavy1 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1, .niche = held },
        .arm_heavy2 = .{
            .windup = breaks_from,
            .active = breaks_until - breaks_from,
            .recover = out + ticks_of(.out_end, gain) - breaks_until,
            .cast = .none,
            .damage = breaks_harm(gain),
            .poise = 3,
            .stamina = 9,
            .invulnerable = true,
            .chain = .light1,
            .chain_from = out + 8,
            .cancel_from = out + 4,
        },
    };
}

// a key held until here is a hold
const holds_at = 14;
/// one stretch: it ends as soon as he is spent
const held: combat.Niche = .{ .turns = true };

const Swing = struct {
    windup: u16,
    active: u16,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    damage: u16 = 0,
    poise: u8 = 0,
    stamina: u16 = 0,
    // his strips say themselves how far he goes in them
    step: i32 = 0,
    invulnerable: bool = false,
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
    heavy: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn light(nth: usize, damage: u16, poise: u8, stamina: u16, gain: usize) Swing {
    const at = lands_at(light_strips[nth], gain);
    const whole = ticks_of(light_strips[nth], gain);
    return .{
        .windup = holds_at,
        .active = at + out_ticks - holds_at,
        .recover = whole + ticks_of(light_ends[nth], gain) - at - out_ticks,
        .cast = .none,
        .damage = damage,
        .poise = poise,
        .stamina = stamina,
        .chain = .light1,
        .chain_from = whole,
        .cancel_from = at + out_ticks + 2,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .wolf_ring_swing_1,
    .hit = .wolf_ring_strikes1_1,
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

test "his lights come in turn, the third reaches furthest and lands latest" {
    const t = std.testing;
    for (0..lights.len) |nth| {
        const move = pressed(.light1, .{ .turn = @intCast(nth) });
        try t.expectEqual(nth, light_of(move).?);
        const at = lands_at(light_strips[nth], 0);
        try t.expectEqual(null, blow_at(move, at - 1, 0));
        try t.expectEqual(light_reach[nth], 2 * blow_at(move, at, 0).?.reach);
    }
    try t.expectEqual(barks, pressed(barks, .{ .turn = 1 }));
}

test "on the ring the stages come one by one, as many as the level has" {
    const t = std.testing;
    for (most_stages, 0..) |most, gain| {
        var last: u2 = 0;
        for (0..200) |tick| {
            const stage = stage_at(@intCast(tick), gain);
            try t.expect(stage == last or stage == last + 1);
            last = stage;
        }
        try t.expectEqual(most, last);
        try t.expectEqual(0, stage_at(ticks_of(.join_in, gain), gain));
    }
}

test "he runs at them only once his shoulder is down, and no faster than his most" {
    const t = std.testing;
    try t.expectEqual(0, walks(shoves, shoves_from(0) - 1, 0));
    try t.expectEqual(shove_pace, walks(shoves, shoves_from(0), 0));
    try t.expect(walks(shoves, 200, 0) <= shove_most);
    try t.expectEqual(0, walks(joins, 40, 0));
}

test "the closer the ring was, the sooner a bite breaks" {
    const t = std.testing;
    for (1..wolf_pack.levels) |gain| {
        try t.expect(breaks_after(gain, nearest) < breaks_after(gain, 0));
        try t.expect(breaks_after(gain, nearest) <= breaks_after(gain - 1, nearest));
    }
}
