//! Bridgebreaker: Swing, Swing, Fall, it goes round, stands up and falls its whole length

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
const Film = @import("../../art/weapon/bridgebreaker/Film.zig");
const bridgebreaker_beats = @import("../../art/weapon/bridgebreaker/beats.zig");
const art_weapon_bridgebreaker = @import("../../art/weapon/bridgebreaker.zig");

pub const class: combat.Class = .{
    .armor = true,
    .guard_break = true,
    .bag = true,
    .own_swings = true,
    .own_chains = true,
    .roll = combat.heavy_roll,
    .strides = true,
};
pub const finish = combat.Class.heavy_charges;

const Drawn = std.enums.EnumArray(combat.Move, ?bridgebreaker_beats.Id);
const drawn_by: Drawn = blk: {
    var out: Drawn = .initFill(null);
    out.set(.light1, .round);
    out.set(.light2, .back);
    out.set(.light3, .fall);
    // the light after the fall: taken up and round again in one
    out.set(.late_light, .next);
    out.set(.heavy, .fells);
    // out of the trench it goes end over end; stood up by the second light it only has to fall
    out.set(.heavy2, .over);
    out.set(.late_heavy, .tops);
    out.set(.charged, .charged);
    out.set(.finisher, .sweeps);
    out.set(.lunge, .ram);
    out.set(.roll_attack, .rise);
    out.set(.sprint_attack, .run);
    out.set(.riposte, .riposte);
    out.set(.parry, .parry);
    break :blk out;
};

/// how his body and the beam go through `move`, null: no film of its own
pub fn drawn(move: combat.Move, gain: u2) ?*const Film {
    return bridgebreaker_beats.of(drawn_by.get(move) orelse return null, gain);
}

/// it comes down its whole length: only where it lands does it strike
pub fn falls(move: combat.Move) bool {
    return falling.contains(move);
}
const falling: std.EnumSet(combat.Move) = .initMany(&.{
    .light3, .heavy, .heavy2, .late_heavy, .charged, .sprint_attack, .riposte,
});

const feet_half = 5;
/// px from between his feet the heavies' fall breaks the ground up: the turf along the girder,
/// earth through the truss past its tip, the old road
pub const breaks = [3]i32{ 52, 96, 128 };

/// px the fallen beam reaches from between his feet
pub fn lies_to(gain: u2) i32 {
    return @as(i32, @intFromFloat(art_weapon_bridgebreaker.long[gain])) + 8;
}

/// the moves at the first weapon level, and at the second and third
pub const moves = delta(0);
pub const raised = [2]Delta{ delta(1), delta(2) };

const Delta = struct {
    light1: combat.Spec,
    light2: combat.Spec,
    light3: combat.Spec,
    late_light: combat.Spec,
    heavy: combat.Spec,
    heavy2: combat.Spec,
    late_heavy: combat.Spec,
    charged: combat.Spec,
    finisher: combat.Spec,
    lunge: combat.Spec,
    roll_attack: combat.Spec,
    sprint_attack: combat.Spec,
    riposte: combat.Spec,
    parry: Parry = .{},
};
const Parry = struct { windup: u16 = 2, active: u16 = 0, recover: u16 = 22 };

// what a blow says beside its film
const Blow = struct {
    motion: combat.Motion,
    damage: u16,
    poise: u8 = 2,
    reach: i32,
    sweep: i32 = 40,
    stamina: u16 = 7,
    chain: ?combat.Move = .light1,
    chain_heavy: combat.Move = .heavy,
    charges: bool = false,
    // the light key held on
    held: ?combat.Move = null,
    // what a run or a roll carries into, its film steps no more
    step: i32 = 0,
    invulnerable: bool = false,
};

fn timed(move: combat.Move, gain: u2, blow: Blow) combat.Spec {
    const film = drawn(move, gain).?;
    const end = film.from + film.strikes;
    return .{
        .windup = film.from,
        .active = film.strikes,
        .recover = film.ticks() - end,
        .motion = blow.motion,
        .damage = blow.damage,
        .poise = blow.poise,
        .reach = blow.reach - feet_half,
        .sweep = blow.sweep,
        .step = blow.step,
        .invulnerable = blow.invulnerable,
        .stamina = blow.stamina,
        .chain = blow.chain,
        .chain_heavy = blow.chain_heavy,
        .chain_from = @max(film.chain, end),
        .cancel_from = @max(film.cancel, end),
        .charges = blow.charges,
        .niche = .{ .held = blow.held },
    };
}

fn delta(gain: u2) Delta {
    const round = lies_to(gain) - 6;
    const lies = lies_to(gain);
    const breaks_to = breaks[gain];
    return .{
        .light1 = timed(.light1, gain, .{
            .motion = .sweep,
            .damage = 20,
            .reach = round,
            .chain = .light2,
            .held = .light2,
        }),
        .light2 = timed(.light2, gain, .{
            .motion = .back,
            .damage = 20,
            .reach = round,
            .stamina = 8,
            .chain = .light3,
            .chain_heavy = .late_heavy,
            .held = .light3,
        }),
        .light3 = timed(.light3, gain, .{
            .motion = .chop,
            .damage = 30,
            .poise = 4,
            .reach = lies,
            .sweep = 24,
            .stamina = 8,
            .chain = .late_light,
            .chain_heavy = .heavy2,
            .held = .late_light,
        }),
        .late_light = timed(.late_light, gain, .{
            .motion = .sweep,
            .damage = 20,
            .reach = round,
            .chain = .light2,
            .held = .light2,
        }),
        .heavy = timed(.heavy, gain, .{
            .motion = .chop,
            .damage = 30,
            .poise = 6,
            .reach = breaks_to,
            .sweep = 28,
            .stamina = 10,
            .chain = .finisher,
            .chain_heavy = .heavy2,
            .charges = true,
        }),
        .heavy2 = timed(.heavy2, gain, .{
            .motion = .chop,
            .damage = 30,
            .poise = 6,
            .reach = breaks_to,
            .sweep = 28,
            .stamina = 10,
            .chain = .finisher,
            .chain_heavy = .heavy2,
        }),
        .late_heavy = timed(.late_heavy, gain, .{
            .motion = .chop,
            .damage = 30,
            .poise = 6,
            .reach = breaks_to,
            .sweep = 28,
            .stamina = 10,
            .chain = .finisher,
            .chain_heavy = .heavy2,
        }),
        .charged = timed(.charged, gain, .{
            .motion = .chop,
            .damage = 40,
            .poise = 12,
            .reach = breaks_to + 6,
            .sweep = 32,
            .stamina = 13,
            .chain = .finisher,
            .chain_heavy = .heavy2,
        }),
        .finisher = timed(.finisher, gain, .{
            .motion = .back,
            .damage = 40,
            .poise = 4,
            .reach = round,
            .sweep = 44,
            .stamina = 10,
        }),
        .lunge = timed(.lunge, gain, .{
            .motion = .thrust,
            .damage = 30,
            .poise = 4,
            .reach = lies - 6,
            .sweep = 20,
            .stamina = 10,
        }),
        .roll_attack = timed(.roll_attack, gain, .{
            .motion = .back,
            .damage = 20,
            .reach = round,
            .sweep = 28,
            .step = fixed.sub(1.3),
            .stamina = 8,
            .chain = .light1,
        }),
        .sprint_attack = timed(.sprint_attack, gain, .{
            .motion = .chop,
            .damage = 30,
            .poise = 4,
            .reach = lies,
            .sweep = 24,
            .step = fixed.sub(1.4),
            .stamina = 10,
            .chain = .late_light,
            .chain_heavy = .heavy2,
        }),
        .riposte = timed(.riposte, gain, .{
            .motion = .chop,
            .damage = 90,
            .poise = 0,
            .reach = lies,
            .sweep = 26,
            .stamina = 0,
            .chain = null,
            .invulnerable = true,
        }),
    };
}

pub const branches: []const BranchRow = &.{
    .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
};
// its system says when each is heard (system/weapon/Bridgebreaker/din.zig)
pub const sounds: Sounds = .{ .swing = .bridge_gives1_1, .hit = .bridge_hits1_1 };
pub const hit_sprays: [3][]const Spray = .{
    // clods and rust; steel and sod; the paint and tar of the old road
    &.{ Spray.of(.clod, 4, 1.0, 1.0, 1.6), Spray.of(.rust_flake, 2, 0.8, 1.2, 1.4) },
    &.{ Spray.of(.spark, 4, 1.2, 1.6, 1.0), Spray.of(.clod, 2, 1.0, 1.0, 1.6) },
    &.{ Spray.of(.paint, 5, 1.4, 1.2, 1.4), Spray.of(.spark, 3, 0.8, 1.6, 1.2) },
};
