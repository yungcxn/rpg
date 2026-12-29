//! It Keeps Coming: what he was chained with; he stops, what he drags does not

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const acts = @import("../wolf/acts.zig");

pub const Strips = zombie_pack.Tables.Of(.irons);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = hauls, .let_go = stops },
        .heavy = .{ .tap = .heavy, .hold = whirls, .hold_least = whirls_least, .let_go = lets_fly },
    },
};

/// light held: he runs and they run up behind him; let go he stops
pub const hauls: combat.Move = .arm_light1;
pub const stops: combat.Move = .arm_light2;
/// light while they lie ahead of him
pub const jerks_back: combat.Move = .arm_light3;
/// they are not done yet: they take him along, flat
pub const taken: combat.Move = .arm_light4;
/// heavy held: he turns with them, faster and faster
pub const whirls: combat.Move = .arm_heavy1;
pub const lets_fly: combat.Move = .arm_heavy2;

pub const Act = enum { jerks, jerks_back, hauls, stops, taken, slams, whirls, lets_fly };
pub const act_of = acts.Of(Act, .init(.{
    .jerks = .light1,
    .jerks_back = jerks_back,
    .hauls = hauls,
    .stops = stops,
    .taken = taken,
    .slams = .heavy,
    .whirls = whirls,
    .lets_fly = lets_fly,
})).act;

/// the iron leaves where it lies
pub const jerks_at = Strips.lands(.jerk, 1, .right).?;
pub const slams_at = Strips.lands(.heavy, 1, .right).?;
/// ticks the iron of the last level leaves him on his feet, then he comes along
pub const stop_takes_at = 22;
pub const fly_takes_at = 18;
const lies_till = 38;

/// px he runs for the iron to get a step hotter
pub const heats_every = 26;
/// half rounds do it too, by half a step
pub const whirl_heats = 0.5;
/// degrees he turns till it is at its fastest
pub const whirl_full = 540;
const whirls_least = 20;

/// what it does to who it meets, by its heat 0 to 3
pub fn jerk_damage(gain: usize, heat: u2) u16 {
    return ([levels]u16{ 9, 11, 13 })[gain] + 4 * @as(u16, heat);
}
/// a pass of the whirl, half a round
pub fn whirl_damage(gain: usize, heat: u2) u16 {
    return ([levels]u16{ 8, 9, 10 })[gain] + 2 * @as(u16, heat);
}
/// down at the chain's end: all of its heat goes into it
pub fn slam_damage(gain: usize, heat: u2) u16 {
    return ([levels]u16{ 18, 21, 24 })[gain] + 8 * @as(u16, heat);
}
pub fn fly_damage(gain: usize, heat: u2) u16 {
    return ([levels]u16{ 22, 26, 30 })[gain] + 6 * @as(u16, heat);
}
/// px past the iron itself the ground throws them
pub const slam_reach = 9;
pub const slam_more = 3;
pub const fly_reach = 16;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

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
    arm_light1: Blow,
    arm_light2: Blow,
    arm_light3: Blow,
    arm_light4: Blow,
    heavy: Blow,
    arm_heavy1: Blow,
    arm_heavy2: Blow,
};

fn table(comptime gain: usize) Moves {
    // the key still held by then goes on into the held one
    const winds = 12;
    const jerk: Blow = .{
        .windup = winds,
        .recover = ticks_of(.jerk) - winds - 1,
        .damage = jerk_damage(gain, 1),
        .poise = 1,
        .stamina = 4,
        .chain = .light1,
        .chain_from = jerks_at + 18,
        .cancel_from = jerks_at + 6,
    };
    return .{
        .light1 = jerk,
        // never pressed: his keys name his moves
        .roll_attack = jerk,
        .sprint_attack = jerk,
        .arm_light1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .niche = .{ .drain = 1, .walk = fixed.sub(28.0 / 18.0), .steers = true },
        },
        .arm_light2 = .{
            .windup = 0,
            .recover = ticks_of(.stop) - 1,
            .chain = .light1,
            .chain_from = 34,
            .cancel_from = 16,
        },
        .arm_light3 = jerk,
        .arm_light4 = .{
            .windup = 0,
            .recover = ticks_of(.taken) - 1,
            .chain = .light1,
            .chain_from = ticks_of(.taken) - 14,
            .cancel_from = lies_till + 6,
        },
        .heavy = .{
            .windup = winds,
            .recover = ticks_of(.heavy) - winds - 1,
            .damage = slam_damage(gain, 1),
            .poise = 3,
            .stamina = 9,
            .chain = .light1,
            .chain_from = ticks_of(.heavy) - 18,
            .cancel_from = slams_at + 40,
        },
        .arm_heavy1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .niche = .{ .drain = 2 },
        },
        .arm_heavy2 = .{
            .windup = 0,
            .recover = ticks_of(.letfly) - 1,
            .damage = fly_damage(gain, 1),
            .stamina = 5,
            .chain = .light1,
            .chain_from = ticks_of(.letfly) - 14,
            .cancel_from = 26,
        },
    };
}

/// a strip of his and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

/// what a picture of him needs to know besides the tick
pub const State = struct {
    /// the irons' level less one
    gain: u2,
    /// where about him they are
    place: u8,
};

pub fn pose(move: combat.Move, ticks: u32, state: State) Pose {
    return switch (act_of(move) orelse return .{ .move = .jerk, .tick = 0 }) {
        .jerks => last_of(.jerk, ticks),
        .jerks_back => last_of(.jerkback, ticks),
        .hauls => .{ .move = .haul, .tick = ticks % ticks_of(.haul) },
        .stops => last_of(.stop, ticks),
        .taken => last_of(.taken, ticks),
        // the wall is wide: he falls to his knees behind it
        .slams => last_of(if (state.gain == 2) .heavy3 else .heavy, ticks),
        .whirls => .{ .move = .round, .tick = 2 * @as(u32, state.place) },
        .lets_fly => last_of(.letfly, ticks),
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

test "irons: his strips take as long at every level and to every side" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |level| for (facings) |facing| {
        // turning with it is one picture a place, whichever way he looked
        if (move == .round and facing != .right) continue;
        try t.expectEqual(ticks_of(move), Strips.ticks(move, @intCast(level), facing));
    };
    try t.expectEqual(2 * 36, ticks_of(.round));
    try t.expectEqual(ticks_of(.heavy), ticks_of(.heavy3));
}

test "irons: every tick of every move shows a frame, the hotter the harder" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..levels) |gain| for (0..300) |tick| {
        const now = pose(move, @intCast(tick), .{ .gain = @intCast(gain), .place = 35 });
        try t.expect(now.tick < ticks_of(now.move));
    };
    for (0..levels) |gain| for (0..3) |heat| {
        const cold: u2 = @intCast(heat);
        try t.expect(jerk_damage(gain, cold) < jerk_damage(gain, cold + 1));
        try t.expect(slam_damage(gain, cold) > jerk_damage(gain, cold));
    };
}
