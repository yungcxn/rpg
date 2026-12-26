//! Between Us: the door they shut against him, held between him and them; what strikes it dents it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const hp = @import("../../hp.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const door_dents = @import("../../../art/form/zombie/door_dents.zig");
const acts = @import("../wolf/acts.zig");

pub const Strips = zombie_pack.Tables.Of(.door);
pub const Slab = zombie_pack.Tables.Of(.doorslab);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = pushes, .hold_from = .light1, .let_go = shoves },
        .heavy = .{ .tap = .heavy, .hold = braces, .let_go = leaps },
    },
};

/// light held: he puts his head down and walks, who stands before the door goes with it; let go,
/// he throws them off it
pub const pushes: combat.Move = .arm_light1;
pub const shoves: combat.Move = .arm_light2;
/// heavy held: he braces himself behind it; let go, he goes down with it and every dent jumps out
pub const braces: combat.Move = .arm_heavy1;
pub const leaps: combat.Move = .arm_heavy2;
/// never pressed: a heavy blow from the front knocks the door over, onto him
pub const topples: combat.Move = .arm_heavy3;

pub const Act = enum { punches, pushes, shoves, drops, braces, leaps, topples };
pub const act_of = acts.Of(Act, .init(.{
    .punches = .light1,
    .pushes = pushes,
    .shoves = shoves,
    .drops = .heavy,
    .braces = braces,
    .leaps = leaps,
    .topples = topples,
})).act;

/// tall, wide: px
pub const size = [levels][2]i32{ .{ 28, 16 }, .{ 33, 20 }, .{ 40, 25 } };
/// px ahead of his feet it stands
pub fn gap(gain: usize) i32 {
    return 14 + @as(i32, @intCast(gain));
}
/// px on the screen of a px along the ground as he looks down or up
const seen_short = 0.62;

/// what a blow from the front leaves of itself in the wood, in hundredths of it (the user
/// 2026-12-25): a small one less, a heavy one that much more
pub const share = 30;
/// harder than this it knocks the door over
pub const holds_to = hp.heart;

pub const dents_most = door_dents.most;
/// ticks from carried to between them, as drawn; it hurries when he strikes
pub const takes: u8 = @intCast(ticks_of(.take1));
pub const hurries = 3;
/// ticks without a foe near till he puts it over his shoulder again, how near one is
pub const calm_after = 150;
pub const near = 110;

pub const punch_at = lands_at(.light);
pub const drop_at = lands_at(.heavy);
pub const leap_at = lands_at(.leap);
pub const shove_at = lands_at(.push_end);
pub const topple_at = lands_at(.topple);
/// ticks of the fist out of the gap
pub const fist_from = 12;

/// px from his feet the fist, and what he shoves off, reaches
pub fn punch_reach(gain: usize) i32 {
    return 28 + 2 * @as(i32, @intCast(gain));
}
pub fn shove_reach(gain: usize) i32 {
    return gap(gain) + 24;
}

/// the ground it falls on, his feet at `at`, he `gone` px ahead of where it stood
pub fn under(at: [2]i32, dir: SheetStrip.Dir, gain: usize, gone: i32) [4]i32 {
    const tall, const wide = size[gain];
    const past = 8;
    const from = gap(gain) - 4 - gone;
    const long = tall + 4 + past;
    const short_from = shortened(from);
    const short_long = shortened(long);
    const deep = shortened(wide) + past;
    return switch (dir) {
        .right => .{ at[0] + from, at[1] - @divTrunc(deep, 2), long, deep },
        .left => .{ at[0] - from - long, at[1] - @divTrunc(deep, 2), long, deep },
        .down => .{ at[0] - @divTrunc(wide, 2) - 3, at[1] + short_from, wide + 6, short_long },
        .up => .{
            at[0] - @divTrunc(wide, 2) - 3,
            at[1] - short_from - short_long,
            wide + 6,
            short_long,
        },
    };
}

/// px ahead of his feet the middle of it lies once it fell
pub fn middle(dir: SheetStrip.Dir, gain: usize, gone: i32) i32 {
    const far = gap(gain) + @divTrunc(size[gain][0], 2);
    return switch (dir) {
        .right, .left => far - gone,
        .down, .up => shortened(far) - gone,
    };
}

fn shortened(px: i32) i32 {
    return @intFromFloat(@round(@as(f32, @floatFromInt(px)) * seen_short));
}

/// what he does with it on that tick leaves it no shield: it lies on the ground
pub fn is_down(move: combat.Move, ticks: u32) bool {
    return switch (act_of(move) orelse return false) {
        .drops => ticks >= drop_at - 6 and ticks < ticks_of(.heavy) - 18,
        .leaps => ticks >= 8 and ticks < ticks_of(.leap) + 26,
        .punches, .pushes, .shoves, .braces, .topples => false,
    };
}

const out_ticks = 4;

/// the fist is out, or what he shoves goes: a blow of the blade's kind
pub fn strikes(move: combat.Move, ticks: u32) bool {
    const at = switch (act_of(move) orelse return false) {
        .punches => punch_at,
        .shoves => shove_at,
        .pushes, .drops, .braces, .leaps, .topples => return false,
    };
    return ticks >= at and ticks < at + out_ticks;
}

/// foes before the door as he pushes: what each takes, how often
pub const drags_harm = 4;
pub const drags_every = 24;

pub const stages = [levels]u2{ 1, 2, 3 };
const stage_ticks = 28;
const braces_by = 22;

/// the stage reached after `ticks` of bracing, 0: none yet
pub fn stage_of(ticks: u32, gain: usize) u2 {
    return @intCast(@min(stages[gain], (ticks + stage_ticks - braces_by) / stage_ticks));
}

/// who lies under it once he leapt, who the burst reaches: more a stage, more a dent
pub fn leap_damage(gain: usize, stage: u2, dents: u8) u16 {
    return leaps_harm[gain] + 6 * @as(u16, stage) + 4 * @as(u16, dents);
}
const leaps_harm = [levels]u16{ 22, 24, 26 };
/// px round the middle of it the dents reach as they jump out
pub fn burst_reach(gain: usize, dents: u8) i32 {
    return @divTrunc(size[gain][0], 2) + 18 + 9 * @as(i32, @max(1, dents));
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
    arm_heavy3: Blow,
};

fn table(comptime gain: usize) Moves {
    const more = 2 * gain;
    const punch: Blow = .{
        .windup = punch_at,
        .recover = ticks_of(.light) - punch_at - out_ticks,
        .damage = 15 + more,
        .poise = 1,
        .knock = fixed.sub(2.4),
        .stamina = 4,
        .chain = .light1,
        .chain_from = ticks_of(.light) - 4,
        .cancel_from = punch_at + 8,
    };
    const held: Blow = .{
        .windup = 0,
        .active = 1,
        .recover = 1,
        .cast = .own,
        .cancel_from = 1,
    };
    return .{
        .light1 = punch,
        // never pressed: his keys name his moves
        .roll_attack = punch,
        .sprint_attack = punch,
        .arm_light1 = blk: {
            var push = held;
            push.niche.drain = 2;
            break :blk push;
        },
        .arm_light2 = .{
            .windup = shove_at,
            .recover = ticks_of(.push_end) - shove_at - out_ticks,
            .damage = 14 + more,
            .poise = 2,
            .knock = fixed.sub(3.4),
            .chain = .light1,
            .chain_from = ticks_of(.push_end) - 8,
            .cancel_from = shove_at + 8,
        },
        .heavy = .{
            .windup = drop_at,
            .recover = ticks_of(.heavy) - drop_at - out_ticks,
            .cast = .own,
            .damage = 28 + 2 * more,
            .poise = 4,
            .stamina = 9,
            .chain = .light1,
            .chain_from = ticks_of(.heavy) - 8,
            .cancel_from = drop_at + 26,
        },
        .arm_heavy1 = held,
        .arm_heavy2 = .{
            .windup = leap_at,
            .recover = ticks_of(.leap) + ticks_of(.leap_end) - leap_at - out_ticks,
            .cast = .own,
            .damage = leaps_harm[gain],
            .poise = 6,
            .stamina = 6,
            .chain = .light1,
            .chain_from = ticks_of(.leap) + ticks_of(.leap_end) - 8,
            .cancel_from = ticks_of(.leap) + 28,
        },
        .arm_heavy3 = .{
            .windup = topple_at,
            .recover = ticks_of(.topple) + ticks_of(.topple_end) - topple_at - out_ticks,
            .cast = .own,
            .chain = .light1,
            .chain_from = ticks_of(.topple) + ticks_of(.topple_end) - 8,
            .cancel_from = ticks_of(.topple) + 18,
        },
    };
}

/// a strip of his sheet and the tick in it: the door's own sheet runs by the same clock (test)
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, ticks: u32) Pose {
    return switch (act_of(move) orelse return .{ .move = .light, .tick = 0 }) {
        .punches => last_of(.light, ticks),
        .drops => last_of(.heavy, ticks),
        .shoves => last_of(.push_end, ticks),
        .pushes => then_round(.push_in, .push, ticks),
        .braces => then_round(.held_in, .held, ticks),
        .leaps => one_then(.leap, .leap_end, ticks),
        .topples => one_then(.topple, .topple_end, ticks),
    };
}

fn last_of(strip: Strips.Move, ticks: u32) Pose {
    return .{ .move = strip, .tick = @min(ticks, ticks_of(strip) - 1) };
}

fn one_then(first: Strips.Move, second: Strips.Move, ticks: u32) Pose {
    const own = ticks_of(first);
    return if (ticks < own) .{ .move = first, .tick = ticks } else last_of(second, ticks - own);
}

fn then_round(into: Strips.Move, round: Strips.Move, ticks: u32) Pose {
    const own = ticks_of(into);
    if (ticks < own) return .{ .move = into, .tick = ticks };
    // floats: the release lib takes no runtime integer divide, exact for every tick of a hold
    const length: f64 = @floatFromInt(ticks_of(round));
    const over: f64 = @floatFromInt(ticks - own);
    return .{ .move = round, .tick = @intFromFloat(over - @floor(over / length) * length) };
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
fn lands_at(strip: Strips.Move) u16 {
    return Strips.lands(strip, 1, .right).?;
}

/// the door's strip of the same name
pub fn slab_of(strip: Strips.Move) Slab.Move {
    return switch (strip) {
        inline else => |own| @field(Slab.Move, @tagName(own)),
    };
}

test "door: his strips take as long at every level and to every side, the door's with them" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |level| for (facings) |facing| {
        const own: u2 = @intCast(level);
        try t.expectEqual(ticks_of(move), Strips.ticks(move, own, facing));
        try t.expectEqual(Strips.lands(move, 1, .right), Strips.lands(move, own, facing));
        const slab = slab_of(move);
        // how he carries it is one level's alone
        if (Slab.strip(slab, own, facing).count == 0) continue;
        try t.expectEqual(ticks_of(move), Slab.ticks(slab, own, facing));
    };
}

test "door: every tick of every move shows a frame, a blow is out on the one that lands it" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..400) |tick| {
        const now = pose(move, @intCast(tick));
        try t.expect(now.tick < ticks_of(now.move));
        const first = strikes(move, @intCast(tick)) and !strikes(move, @intCast(tick -| 1));
        if (first) try t.expectEqual(lands_at(now.move), now.tick);
    };
}

test "door: it falls ahead of him to every side, as far from his feet" {
    const t = std.testing;
    for (0..levels) |gain| {
        const right = under(.{ 0, 0 }, .right, gain, 0);
        const left = under(.{ 0, 0 }, .left, gain, 0);
        try t.expectEqual(right[0], -(left[0] + left[2]));
        const down = under(.{ 0, 0 }, .down, gain, 0);
        const up = under(.{ 0, 0 }, .up, gain, 0);
        try t.expectEqual(down[1], -(up[1] + up[3]));
        try t.expect(right[0] > 0 and down[1] > 0);
        const lies = middle(.right, gain, 0);
        try t.expect(lies > right[0] and lies < right[0] + right[2]);
    }
}
