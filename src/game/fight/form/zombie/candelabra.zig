//! Burning Down: his standing candelabra; felled, swept round, torn up, pushed on, rammed, drawn up

const std = @import("std");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const acts = @import("../wolf/acts.zig");

const Tables = zombie_pack.Tables;
pub const Strips = Tables.Of(.candle);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = pushes },
        .heavy = .{ .tap = .heavy, .hold = draws, .let_go = lights_up },
    },
};

/// light as it lies: low round over the grass, he is the post it turns on
pub const sweeps: combat.Move = .arm_light1;
/// light again: up with it, and every fire that lies there goes up as well
pub const tears: combat.Move = .arm_light2;
/// light with a big one ahead: it falls on him, he holds it half way
pub const fells_big: combat.Move = .arm_light3;
/// light again: his weight on the foot end, it grinds down on him
pub const grinds: combat.Move = .arm_light4;
/// light held: he pushes on, it leans ahead, fires run before it
pub const pushes: combat.Move = .whirl;
/// heavy held: the wax flows back up from grass and foes
pub const draws: combat.Move = .arm_heavy1;
pub const lights_up: combat.Move = .arm_heavy2;

pub const Act = enum { fells, sweeps, tears, fells_big, grinds, pushes, rams, draws, lights_up };
pub const act_of = acts.Of(Act, .init(.{
    .fells = .light1,
    .sweeps = sweeps,
    .tears = tears,
    .fells_big = fells_big,
    .grinds = grinds,
    .pushes = pushes,
    .rams = .heavy,
    .draws = draws,
    .lights_up = lights_up,
})).act;

/// the tick it lies, on the grass or on a big one: a stop in the blow holds it there, all down
pub const falls_at = tick_of(.fell, .falls) + falls_late;
pub const falls_on_big_at = tick_of(.fellb, .falls) + falls_late;
pub const grinds_at = tick_of(.grind, .grinds);
pub const rams_at = tick_of(.ram, .falls) + rams_late;
/// it goes round low from this tick on
pub const sweeps_from = 18;
/// torn up: it leaves the grass, the fires go up with it, it stands
pub const tears_from = 18;
pub const goes_up_at = 24;
pub const torn_up_at = 46;
// it is there on the second tick of a frame; rammed, its head is down a frame after his weight
const falls_late = 1;
const rams_late = 3;

/// level 3: ticks the wheel is off its trunk, there and back
pub const wheel_ticks = 52;
/// ticks he lies on its shaft before he hauls it up again
fn felled_ticks(gain: usize) u16 {
    const rolls = falls_at + wheel_ticks + 2;
    return if (gain == 2) @max(rolls, ticks_of(.fell)) else ticks_of(.fell);
}
/// his iron hand has turned it to his other side: he looks there from this tick on
pub const swept_at = ticks_of(.sweep);
/// till so many ticks of hauling it up the next light goes on from where it lies
pub const lies_on = 12;

/// what lies ahead of its foot is met by it, px of the ground: beyond its head, to a side
pub const falls_past = 14;
pub const falls_aside = 22;
/// how near ahead a big one stops it
pub const big_near = 60;

/// what is left of the candles after a blow, and what never burns down
pub const cost = 0.22;
pub const push_cost = 0.18;
pub const least = 0.12;
pub fn burnt(left: f64, by: f64) f64 {
    return @max(least, left - by);
}
/// left alone so many ticks it draws its own wax up again, in so many
pub const grows_after = 240;
pub const grows_in = 160;

/// ticks from one row of fires to the next while he pushes; the first as it leans ahead
pub const push_every = 48;
pub const push_first = 16;

/// ticks the wax needs to be all back up, from the shortest candles on
pub const draw_ticks = [levels]u16{ 76, 68, 60 };
/// foes it draws at, px off
pub const draws_most = [levels]u8{ 2, 3, 4 };
pub const draws_near = [levels]f64{ 80, 95, 110 };

/// stacks of burning a blow leaves
pub const stacks = [levels]u3{ 1, 2, 3 };

// hotter the shorter its candles are, `hot`: 0 to 1
fn with_heat(plain: u16, more: f64, hot: f64) u16 {
    return plain + @as(u16, @intFromFloat(@round(more * hot)));
}
pub fn fell_damage(gain: usize, hot: f64) u16 {
    return with_heat(([levels]u16{ 14, 16, 18 })[gain], 7, hot);
}
pub fn sweep_damage(gain: usize, hot: f64) u16 {
    return with_heat(([levels]u16{ 11, 12, 13 })[gain], 6, hot);
}
pub fn tear_damage(gain: usize, hot: f64) u16 {
    return with_heat(([levels]u16{ 14, 15, 17 })[gain], 8, hot);
}
pub fn ram_damage(gain: usize, hot: f64) u16 {
    return with_heat(([levels]u16{ 16, 18, 20 })[gain], 22, hot);
}
/// a lump that flew on, the wheel as it rolls, a fire that runs ahead of it
pub const drop_harm = [levels]u16{ 5, 6, 7 };
pub const wheel_harm = [levels]u16{ 8, 9, 10 };
pub const fire_harm = [levels]u16{ 6, 7, 8 };
/// a lump that sticks to him, each time it bites
pub const lump_harm = 2;
/// as it is lit again: by how much wax came back, 0 to 1
pub fn lit_damage(gain: usize, drawn: f64) u16 {
    return with_heat(([levels]u16{ 4, 5, 6 })[gain], 12, drawn);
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
    arm_light1: Blow,
    arm_light2: Blow,
    arm_light3: Blow,
    arm_light4: Blow,
    whirl: Blow,
    heavy: Blow,
    arm_heavy1: Blow,
    arm_heavy2: Blow,
};

fn table(comptime gain: usize) Moves {
    const first = felled(felled_ticks(gain), fell_damage(gain, 0), 6);
    return .{
        .light1 = first,
        // never pressed: his keys name his moves
        .roll_attack = first,
        .sprint_attack = first,
        .arm_light1 = felled(swept_at, sweep_damage(gain, 0), 6),
        .arm_light2 = .{
            .windup = winds,
            .recover = ticks_of(.tear) - winds - 1,
            .damage = tear_damage(gain, 0),
            .poise = 3,
            .stamina = 7,
            .chain = .light1,
            .chain_from = ticks_of(.tear) - 10,
            .cancel_from = ticks_of(.tear) - 16,
        },
        .arm_light3 = felled(ticks_of(.fellb), fell_damage(gain, 0), 6),
        .arm_light4 = felled(ticks_of(.grind), fell_damage(gain, 0), 7),
        .whirl = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .damage = fire_harm[gain],
        },
        .heavy = .{
            .windup = winds,
            .recover = ticks_of(.ram) - winds - 1,
            .damage = ram_damage(gain, 0),
            .poise = 5,
            .stamina = 10,
            .chain = .light1,
            .chain_from = ticks_of(.ram) - 12,
            .cancel_from = ticks_of(.ram) - 18,
        },
        .arm_heavy1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .damage = lit_damage(gain, 0),
            .niche = .{ .turns = true },
        },
        .arm_heavy2 = .{
            .windup = 0,
            .recover = ticks_of(.draw2) - 1,
            .chain = .light1,
            .chain_from = ticks_of(.draw2) - 4,
            .cancel_from = ticks_of(.draw2) - 6,
        },
    };
}

// it lies there `lies` ticks into the move, then he hauls it up again
fn felled(comptime lies_from: u16, comptime damage: u16, comptime stamina: u16) Blow {
    return .{
        .windup = winds,
        .recover = lies_from + ticks_of(.up) - winds - 1,
        .damage = damage,
        .poise = 2,
        .stamina = stamina,
        .chain = .light1,
        .chain_from = lies_from,
        .cancel_from = lies_from + ticks_of(.up) - 12,
    };
}

/// ticks into `act` he begins to haul it up, null: it ends upright by itself
pub fn hauls_from(act: Act, gain: usize) ?u16 {
    return switch (act) {
        .fells => felled_ticks(gain),
        .sweeps => swept_at,
        .fells_big => ticks_of(.fellb),
        .grinds => ticks_of(.grind),
        .tears, .pushes, .rams, .draws, .lights_up => null,
    };
}

/// a strip of his and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

/// `on_big`: it lies on a big one's back, not in the grass
pub fn pose(move: combat.Move, ticks: u32, gain: usize, on_big: bool) Pose {
    const act = act_of(move) orelse return .{ .move = .idle, .tick = 0 };
    if (hauls_from(act, gain)) |from| if (ticks >= from) {
        const lay_on_big = act == .fells_big or act == .grinds;
        return last_of(if (lay_on_big) .upb else .up, ticks - from);
    };
    return switch (act) {
        .fells => last_of(.fell, ticks),
        .sweeps => last_of(.sweep, ticks),
        .tears => last_of(if (on_big) .tearb else .tear, ticks),
        .fells_big => last_of(.fellb, ticks),
        .grinds => last_of(.grind, ticks),
        .pushes => if (ticks < ticks_of(.push1))
            .{ .move = .push1, .tick = ticks }
        else
            .{ .move = .push, .tick = (ticks - ticks_of(.push1)) % ticks_of(.push) },
        .rams => last_of(.ram, ticks),
        .draws => if (ticks < ticks_of(.draw1))
            .{ .move = .draw1, .tick = ticks }
        else
            .{ .move = .draw, .tick = (ticks - ticks_of(.draw1)) % ticks_of(.draw) },
        .lights_up => last_of(.draw2, ticks),
    };
}

fn last_of(strip: Strips.Move, ticks: u32) Pose {
    return .{ .move = strip, .tick = @min(ticks, ticks_of(strip) - 1) };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .nail_candelabra_sweep_1, .hit = .nail_candelabra_hit_1 };
pub const hit_sprays = Spray.none;

/// the strips run alike at every level and to every side (test)
pub fn ticks_of(strip: Strips.Move) u16 {
    return Strips.ticks(strip, 1, .right);
}

// the tick a frame with that word begins on
fn tick_of(comptime move: Strips.Move, comptime word: Strips.Hit) u16 {
    comptime {
        return word_at(move, .right, word).?;
    }
}

fn word_at(move: Strips.Move, facing: @import("form_pack").Facing, word: Strips.Hit) ?u16 {
    const strip = Strips.strip(move, 1, facing);
    var ticks: u16 = 0;
    for (Tables.frames[strip.first..][0..strip.count]) |*frame| {
        if (Strips.blow(frame) == word) return ticks;
        ticks += frame.ticks;
    }
    return null;
}

test "candelabra: his strips take as long at every level and to every side, and strike alike" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |level| for (facings) |facing| {
        try t.expectEqual(ticks_of(move), Strips.ticks(move, @intCast(level), facing));
    };
    for (facings) |facing| {
        try t.expectEqual(falls_at, word_at(.fell, facing, .falls).? + falls_late);
        try t.expectEqual(falls_on_big_at, word_at(.fellb, facing, .falls).? + falls_late);
        try t.expectEqual(grinds_at, word_at(.grind, facing, .grinds));
        try t.expectEqual(rams_at, word_at(.ram, facing, .falls).? + rams_late);
    }
    try t.expectEqual(ticks_of(.up), ticks_of(.upb));
    try t.expectEqual(ticks_of(.tear), ticks_of(.tearb));
}

test "candelabra: every tick of every move shows a frame" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..levels) |gain| for (0..300) |tick| {
        for ([_]bool{ false, true }) |on_big| {
            const now = pose(move, @intCast(tick), gain, on_big);
            try t.expect(now.tick < ticks_of(now.move));
        }
    };
}

test "candelabra: it burns down blow by blow, never away, and shorter it is hotter" {
    const t = std.testing;
    var left: f64 = 1;
    for (0..3) |_| {
        const shorter = burnt(left, cost);
        try t.expect(shorter < left);
        try t.expect(ram_damage(0, 1 - shorter) > ram_damage(0, 1 - left));
        left = shorter;
    }
    for (0..5) |_| left = burnt(left, cost);
    try t.expectEqual(least, left);
}
