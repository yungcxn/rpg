//! The Load: a grave digger's shovel that is never empty; every light lays more on it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const acts = @import("../wolf/acts.zig");

pub const Strips = zombie_pack.Tables.Of(.shovel);
pub const Spade = zombie_pack.Tables.Of(.spade);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = hails, .hold_from = .light1, .let_go = stops },
        .heavy = .{ .tap = .heavy, .hold = whirls, .let_go = drives },
    },
};

/// light held: he shovels on, a hail of it, and does not look where it lands
pub const hails: combat.Move = .arm_light1;
pub const stops: combat.Move = .arm_light2;
/// heavy held: the load goes round with him, a stage a round; let go, all of it goes into the
/// ground ahead and a hill bursts out of it
pub const whirls: combat.Move = .arm_heavy1;
pub const drives: combat.Move = .arm_heavy2;

pub const Act = enum { scoops, hails, stops, flings, whirls, drives };
pub const act_of = acts.Of(Act, .init(.{
    .scoops = .light1,
    .hails = hails,
    .stops = stops,
    .flings = .heavy,
    .whirls = whirls,
    .drives = drives,
})).act;

/// earth, then bones in it, then a skull on top
pub const heap_most = 3;

/// px along the shaft its point is from his hand
const long = [levels]i32{ 41, 45, 50 };

pub const digs_at = Strips.lands(.light, 1, .right).?;
pub const lifts_at = 22;
pub const flings_at = Strips.lands(.heavy, 1, .right).?;
pub const drives_at = Strips.lands(.drive, 1, .right).?;
/// of a round of the hail
pub const tosses_at = Strips.lands(.hail, 1, .right).?;
const out_ticks = 6;

/// the blade itself is out: out of the ground under them, or over his shoulder down on them
pub fn strikes(move: combat.Move, ticks: u32) bool {
    const at: u16 = switch (act_of(move) orelse return false) {
        .scoops => lifts_at,
        .flings => flings_at - out_ticks + 2,
        .hails, .stops, .whirls, .drives => return false,
    };
    return ticks >= at and ticks < at + out_ticks;
}

/// px from his feet the blade reaches, ahead
pub fn reach(gain: usize) i32 {
    return long[gain];
}

/// what a scoop takes: more the more lies on it
pub fn scoop_damage(gain: usize, heap: u2) u16 {
    return ([levels]u16{ 9, 10, 11 })[gain] + 5 * @as(u16, heap);
}

/// a thing of the load in the air
pub const toss_harm = [_]u16{ 5, 7, 10 };
/// what goes round him, and the blade, a round
pub fn whirl_damage(gain: usize, round: u8) u16 {
    return ([levels]u16{ 7, 8, 9 })[gain] + 3 * @as(u16, @min(round, heap_most));
}

/// the hill's burst, by the stage let go at; the second push of the boards that fall out of it
pub fn hill_damage(gain: usize, stage: u2) u16 {
    return ([levels]u16{ 20, 23, 26 })[gain] + 7 * @as(u16, stage);
}
pub const boards_damage = 14;
pub const skull_damage = 12;

/// the hill: px half across, px high, ticks it stands
pub const hill = struct {
    pub const wide = [levels]i32{ 16, 20, 25 };
    pub const high = [levels]i32{ 19, 24, 31 };
    pub const stands = [levels]u16{ 120, 180, 240 };
    /// px ahead of him its middle is
    pub fn ahead(gain: usize) i32 {
        return 44 + 4 * @as(i32, @intCast(gain));
    }
    /// px past its foot the burst and the boards throw
    pub const throws = 21;
    pub const boards_throw = 15;
    /// what is as far as this down the ground looks like one to the side
    pub const seen_short = 0.6;
};

/// the whirl: he winds up, then it goes round place by place, 36 to a round, the first round slowly
pub const places = 36;
pub const winds = Strips.ticks(.spin_in, 1, .right);
const frame_ticks = 2;
const first_round = blk: {
    const steps = [_]u8{ 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3 };
    var out: [steps.len + 1]u8 = undefined;
    out[0] = 0;
    for (steps, 1..) |step, i| out[i] = out[i - 1] + step;
    if (out[steps.len] != places) @compileError("the first round does not close");
    break :blk out;
};
const later_step = 3;
const round_frames = places / later_step;
const first_ticks = frame_ticks * (first_round.len - 1);
const round_ticks = frame_ticks * round_frames;

/// places it has gone round him after `ticks` of the held heavy
pub fn gone_round(ticks: u32) u32 {
    const frame = (ticks -| winds) / frame_ticks;
    if (frame < first_round.len) return first_round[frame];
    return places + later_step * (frame + 1 - @as(u32, first_round.len));
}

pub fn rounds(ticks: u32) u32 {
    return gone_round(ticks) / places;
}

/// the place it is at behind him, from his right on, clockwise: there the whirl begins and ends
pub fn behind(dir: SheetStrip.Dir) u8 {
    return switch (dir) {
        .right => 18,
        .down => 27,
        .left => 0,
        .up => 9,
    };
}

/// where it is as it goes round
pub fn place(dir: SheetStrip.Dir, ticks: u32) u8 {
    return @intCast((behind(dir) + gone_round(ticks)) % places);
}

/// a held move ends at the end of one
pub fn round_over(move: combat.Move, ticks: u32) bool {
    return switch (act_of(move) orelse return true) {
        .hails => ticks > hail_ticks and (ticks - hail_ticks) % ticks_of(.hail) == 0,
        .whirls => ticks > winds and
            (ticks - winds) % frame_ticks == 0 and gone_round(ticks) % places == 0,
        .scoops, .stops, .flings, .drives => true,
    };
}
const hail_ticks = ticks_of(.hail_in);

pub const stages = [levels]u2{ 1, 2, 3 };

/// a round a stage
pub fn stage_of(ticks: u32, gain: usize) u2 {
    return @intCast(@min(stages[gain], rounds(ticks)));
}

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const Blow = struct {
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
    light1: Blow,
    roll_attack: Blow,
    sprint_attack: Blow,
    arm_light1: Blow,
    arm_light2: Blow,
    heavy: Blow,
    arm_heavy1: Blow,
    arm_heavy2: Blow,
};

fn table(comptime gain: usize) Moves {
    const scoop: Blow = .{
        .windup = lifts_at,
        .recover = ticks_of(.light) - lifts_at - out_ticks,
        .damage = scoop_damage(gain, 1),
        .poise = 1,
        .knock = fixed.sub(2),
        .stamina = 4,
        .chain = .light1,
        .chain_from = ticks_of(.light) - 8,
        .cancel_from = lifts_at + 8,
    };
    const held: Blow = .{
        .windup = 0,
        .active = 1,
        .recover = 1,
        .cast = .own,
        .cancel_from = 1,
        .niche = .{ .turns = true, .drain = 2 },
    };
    return .{
        .light1 = scoop,
        // never pressed: his keys name his moves
        .roll_attack = scoop,
        .sprint_attack = scoop,
        .arm_light1 = held,
        .arm_light2 = .{
            .windup = 0,
            .active = 1,
            .recover = ticks_of(.hail_end) - 1,
            .cast = .own,
            .chain = .light1,
            .chain_from = 4,
            .cancel_from = 1,
        },
        .heavy = .{
            .windup = flings_at - out_ticks + 2,
            .recover = ticks_of(.heavy) - flings_at - 2,
            .damage = 20 + 3 * gain,
            .poise = 3,
            .knock = fixed.sub(3),
            .stamina = 9,
            .chain = .light1,
            .chain_from = ticks_of(.heavy) - 14,
            .cancel_from = flings_at + 14,
        },
        .arm_heavy1 = held,
        .arm_heavy2 = .{
            .windup = drives_at,
            .recover = ticks_of(.drive) - drives_at - out_ticks,
            .cast = .own,
            .stamina = 6,
            .chain = .light1,
            .chain_from = ticks_of(.drive) - 10,
            .cancel_from = drives_at + 24,
        },
    };
}

/// a strip of his sheet and the tick in it: the shovel's own sheet runs by the same clock (test)
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, ticks: u32, dir: SheetStrip.Dir) Pose {
    return switch (act_of(move) orelse return .{ .move = .light, .tick = 0 }) {
        .scoops => last_of(.light, ticks),
        .flings => last_of(.heavy, ticks),
        .stops => last_of(.hail_end, ticks),
        .drives => last_of(.drive, ticks),
        .hails => if (ticks < hail_ticks)
            .{ .move = .hail_in, .tick = ticks }
        else
            .{ .move = .hail, .tick = (ticks - hail_ticks) % ticks_of(.hail) },
        .whirls => if (ticks < winds)
            .{ .move = .spin_in, .tick = ticks }
        else
            .{ .move = .spin, .tick = frame_ticks * @as(u32, place(dir, ticks)) },
    };
}

fn last_of(strip: Strips.Move, ticks: u32) Pose {
    return .{ .move = strip, .tick = @min(ticks, ticks_of(strip) - 1) };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: stand-ins, until his own are picked (zombie-sounds)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .thud };
pub const hit_sprays = Spray.none;

/// the strips run alike at every level and to every side (test)
pub fn ticks_of(strip: Strips.Move) u16 {
    return Strips.ticks(strip, 1, .right);
}

/// the shovel's strip of the same name
pub fn spade_of(strip: Strips.Move) Spade.Move {
    return switch (strip) {
        inline else => |own| @field(Spade.Move, @tagName(own)),
    };
}

test "shovel: his strips take as long at every level and to every side, its own with them" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |level| for (facings) |facing| {
        // the whirl is one picture a place, whichever way he looked
        if (move == .spin and facing != .right) continue;
        const own: u2 = @intCast(level);
        try t.expectEqual(ticks_of(move), Strips.ticks(move, own, facing));
        try t.expectEqual(ticks_of(move), Spade.ticks(spade_of(move), own, facing));
    };
    try t.expectEqual(frame_ticks * places, ticks_of(.spin));
}

test "shovel: the whirl closes each round behind him, a stage a round" {
    const t = std.testing;
    var last: u32 = 0;
    for (0..400) |tick| {
        const ticks: u32 = @intCast(tick);
        const gone = gone_round(ticks);
        try t.expect(gone >= last and gone - last <= later_step);
        last = gone;
        if (round_over(whirls, ticks)) try t.expectEqual(behind(.down), place(.down, ticks));
    }
    try t.expect(round_over(whirls, winds + first_ticks));
    try t.expect(round_over(whirls, winds + first_ticks + round_ticks));
    try t.expect(!round_over(whirls, winds + first_ticks + 2));
    try t.expectEqual(1, stage_of(winds + first_ticks, 2));
    try t.expectEqual(3, stage_of(winds + first_ticks + 5 * round_ticks, 2));
    try t.expectEqual(1, stage_of(winds + first_ticks + 5 * round_ticks, 0));
}

test "shovel: every tick of every move shows a frame" {
    for (std.enums.values(combat.Move)) |move| for (0..400) |tick| {
        const now = pose(move, @intCast(tick), .left);
        try std.testing.expect(now.tick < ticks_of(now.move));
    };
}
