//! the werewolf's tree: earth loads its roots, planted it falls as he strikes it, or he rides it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const WolfStand = @import("Stand.zig");
const acts = @import("acts.zig");

pub const sheet: wolf_pack.Sheet = .tree;
const Strips = wolf_pack.Of(sheet);

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 2,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = rolls, .let_go = rests },
        .heavy = .{ .tap = .heavy, .hold = climbs, .let_go = rides },
    },
};

/// light held: he rolls the ball of its roots before him
pub const rolls: combat.Move = .arm_light1;
const rests: combat.Move = .arm_light2;
/// he bites it at the foot and heaves it up
pub const takes: combat.Move = .arm_light3;
/// away from his tree he has his claws
pub const swipes: combat.Move = .arm_light4;
/// heavy: he plants it; at its foot he shoves it over; held he climbs it, let go it falls with him
pub const plants: combat.Move = .heavy;
pub const shoves: combat.Move = .arm_heavy1;
pub const climbs: combat.Move = .arm_heavy2;
pub const rides: combat.Move = .arm_heavy3;

/// the root end down before him, from his flank round low: by the lumps in the roots
const pounds = [_]combat.Move{ .light1, .stage1, .stage2, .stage3 };
const ploughs = [_]combat.Move{ .light2, .stage4, .stage5, .heavy2 };
const pound_strips = [pounds.len]Strips.Move{ .pound0, .pound1, .pound2, .pound3 };
const plough_strips = [ploughs.len]Strips.Move{ .plough0, .plough1, .plough2, .plough3 };

pub const Act = enum { rolls, rests, takes, swipes, plants, shoves, climbs, rides };
/// null: a blow with the root ball (struck) or no move of the tree
pub const act_of = acts.Of(Act, .init(.{
    .rolls = rolls,
    .rests = rests,
    .takes = takes,
    .swipes = swipes,
    .plants = plants,
    .shoves = shoves,
    .climbs = climbs,
    .rides = rides,
})).act;

/// a blow with the root ball: which, and the lumps in it
pub const Struck = struct { pound: bool, load: u2 };
pub fn struck(move: combat.Move) ?Struck {
    if (std.mem.indexOfScalar(combat.Move, &pounds, move)) |load| {
        return .{ .pound = true, .load = @intCast(load) };
    }
    const load = std.mem.indexOfScalar(combat.Move, &ploughs, move) orelse return null;
    return .{ .pound = false, .load = @intCast(load) };
}

/// the lumps its roots hold by level
pub const most = [wolf_pack.levels]u2{ 1, 2, 3 };

pub fn pressed(move: combat.Move, how: WolfStand) combat.Move {
    if (move == .light1) return switch (how.tree) {
        .held => if (how.turn == 1) ploughs[how.count] else pounds[how.count],
        .stands, .lies => takes,
        .away => swipes,
    };
    if (move != plants) return move;
    return switch (how.tree) {
        .held => plants,
        .stands => shoves,
        // from afar he tears another out of the ground
        .lies, .away => takes,
    };
}

/// after the pound the plough, anything else starts them over
pub fn next_turn(move: combat.Move) u2 {
    const blow = struck(move) orelse return 0;
    return if (blow.pound) 1 else 0;
}

pub fn holds(held: combat.Move, how: WolfStand) bool {
    return switch (how.tree) {
        .held => held == rolls,
        .stands => held == climbs,
        .lies, .away => false,
    };
}

/// ticks of the roll until the roots take a lump more, and of a stage in the crown
const roll_loads = 18;
const cling_stage = 16;
/// the lump a blow took is seen so many ticks after it lands
const loads_after = 2;

/// the lumps from tick `ticks` of a move on (on the tree: its stages), null: as before it
pub fn stands(move: combat.Move, how: WolfStand, _: bool, ticks: u32, gain: usize) ?u2 {
    const more = @min(how.count +| 1, most[gain]);
    if (struck(move)) |blow| {
        return if (ticks == lands_at(strip_of(blow), gain) + loads_after) more else null;
    }
    return switch (act_of(move) orelse return null) {
        .rolls => if (ticks > 0 and part_of(ticks, roll_loads).tick == 0) more else null,
        .plants => if (ticks == planted_at(gain) + loads_after) 0 else null,
        .takes => if (ticks == took_at) 0 else null,
        .climbs => blk: {
            if (ticks == 0) break :blk 0;
            const up = ticks_of(.climb, gain);
            if (ticks < up) break :blk null;
            const part = part_of(ticks - up, cling_stage);
            break :blk if (part.tick == 0) more else null;
        },
        .rides => if (ticks == rode_at(gain)) 0 else null,
        .rests, .swipes, .shoves => null,
    };
}

/// which stretch of `long` ticks a held move is in, and its tick there
const Part = struct { nth: u32, tick: u32 };
fn part_of(ticks: u32, long: u32) Part {
    var out: Part = .{ .nth = 0, .tick = ticks };
    // a hold goes on for a few dozen at most: cheaper than a divide
    while (out.tick >= long) : (out.nth += 1) out.tick -= long;
    return out;
}

/// the tick it stands in the ground, he strikes it, it lets go of him, the tree is in his teeth
pub fn planted_at(gain: usize) u16 {
    return lands_at(.plant, gain);
}
pub fn shoved_at(gain: usize) u16 {
    return lands_at(.shove, gain);
}
fn rode_at(gain: usize) u16 {
    return lands_at(.ride, gain);
}
pub const took_at = 8;

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, _: WolfStand, _: bool, ticks: u32, gain: usize) Pose {
    if (struck(move)) |blow| {
        const end: Strips.Move = if (blow.pound) .pound_end else .plough_end;
        return after(strip_of(blow), end, ticks, gain);
    }
    return switch (act_of(move) orelse return .{ .move = .idle, .tick = ticks }) {
        .rolls => blk: {
            const nose = ticks_of(.nose, gain);
            if (ticks < nose) break :blk .{ .move = .nose, .tick = ticks };
            const round = part_of(ticks - nose, ticks_of(.roll, gain));
            break :blk .{ .move = .roll, .tick = round.tick };
        },
        .rests => .{ .move = .roll_end, .tick = ticks },
        .takes => .{ .move = .take, .tick = ticks },
        // his claws' sheet has it (player/form/wolf.zig)
        .swipes => .{ .move = .idle, .tick = ticks },
        .plants => .{ .move = .plant, .tick = ticks },
        .shoves => after(.shove, .shove_end, ticks, gain),
        .climbs => blk: {
            const up = ticks_of(.climb, gain);
            if (ticks < up) break :blk .{ .move = .climb, .tick = ticks };
            const round = part_of(ticks - up, ticks_of(.cling, gain));
            break :blk .{ .move = .cling, .tick = round.tick };
        },
        .rides => after(.ride, .off, ticks, gain),
    };
}

// a strip, then the one that ends it
fn after(first: Strips.Move, end: Strips.Move, ticks: u32, gain: usize) Pose {
    const whole = ticks_of(first, gain);
    if (ticks < whole) return .{ .move = first, .tick = ticks };
    return .{ .move = end, .tick = ticks - whole };
}

fn strip_of(blow: Struck) Strips.Move {
    return if (blow.pound) pound_strips[blow.load] else plough_strips[blow.load];
}

/// what he shows out of a move with the tree in his mouth
pub fn stance(gait: wolf_pack.Gait, _: WolfStand) Strips.Move {
    return switch (gait) {
        inline else => |tag| @field(Strips.Move, @tagName(tag)),
    };
}

/// px round `ahead` px before his feet, `side` up and down
pub const Blow = struct { at: u16, ahead: i32, reach: i32, side: i32 };

/// px before his feet the ball of its roots comes down, and what it reaches round there
const ball_ahead = [3]i32{ 30, 32, 38 };
const pound_round = 15;
const pound_round_more = 5;
const blow_side = 13;
const roll_side = 12;
/// ticks a blow may meet from the one it lands on; the roll meets everybody anew after so many
const out_ticks = 4;
pub const roll_again = 12;

/// the blow whose ticks these are, null: none is out
pub fn blow_at(move: combat.Move, count: u2, ticks: u32, gain: usize) ?Blow {
    const ahead = ball_ahead[gain];
    if (move == rolls) {
        const from = ticks_of(.nose, gain);
        if (ticks < from) return null;
        // all from him to past the ball
        const half = @divTrunc(ahead + 8 + 2 * @as(i32, count), 2);
        return .{ .at = from, .ahead = half, .reach = half, .side = roll_side };
    }
    if (move == swipes) {
        const at = swiped_at(gain);
        if (ticks < at or ticks >= at + out_ticks) return null;
        return .{ .at = at, .ahead = 14, .reach = 14, .side = blow_side };
    }
    const blow = struck(move) orelse return null;
    const at = lands_at(strip_of(blow), gain);
    if (ticks < at or ticks >= at + out_ticks) return null;
    const round = pound_round + pound_round_more * @as(i32, blow.load);
    if (blow.pound) return .{ .at = at, .ahead = ahead, .reach = round, .side = blow_side };
    // all from him to the ball
    const half = @divTrunc(ahead + round, 2);
    return .{ .at = at, .ahead = half, .reach = half, .side = blow_side };
}

/// hp the falling tree takes by the lumps in its foot, a lump that flies off it by its size
pub fn fall_harm(load: usize, gain: usize) u16 {
    return @intCast(24 + 8 * load + 4 * gain);
}
pub const lump_harm = [3]u16{ 6, 8, 10 };
/// from so many lumps on it crushes, below it throws
pub const crushes_from = 2;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

fn table(comptime gain: usize) Moves {
    return .{
        .light1 = swung(.{ .pound = true, .load = 0 }, gain),
        .stage1 = swung(.{ .pound = true, .load = 1 }, gain),
        .stage2 = swung(.{ .pound = true, .load = 2 }, gain),
        .stage3 = swung(.{ .pound = true, .load = 3 }, gain),
        .light2 = swung(.{ .pound = false, .load = 0 }, gain),
        .stage4 = swung(.{ .pound = false, .load = 1 }, gain),
        .stage5 = swung(.{ .pound = false, .load = 2 }, gain),
        .heavy2 = swung(.{ .pound = false, .load = 3 }, gain),
        .arm_light1 = .{
            .windup = 0,
            .active = 1,
            .recover = 1,
            .cancel_from = 1,
            .cast = .none,
            .damage = 6 + 2 * gain,
            .poise = 1,
            .chain_from = 1,
            .knock = fixed.sub(2),
            .niche = .{ .walk = roll_pace, .steers = true },
        },
        .arm_light2 = .{
            .windup = 1,
            .active = 1,
            .recover = ticks_of(.roll_end, gain) - 2,
            .chain = .light1,
            .chain_from = 6,
            .cancel_from = 2,
        },
        .arm_light3 = .{
            .windup = took_at,
            .active = 1,
            .recover = ticks_of(.take, gain) - took_at - 1,
            .chain = .light1,
            .chain_from = ticks_of(.take, gain) - 8,
            .cancel_from = took_at + 2,
        },
        .arm_light4 = .{
            .windup = swiped_at(gain),
            .active = out_ticks,
            .recover = Claws.ticks(.light1, @intCast(gain + 1), .right) + 8 -
                swiped_at(gain) - out_ticks,
            .cast = .none,
            .damage = 8 + 2 * gain,
            .poise = 1,
            .stamina = 4,
            .chain = .light1,
            .chain_from = Claws.ticks(.light1, @intCast(gain + 1), .right),
            .cancel_from = swiped_at(gain) + out_ticks + 2,
        },
        // done by what stands there after it, not by a blade
        .heavy = .{
            .windup = holds_at,
            .active = planted_at(gain) + out_ticks - holds_at,
            .recover = ticks_of(.plant, gain) - planted_at(gain) - out_ticks,
            .damage = fall_harm(0, gain),
            .stamina = 8,
            .chain = .light1,
            .chain_from = planted_at(gain) + 10,
            .cancel_from = planted_at(gain) + 4,
        },
        .arm_heavy1 = .{
            .windup = shoved_at(gain),
            .active = 2,
            .recover = ticks_of(.shove, gain) + ticks_of(.shove_end, gain) - shoved_at(gain) - 2,
            .stamina = 6,
            .chain = .light1,
            .chain_from = shoved_at(gain) + 18,
            .cancel_from = shoved_at(gain) + 6,
        },
        .arm_heavy2 = .{ .windup = 0, .active = 1, .recover = 1, .cancel_from = 1 },
        .arm_heavy3 = .{
            .windup = rode_at(gain),
            .active = 1,
            .recover = ticks_of(.ride, gain) + ticks_of(.off, gain) - rode_at(gain) - 1,
            .stamina = 9,
            .invulnerable = true,
            .chain = .light1,
            .chain_from = ticks_of(.ride, gain) + ticks_of(.off, gain) - 6,
            .cancel_from = ticks_of(.ride, gain) + ticks_of(.off, gain) - 10,
        },
    };
}

// 81 px a second
const roll_pace = fixed.sub(1.35);
// a key held until here is a hold
const holds_at = 14;
// his claws' own swipe
const Claws = wolf_pack.Of(.claws);
fn swiped_at(gain: usize) u16 {
    return Claws.lands(.light1, @intCast(gain + 1), .right).?;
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
    heavy: Swing,
    heavy2: Swing,
    stage1: Swing,
    stage2: Swing,
    stage3: Swing,
    stage4: Swing,
    stage5: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    arm_light3: Swing,
    arm_light4: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
};

fn swung(blow: Struck, gain: usize) Swing {
    // no more lumps than the level's roots hold
    const has: Struck = .{ .pound = blow.pound, .load = @min(blow.load, most[gain]) };
    const strip = strip_of(has);
    const at = lands_at(strip, gain);
    const whole = ticks_of(strip, gain);
    const end = ticks_of(if (blow.pound) .pound_end else .plough_end, gain);
    const load: u16 = has.load;
    const damage: u16 = @intCast(if (blow.pound) 14 + 2 * gain else 17 + 2 * gain);
    return .{
        .windup = holds_at,
        .active = at + out_ticks - holds_at,
        .recover = whole + end - at - out_ticks,
        .cast = .none,
        .damage = damage + 5 * load,
        .poise = @intCast(if (blow.pound) 2 + load else 3 + load),
        .stamina = 6 + load,
        .knock = if (blow.pound) 0 else fixed.sub(2.4),
        .chain = .light1,
        .chain_from = whole,
        .cancel_from = at + out_ticks + 2,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .wolf_tree_swing_1,
    .hit = .wolf_tree_pounds1_1,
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

test "each blow puts a lump in the roots, the next one is the heavier of the other kind" {
    const t = std.testing;
    for (most, 0..) |full, gain| {
        var how: WolfStand = .{};
        for (0..6) |nth| {
            const move = pressed(.light1, how);
            const blow = struck(move).?;
            try t.expectEqual(Struck{ .pound = nth % 2 == 0, .load = how.count }, blow);
            const at = lands_at(strip_of(blow), gain) + loads_after;
            how.count = stands(move, how, false, at, gain).?;
            how.turn = if (blow.pound) 1 else 0;
        }
        try t.expectEqual(full, how.count);
    }
}

test "the keys go by where his tree is" {
    const t = std.testing;
    const wants = [_]struct { WolfStand.Tree, combat.Move, combat.Move }{
        .{ .held, .light1, plants },
        .{ .stands, takes, shoves },
        .{ .lies, takes, takes },
        .{ .away, swipes, takes },
    };
    for (wants) |want| {
        const how: WolfStand = .{ .tree = want[0] };
        try t.expectEqual(want[1], pressed(.light1, how));
        try t.expectEqual(want[2], pressed(plants, how));
        try t.expectEqual(want[0] == .held, holds(rolls, how));
        try t.expectEqual(want[0] == .stands, holds(climbs, how));
    }
}

test "up in the crown the stages come one by one, as many as the level has" {
    const t = std.testing;
    for (most, 0..) |full, gain| {
        var how: WolfStand = .{ .tree = .stands, .count = 1 };
        for (0..120) |tick| {
            how.count = stands(climbs, how, false, @intCast(tick), gain) orelse how.count;
            if (tick == 20) try t.expectEqual(0, how.count);
        }
        try t.expectEqual(full, how.count);
    }
}
