//! Turned Under: his plough; it leaps up behind him, is dragged on, then the wheat shoots up

const std = @import("std");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const acts = @import("../wolf/acts.zig");

const Tables = zombie_pack.Tables;
pub const Strips = Tables.Of(.plough);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = pulls, .let_go = lets_go },
        .heavy = .{ .tap = .heavy, .hold = hauls, .let_go = bursts },
    },
};

/// light held: he leans on the rope and walks, a long furrow opens behind him
pub const pulls: combat.Move = .whirl;
pub const lets_go: combat.Move = .arm_light1;
/// heavy held: he hauls at it, the ears press against the earth from below; let go they burst out
pub const hauls: combat.Move = .arm_heavy1;
pub const bursts: combat.Move = .arm_heavy2;

pub const Act = enum { tears, pulls, lets_go, stamps, hauls, bursts };
pub const act_of = acts.Of(Act, .init(.{
    .tears = .light1,
    .pulls = pulls,
    .lets_go = lets_go,
    .stamps = .heavy,
    .hauls = hauls,
    .bursts = bursts,
})).act;

/// his weight in the rope: by then it lies at the rope's end behind him
pub const taut_ticks = 16;
/// it leaps up to him, ticks it takes, ticks till it is out of the ground again
pub const leaps_at = Strips.lands(.light, 1, .right).?;
pub const leap_ticks = 16;
pub const rises = 16;
/// ticks of his leaning into the rope the tap's wind up has shown already as he goes on into it
const leant = 4;
/// of the held one it goes from there on
pub const drags_from = ticks_of(.pull1) - leant;
/// his heel, and his fists, are in the earth
pub const stamps_at = Strips.lands(.stamp, 1, .right).? + 1;
pub const bursts_at = Strips.lands(.burst, 1, .right).? + 1;

/// px of the ground from him to it as it has come up to him: from the front and behind further, it
/// would hide him; dragged on it stays so far off at least
pub const Gap = struct { across: f64 = 17, down: f64 = 30, up: f64 = 36 };
pub const gap: Gap = .{};
pub const drag_gap = 22;
/// px he goes till it has caught up with him, dragged on
pub const catches_up = [levels]f64{ 58, 58, 30 };
/// the third one is heavy: he treads as much slower
pub const pace = [levels]f64{ 1, 1, 0.8 / 1.5 };
/// px a tick he goes, dragging it on
pub const drags_px = 0.75;

/// ticks of the hold a stage takes, and how many there are
pub const stage_ticks = 24;
pub const stages = [levels]u2{ 2, 2, 3 };
pub fn stage(ticks: u32, gain: usize) u2 {
    return @intCast(std.math.clamp(ticks / stage_ticks, 1, @as(u32, stages[gain])));
}

/// px of the ground beside the share in which it turns somebody under
pub const turns_under = [levels]f64{ 9, 9, 17 };
/// ticks who fell into the bare furrow lies there
pub const lies = 52;
/// ticks a furrow stays, bare or grown
pub const stands = [levels]u32{ 240, 360, 480 };
/// stacks of the stun the wheat gives, half a second each
pub const stacks = [levels]u3{ 2, 3, 3 };

pub fn tear_damage(gain: usize) u16 {
    return ([levels]u16{ 6, 7, 8 })[gain];
}
/// what the wheat does as it shoots up under somebody; `held`: the stage let go at, 0: a tap
pub fn wheat_damage(gain: usize, held: u2) u16 {
    return ([levels]u16{ 18, 20, 23 })[gain] + 8 * @as(u16, held);
}

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

/// the key still held by then goes on into the held one
const winds = 12;

const Blow = struct {
    windup: u16,
    active: u16 = 1,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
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
    whirl: Blow,
    arm_light1: Blow,
    heavy: Blow,
    arm_heavy1: Blow,
    arm_heavy2: Blow,
};

fn table(comptime gain: usize) Moves {
    const tears: Blow = .{
        .windup = winds,
        .recover = ticks_of(.light) - winds - 1,
        .damage = tear_damage(gain),
        .poise = 1,
        .stamina = 6,
        .chain = .light1,
        // it lies there, he may stamp at once
        .chain_from = leaps_at + leap_ticks,
        .cancel_from = leaps_at + leap_ticks,
    };
    return .{
        .light1 = tears,
        // never pressed: his keys name his moves
        .roll_attack = tears,
        .sprint_attack = tears,
        .whirl = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .damage = tear_damage(gain),
            .niche = .{ .drain = 1 },
        },
        .arm_light1 = .{
            .windup = 0,
            .recover = ticks_of(.pull2) - 1,
            .chain = .light1,
            .chain_from = 2,
            .cancel_from = 2,
        },
        .heavy = .{
            .windup = winds,
            .recover = ticks_of(.stamp) - winds - 1,
            .damage = wheat_damage(gain, 0),
            .poise = 4,
            .stamina = 9,
            .chain = .light1,
            .chain_from = ticks_of(.stamp) - 20,
            .cancel_from = ticks_of(.stamp) - 24,
        },
        .arm_heavy1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .damage = wheat_damage(gain, 1),
            .niche = .{ .drain = 1 },
        },
        .arm_heavy2 = .{
            .windup = 0,
            .recover = ticks_of(.burst) - 1,
            .chain = .light1,
            .chain_from = ticks_of(.burst) - 24,
            .cancel_from = ticks_of(.burst) - 28,
        },
    };
}

/// a strip of his and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, ticks: u32, gain: usize) Pose {
    return switch (act_of(move) orelse return .{ .move = .idle, .tick = 0 }) {
        .tears => last_of(.light, ticks),
        .pulls => if (ticks < drags_from)
            .{ .move = .pull1, .tick = ticks + leant }
        else
            .{ .move = .pull, .tick = trodden(ticks - drags_from, gain) % round },
        .lets_go => last_of(.pull2, ticks),
        .stamps => last_of(.stamp, ticks),
        .hauls => last_of(if (stages[gain] == 3) .haul3 else .haul2, ticks),
        .bursts => last_of(.burst, ticks),
    };
}
const round = ticks_of(.pull);

fn trodden(ticks: u32, gain: usize) u32 {
    return @intFromFloat(@as(f64, @floatFromInt(ticks)) * pace[gain]);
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

test "plough: his strips take as long at every level and to every side, and strike alike" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |own| for (facings) |facing| {
        const level: u2 = @intCast(own);
        try t.expectEqual(ticks_of(move), Strips.ticks(move, level, facing));
        try t.expectEqual(Strips.lands(move, 1, .right), Strips.lands(move, level, facing));
    };
    try t.expect(taut_ticks <= leaps_at and leaps_at + leap_ticks < ticks_of(.light));
}

test "plough: every tick of every move shows a frame, the third one is trodden slower" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..levels) |gain| for (0..400) |tick| {
        const now = pose(move, @intCast(tick), gain);
        try t.expect(now.tick < ticks_of(now.move));
    };
    const later = drags_from + 28;
    try t.expect(pose(pulls, later, 2).tick < pose(pulls, later, 0).tick);
}

test "plough: a stage is reached as its ticks are over, the last one waits" {
    const t = std.testing;
    try t.expectEqual(1, stage(0, 0));
    try t.expectEqual(2, stage(2 * stage_ticks, 0));
    try t.expectEqual(2, stage(500, 1));
    try t.expectEqual(3, stage(500, 2));
    for (0..levels) |gain| for (1..4) |held| {
        const own: u2 = @intCast(held);
        try t.expect(wheat_damage(gain, own) > wheat_damage(gain, own - 1));
    };
}
