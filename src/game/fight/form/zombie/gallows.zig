//! Room on the Rope: his gallows; a noose each light, all who hang there swung, thrown, run out

const std = @import("std");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const acts = @import("../wolf/acts.zig");

const Tables = zombie_pack.Tables;
pub const Strips = Tables.Of(.gallows);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = sways, .let_go = steadies },
        .heavy = .{ .tap = .heavy, .hold = runs_out, .let_go = takes_home },
    },
};

/// light held, or pressed with no room left: he swings all that hang there, to and fro
pub const sways: combat.Move = .arm_light1;
pub const steadies: combat.Move = .arm_light2;
/// light again with a big one in a noose: he throws himself back, it comes a step
pub const drags: combat.Move = .arm_light3;
/// the next noose, faster
pub const throws_again: combat.Move = .arm_light4;
/// heavy held: the same throw, then the post stands and the dead one runs out on its rope
pub const runs_out: combat.Move = .arm_heavy1;
pub const takes_home: combat.Move = .arm_heavy2;

pub const Act = enum { nooses, nooses_again, drags, sways, steadies, rounds, runs_out, takes_home };
pub const act_of = acts.Of(Act, .init(.{
    .nooses = .light1,
    .nooses_again = throws_again,
    .drags = drags,
    .sways = sways,
    .steadies = steadies,
    .rounds = .heavy,
    .runs_out = runs_out,
    .takes_home = takes_home,
})).act;

/// room beside the dead one, by level
pub const room = [levels]u2{ 1, 2, 3 };
/// px along the arm each noose is tied, px of rope it hangs by
pub const Place = struct { spot: f64, long: f64 };
pub const place = [levels][3]Place{
    @splat(.{ .spot = 7, .long = 15 }),
    .{ .{ .spot = 8, .long = 16 }, .{ .spot = 22, .long = 24 }, .{ .spot = 22, .long = 24 } },
    .{ .{ .spot = 8, .long = 17 }, .{ .spot = 29, .long = 25 }, .{ .spot = 13, .long = 34 } },
};

/// a noose: when it leaves, ticks it flies, when it is hauled up, ticks that takes
pub const Cast = struct { leaves: u16, flies: u16, hauls: u16, takes: u16, high: f64, past: f64 };
const cast_first: Cast = .{
    .leaves = tick_of(.light, .noose),
    .flies = 12,
    .hauls = tick_of(.light, .haul),
    .takes = 24,
    .high = 9,
    .past = 0,
};
const cast_again: Cast = .{
    .leaves = tick_of(.again, .noose),
    .flies = 10,
    .hauls = tick_of(.again, .haul),
    .takes = 16,
    .high = 8,
    .past = 14,
};
pub fn cast_of(again: bool) Cast {
    return if (again) cast_again else cast_first;
}
/// px of the ground ahead of him a noose finds a neck, px to a side
pub const noose_reach = [levels]f64{ 78, 86, 94 };
pub const noose_aside = 30;
/// thrown at nobody it falls so far ahead
pub const misses_at = 84;

const pulls_at = tick_of(.drag, .pull);
/// px a big one comes, ticks that takes
pub const drag_px = 12;
pub const drag_ticks = 16;

/// one way of a swing; it is let go only at the end of one
pub const swing_ticks = ticks_of(.sway) / 2;
const sway_in_ticks = ticks_of(.sway_in);

/// ended after `held` ticks behind him, not ahead
pub fn ends_back(held: u32) bool {
    return (held -| sway_in_ticks) / swing_ticks % 2 == 0;
}

pub fn swing_over(ticks: u32) bool {
    return ticks > sway_in_ticks and (ticks - sway_in_ticks) % swing_ticks == 0;
}

/// the way in is over: they swing, and go by him so many ticks into each swing
pub fn is_swinging(ticks: u32) bool {
    return ticks >= sway_in_ticks;
}
const passes_at = 10;
pub fn passes(ticks: u32) bool {
    return is_swinging(ticks) and (ticks - sway_in_ticks) % swing_ticks == passes_at;
}

pub const lets_at = tick_of(.heavy, .let);
/// to the side the round is two frames shorter: he stands the rest
pub const round_ticks = Strips.ticks(.heavy, 1, .down);
/// the key still held by then goes on into the held one
pub const winds = 12;

pub const stands_at = tick_of(.plant, .stands);
pub const plant_ticks = ticks_of(.plant);
pub const down_ticks = ticks_of(.down);
pub const pull_ticks = ticks_of(.pull1);
pub const bow_ticks = ticks_of(.bow);
pub const home_at = tick_of(.back, .out);

/// runs the dead one makes, by level
pub const runs_most = [levels]u2{ 1, 2, 3 };
/// foes it can hold on that run
pub fn holds_most(gain: usize, run: u2) u2 {
    return if (gain > 0 and run + 1 >= runs_most[gain]) 2 else 1;
}
/// times he pulls till it is home with them: the last run is the long one
pub fn pulls_most(gain: usize, run: u2) u2 {
    const last = run + 1 >= runs_most[gain];
    if (last) return if (gain == 2) 2 else 3;
    return if (gain == 2) 1 else 2;
}

/// what of the held heavy runs, its clock is the system's: a run is as long as the dead one needs
pub const Phase = enum { rounds, plants, tips, runs, pulls, bows };

/// the noose shuts
pub const noose_harm = [levels]u16{ 6, 7, 8 };
pub const drag_harm = [levels]u16{ 9, 10, 11 };
/// whoever is met by one that hangs there, `hung` beside the dead one: harder with each
pub fn swing_damage(gain: usize, hung: u2) u16 {
    return ([levels]u16{ 9, 10, 11 })[gain] + 3 * @as(u16, hung);
}
/// who hangs there and strikes with himself feels it too
pub fn own_share(damage: u16) u16 {
    return damage / 3;
}
/// thrown off the rope, as he comes down
pub const thrown_harm = [levels]u16{ 20, 23, 26 };
/// the dead one: as it lands on them, its head, and what is left of them as they are home
pub const lands_harm = [levels]u16{ 6, 7, 8 };
pub const butt_harm = [levels]u16{ 8, 9, 10 };
pub fn home_damage(gain: usize, run: u2) u16 {
    return ([levels]u16{ 18, 17, 16 })[gain] + 5 * @as(u16, run);
}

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
    const first = noosed(.light, gain, 56);
    return .{
        .light1 = first,
        // never pressed: his keys name his moves
        .roll_attack = first,
        .sprint_attack = first,
        .arm_light1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .damage = swing_damage(gain, 0),
            .niche = .{ .turns = true },
        },
        .arm_light2 = .{
            .windup = 0,
            .recover = ticks_of(.sway_out) - 1,
            .chain = .light1,
            .chain_from = 6,
            .cancel_from = 1,
        },
        .arm_light3 = .{
            .windup = winds,
            .recover = ticks_of(.drag) - winds - 1,
            .damage = drag_harm[gain],
            .poise = 3,
            .stamina = 5,
            .chain = .light1,
            .chain_from = pulls_at + 12,
            .cancel_from = pulls_at + 6,
        },
        .arm_light4 = noosed(.again, gain, tick_of(.again, .next)),
        .heavy = .{
            .windup = winds,
            .recover = round_ticks - winds - 1,
            .damage = thrown_harm[gain],
            .stamina = 9,
            .chain = .light1,
            .chain_from = round_ticks - 14,
            .cancel_from = lets_at + 14,
        },
        .arm_heavy1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .damage = home_damage(gain, 0),
            .niche = .{ .turns = true },
        },
        .arm_heavy2 = .{
            .windup = 0,
            .recover = ticks_of(.back) - 1,
            .chain = .light1,
            .chain_from = ticks_of(.back) - 8,
            .cancel_from = home_at + 8,
        },
    };
}

fn noosed(comptime strip: Strips.Move, comptime gain: usize, comptime next: u16) Blow {
    return .{
        .windup = winds,
        .recover = ticks_of(strip) - winds - 1,
        .damage = noose_harm[gain],
        .poise = 1,
        .stamina = 4,
        .chain = .light1,
        .chain_from = next,
        .cancel_from = tick_of(strip, .haul) + 4,
    };
}

/// a strip of his and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

/// what a picture of him needs to know besides the tick
pub const State = struct {
    /// ticks the move let go was held
    held: u32 = 0,
    phase: Phase = .rounds,
    phase_ticks: u32 = 0,
    /// which pull it is
    pull: u2 = 0,
};

pub fn pose(move: combat.Move, ticks: u32, state: State) Pose {
    return switch (act_of(move) orelse return .{ .move = .stand, .tick = 0 }) {
        .nooses => last_of(.light, ticks),
        .nooses_again => last_of(.again, ticks),
        .drags => last_of(.drag, ticks),
        .sways => {
            if (ticks < sway_in_ticks) return .{ .move = .sway_in, .tick = ticks };
            return .{ .move = .sway, .tick = (ticks - sway_in_ticks) % ticks_of(.sway) };
        },
        .steadies => last_of(if (ends_back(state.held)) .sway_outb else .sway_out, ticks),
        .rounds => last_of(.heavy, ticks),
        .runs_out => last_of(switch (state.phase) {
            .rounds => .heavy,
            .plants => .plant,
            .tips => .down,
            .runs => .stand,
            .pulls => switch (state.pull) {
                0 => .pull1,
                1 => .pull2,
                2, 3 => .pull3,
            },
            .bows => .bow,
        }, state.phase_ticks),
        .takes_home => last_of(.back, ticks),
    };
}

fn last_of(strip: Strips.Move, ticks: u32) Pose {
    return .{ .move = strip, .tick = @min(ticks, longest(strip) - 1) };
}

fn longest(strip: Strips.Move) u16 {
    return if (strip == .heavy) round_ticks else ticks_of(strip);
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .drum_gallows_throw_1, .hit = .drum_gallows_knock1 };
pub const hit_sprays = Spray.none;

/// the strips run alike at every level and to every side, but for the round (test)
pub fn ticks_of(strip: Strips.Move) u16 {
    return Strips.ticks(strip, 1, .right);
}

// the tick a frame with that word begins on
fn tick_of(comptime move: Strips.Move, comptime word: Strips.Hit) u16 {
    comptime {
        const strip = Strips.strip(move, 1, .right);
        var ticks: u16 = 0;
        for (Tables.frames[strip.first..][0..strip.count]) |*frame| {
            if (Strips.blow(frame) == word) return ticks;
            ticks += frame.ticks;
        }
        unreachable;
    }
}

test "gallows: his strips take as long at every level and to every side, but for the round" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |level| for (facings) |facing| {
        const long = Strips.ticks(move, @intCast(level), facing);
        try t.expectEqual(if (facing == .right) ticks_of(move) else longest(move), long);
    };
    try t.expectEqual(2 * swing_ticks, ticks_of(.sway));
    try t.expectEqual(ticks_of(.sway_out), ticks_of(.sway_outb));
    try t.expectEqual(pull_ticks, ticks_of(.pull3));
}

test "gallows: every tick of every move shows a frame" {
    const t = std.testing;
    const phases = std.enums.values(Phase);
    for (std.enums.values(combat.Move)) |move| for (phases) |phase| for (0..300) |tick| {
        const now = pose(move, @intCast(tick), .{
            .held = @intCast(tick),
            .phase = phase,
            .phase_ticks = @intCast(tick),
            .pull = @intCast(tick % 4),
        });
        try t.expect(now.tick < longest(now.move));
    };
}

test "gallows: swung once it ends behind him, twice ahead; more hang there, harder it strikes" {
    const t = std.testing;
    try t.expect(!ends_back(sway_in_ticks + swing_ticks));
    try t.expect(ends_back(sway_in_ticks + 2 * swing_ticks));
    for (0..levels) |gain| {
        try t.expect(swing_damage(gain, 1) > swing_damage(gain, 0));
        for (0..runs_most[gain]) |run| {
            try t.expect(pulls_most(gain, @intCast(run)) > 0);
        }
        try t.expectEqual(@as(u2, if (gain == 0) 1 else 2), holds_most(gain, runs_most[gain] - 1));
    }
}
