//! the Moon Sword: Ebb and Flood, one blow draws the mist in, the next sends it out, then the wave

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const moon_beats = @import("../../art/weapon/moon/beats.zig");

// three washes of mist fill its holds
pub const class: combat.Class = .{
    .bag = true,
    .own_swings = true,
    .own_chains = true,
    .roll = combat.heavy_roll,
    .charge = .{ .full = 62 },
};
pub const finish = combat.Class.keeps_holds;

const Drawn = std.enums.EnumArray(combat.Move, ?moon_beats.Id);
const drawn_by: Drawn = blk: {
    var out: Drawn = .initFill(null);
    out.set(.light1, .ebb);
    out.set(.light2, .flood);
    out.set(.light3, .breaker);
    out.set(.channeled, .held_breaker);
    out.set(.heavy, .cleave);
    out.set(.heavy2, .sweep);
    out.set(.charged, .charged);
    out.set(.finisher, .tops);
    out.set(.roll_attack, .rise);
    out.set(.sprint_attack, .run);
    out.set(.lunge, .lunge);
    out.set(.riposte, .riposte);
    out.set(.parry, .parry);
    break :blk out;
};

/// the stroke `move` is, null: no blow of its own
pub fn stroke(move: combat.Move) ?moon_beats.Id {
    return drawn_by.get(move);
}

/// how his body and the stone go through `move`
pub fn drawn(move: combat.Move, view: moon_beats.View) ?BladeBeat.Move {
    return moon_beats.of(stroke(move) orelse return null, view);
}

/// a wave stands up out of `move`: the stone gives half of its blow, the wave the rest as it
/// falls over
pub fn breaks(move: combat.Move) bool {
    return switch (moon_beats.tide(stroke(move) orelse return false) orelse return false) {
        .breaker, .held_breaker, .heavy, .charged => true,
        .ebb, .flood, .home, .draws, .long_ebb, .ripple, .channel => false,
    };
}

/// the moves at the first weapon level, and at the second and third
pub const moves = delta(0);
pub const raised = [2]Delta{ delta(1), delta(2) };

const Delta = struct {
    light1: combat.Spec,
    light2: combat.Spec,
    light3: combat.Spec,
    channeled: combat.Spec,
    heavy: combat.Spec,
    heavy2: combat.Spec,
    charged: combat.Spec,
    finisher: combat.Spec,
    lunge: combat.Spec,
    roll_attack: combat.Spec,
    sprint_attack: combat.Spec,
    riposte: combat.Spec,
    parry: Parry = .{},
};
const Parry = struct { windup: u16 = 2, active: u16 = 0, recover: u16 = 22 };

// what a blow says beside its beats
const Blow = struct {
    motion: combat.Motion,
    damage: u16,
    poise: u8 = 2,
    // px past his feet the stone itself reaches
    reach: i32,
    sweep: i32 = 40,
    step: i32 = 0,
    stamina: u16,
    chain: ?combat.Move = .light1,
    chain_heavy: combat.Move = .heavy,
    charges: bool = false,
    niche: combat.Niche = .{},
    invulnerable: bool = false,
};

// its ticks as he is drawn, the same from every side
fn timed(move: combat.Move, blow: Blow) combat.Spec {
    const beats = drawn(move, .side).?;
    const strikes = beats.strikes();
    const end = strikes.from + strikes.ticks;
    const after = beats.ticks() - end;
    return .{
        .windup = strikes.from,
        .active = strikes.ticks,
        .recover = after,
        .motion = blow.motion,
        .damage = blow.damage,
        .poise = blow.poise,
        .reach = blow.reach,
        .sweep = blow.sweep,
        .step = blow.step,
        .invulnerable = blow.invulnerable,
        .stamina = blow.stamina,
        .chain = blow.chain,
        .chain_heavy = blow.chain_heavy,
        // the next one waits for the mist to come in or to go out
        .chain_from = end + after * 2 / 5,
        .cancel_from = end + after / 2,
        .charges = blow.charges,
        .niche = blow.niche,
    };
}

const light_reach = [3]i32{ 22, 30, 38 };
const wave_reach = [3]i32{ 24, 31, 37 };
const cleave_reach = [3]i32{ 25, 33, 41 };

fn delta(gain: u2) Delta {
    const light = light_reach[gain];
    const wave = wave_reach[gain];
    const cleave = cleave_reach[gain];
    return .{
        .light1 = timed(.light1, .{
            .motion = .reap,
            .damage = 20,
            .reach = light,
            .stamina = 7,
            .chain = .light2,
            .charges = true,
            .niche = .{ .stance = .channel },
        }),
        .light2 = timed(.light2, .{
            .motion = .back,
            .damage = 20,
            .reach = light,
            .stamina = 8,
            .chain = .light3,
        }),
        .light3 = timed(.light3, .{
            .motion = .back_cut,
            .damage = 30,
            .poise = 4,
            .reach = wave,
            .stamina = 9,
        }),
        .channeled = timed(.channeled, .{
            .motion = .back_cut,
            .damage = 30,
            .poise = 4,
            .reach = wave,
            .stamina = 9,
        }),
        .heavy = timed(.heavy, .{
            .motion = .cleave,
            .damage = 30,
            .poise = 6,
            .reach = cleave,
            .stamina = 10,
            .chain_heavy = .heavy2,
            .charges = true,
        }),
        .heavy2 = timed(.heavy2, .{
            .motion = .broad_sweep,
            .damage = 30,
            .poise = 6,
            .reach = cleave,
            .sweep = 44,
            .stamina = 10,
        }),
        .charged = timed(.charged, .{
            .motion = .cleave,
            .damage = 40,
            .poise = 12,
            .reach = cleave + 3,
            .sweep = 44,
            .stamina = 13,
            .chain_heavy = .heavy2,
        }),
        .finisher = timed(.finisher, .{
            .motion = .cleave,
            .damage = 40,
            .poise = 8,
            .reach = cleave,
            .sweep = 44,
            .stamina = 10,
        }),
        .lunge = timed(.lunge, .{
            .motion = .thrust,
            .damage = 30,
            .poise = 6,
            .reach = light + 4,
            .sweep = 20,
            .stamina = 10,
        }),
        .roll_attack = timed(.roll_attack, .{
            .motion = .back,
            .damage = 20,
            .reach = light,
            .sweep = 28,
            .step = fixed.sub(1.6),
            .stamina = 8,
        }),
        .sprint_attack = timed(.sprint_attack, .{
            .motion = .chop,
            .damage = 30,
            .poise = 4,
            .reach = light + 2,
            .sweep = 30,
            .step = fixed.sub(2.2),
            .stamina = 10,
        }),
        .riposte = timed(.riposte, .{
            .motion = .cleave,
            .damage = 90,
            .poise = 0,
            .reach = cleave,
            .sweep = 26,
            .stamina = 0,
            .chain = null,
            .invulnerable = true,
        }),
    };
}

pub const branches: []const BranchRow = &.{
    .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
    .{ .from = .last_light, .press = .heavy, .hit = true, .to = .finisher },
};
// its system says when each is heard (system/weapon/Moon/din.zig)
pub const sounds: Sounds = .{
    .swing = .moon_reaps_1,
    .hit = .moon_struck_1,
    .clink = .moon_clink,
};
pub const hit_sprays: [3][]const Spray = .{
    // pale dust and chips of the column; frost off the leaf; stars off the night
    &.{ Spray.of(.grain, 4, 1.0, 1.0, 1.4), Spray.of(.stone, 2, 0.8, 1.2, 1.4) },
    &.{ Spray.of(.glint, 4, 1.2, 1.4, 1.2), Spray.of(.slow_mist, 2, 0.6, 0.5, 0.6) },
    &.{ Spray.of(.glint, 5, 1.4, 1.5, 1.4), Spray.of(.slow_mist, 3, 0.7, 0.5, 0.6) },
};
