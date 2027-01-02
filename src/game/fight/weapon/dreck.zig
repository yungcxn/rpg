//! Dreck, the never washed knife: two stabs foul it, the third blow wipes it off on the foe

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const dreck_beats = @import("../../art/weapon/dreck/beats.zig");
const haul = @import("../../art/weapon/dreck/haul.zig");

// kb/design/weapons.txt Dreck; the streak, the gunk: system/weapon/Dreck.zig; the light held goes
// stab, stab, wipe without a pause
/// the clinch holds the mob it grabs this many ticks
pub const clinch_ticks = 30;
pub const class: combat.Class = .{ .lights = 3, .bag = true, .own_chains = true };
pub const finish = combat.Class.keeps_holds;
// the clinch (forward and heavy after a stab) and the hamstring (back and light)
pub const branches: []const BranchRow = &.{
    .{ .from = .early_lights, .press = .light, .want = .back, .to = .back_cut },
    .{ .from = .early_lights, .press = .heavy, .want = .forward, .to = .lunge },
};

const Drawn = std.enums.EnumArray(combat.Move, ?dreck_beats.Id);
const drawn_by: Drawn = blk: {
    var out: Drawn = .initFill(null);
    out.set(.light1, .low);
    out.set(.light2, .over);
    out.set(.light3, .wipe);
    out.set(.arm_light1, .low_on);
    out.set(.arm_light2, .over_on);
    out.set(.arm_light3, .wipe_on);
    out.set(.heavy, .heavy);
    out.set(.heavy2, .heavy);
    out.set(.charged, .plunge);
    out.set(.lunge, .clinch);
    out.set(.back_cut, .hamstring);
    out.set(.roll_attack, .rise);
    out.set(.sprint_attack, .run);
    out.set(.riposte, .shove);
    out.set(.parry, .parry);
    break :blk out;
};

/// the blow `move` is, null: none of its own
pub fn blow(move: combat.Move) ?dreck_beats.Id {
    return drawn_by.get(move);
}

/// how his body and the knife go through `move`; `met`: a foe is under it
pub fn drawn(move: combat.Move, view: dreck_beats.View, met: bool) ?BladeBeat.Move {
    return dreck_beats.of(blow(move) orelse return null, view, met);
}

/// hauling out what the stab found, over his shoulder (system/weapon/Dreck/Gutting.zig goes on into
/// it): what at, null: another move
pub fn hauls(move: combat.Move) ?haul.Kind {
    for (haul_moves, 0..) |own, nth| {
        if (move == own) return .{ .big = nth % 2 == 1, .deep = nth >= 2 };
    }
    return null;
}

pub fn hauling(kind: haul.Kind) combat.Move {
    return haul_moves[@as(usize, @intFromBool(kind.big)) + 2 * @as(usize, @intFromBool(kind.deep))];
}

// a small one, a big one, the same out of the plunge
const haul_moves = [4]combat.Move{ .arm_heavy1, .arm_heavy2, .arm_heavy3, .arm_heavy4 };

/// the flat of the blade goes over the foe: its filth stays on him
pub fn wipes(move: combat.Move) bool {
    return dreck_beats.wipes(blow(move) orelse return false);
}

/// the moves at the first weapon level, and at the second and third
pub const moves = delta(0);
pub const raised = [2]Delta{ delta(1), delta(2) };

const Delta = struct {
    light1: combat.Spec,
    light2: combat.Spec,
    light3: combat.Spec,
    arm_light1: combat.Spec,
    arm_light2: combat.Spec,
    arm_light3: combat.Spec,
    heavy: combat.Spec,
    heavy2: combat.Spec,
    arm_heavy1: combat.Spec,
    arm_heavy2: combat.Spec,
    arm_heavy3: combat.Spec,
    arm_heavy4: combat.Spec,
    charge: struct { motion: combat.Motion = .plunge } = .{},
    charged: combat.Spec,
    lunge: combat.Spec,
    back_cut: combat.Spec,
    roll_attack: combat.Spec,
    sprint_attack: combat.Spec,
    riposte: combat.Spec,
};

// what a blow says beside its beats
const Blow = struct {
    motion: combat.Motion,
    damage: u16 = 10,
    poise: u8 = 1,
    // px past his feet the point reaches
    reach: i32,
    sweep: i32 = 18,
    step: i32 = 0,
    stamina: u16,
    chain: ?combat.Move = .light1,
    chain_heavy: combat.Move = .heavy,
    // the light key still down goes on into this one
    on: ?combat.Move = null,
    // the share of what is left after the strike the next one waits
    waits: struct { chain: u16 = 1, cancel: u16 = 3 } = .{},
    charges: bool = false,
    invulnerable: bool = false,
};

// its ticks as he is drawn, the same from every side
fn timed(move: combat.Move, own: Blow) combat.Spec {
    const beats = drawn(move, .side, true).?;
    const strikes = beats.strikes();
    const end = strikes.from + strikes.ticks;
    const after = beats.ticks() - end;
    return .{
        .windup = strikes.from,
        .active = strikes.ticks,
        .recover = after,
        .motion = own.motion,
        .damage = own.damage,
        .poise = own.poise,
        .reach = own.reach,
        .sweep = own.sweep,
        .step = own.step,
        .invulnerable = own.invulnerable,
        .stamina = own.stamina,
        .chain = own.chain,
        .chain_heavy = own.chain_heavy,
        .chain_from = end + after * own.waits.chain / 5,
        .cancel_from = end + after * own.waits.cancel / 5,
        .charges = own.charges,
        .niche = .{ .held = own.on },
    };
}

const stab_reach = [3]i32{ 16, 19, 23 };

// no blade of its own: its system tears and lashes; rolled out of any time
fn hauled(gain: u2, move: combat.Move) combat.Spec {
    const film = haul.of(gain, hauls(move).?, .side);
    const free = film.lets_go * BladeBeat.film_ticks;
    return .{
        .windup = free,
        .active = 1,
        .recover = film.ticks() - free - 1,
        .motion = .drag,
        .step = 0,
        .chain = .light1,
        .chain_from = free + 2,
        .cancel_from = free + 1,
        .niche = .{ .quits = true },
    };
}

fn delta(gain: u2) Delta {
    const reach = stab_reach[gain];
    return .{
        .light1 = timed(.light1, .{
            .motion = .shiv_low,
            .reach = reach,
            .stamina = 3,
            .chain = .light2,
            .on = .arm_light2,
        }),
        .light2 = timed(.light2, .{
            .motion = .shiv,
            .reach = reach,
            .stamina = 3,
            .chain = .light3,
            .on = .arm_light3,
        }),
        .light3 = timed(.light3, .{
            .motion = .drag,
            .damage = 20,
            .poise = 3,
            .reach = reach,
            .sweep = 30,
            .stamina = 5,
            .on = .arm_light1,
        }),
        .arm_light1 = timed(.arm_light1, .{
            .motion = .shiv_low,
            .reach = reach,
            .stamina = 3,
            .chain = .light2,
            .on = .arm_light2,
        }),
        .arm_light2 = timed(.arm_light2, .{
            .motion = .shiv,
            .reach = reach,
            .stamina = 3,
            .chain = .light3,
            .on = .arm_light3,
        }),
        .arm_light3 = timed(.arm_light3, .{
            .motion = .drag,
            .damage = 20,
            .poise = 3,
            .reach = reach,
            .sweep = 30,
            .stamina = 5,
            .on = .arm_light1,
        }),
        .heavy = timed(.heavy, .{
            .motion = .twist,
            .damage = 20,
            .poise = 3,
            .reach = reach,
            .stamina = 6,
            .chain_heavy = .heavy2,
            .charges = true,
        }),
        .heavy2 = timed(.heavy2, .{
            .motion = .twist,
            .damage = 20,
            .poise = 3,
            .reach = reach,
            .stamina = 6,
            .charges = true,
        }),
        .arm_heavy1 = hauled(gain, .arm_heavy1),
        .arm_heavy2 = hauled(gain, .arm_heavy2),
        .arm_heavy3 = hauled(gain, .arm_heavy3),
        .arm_heavy4 = hauled(gain, .arm_heavy4),
        // both hands drive it into the machine's plate seam, it stands stunned
        // (system/weapon/Dreck.zig plunge_stun)
        .charged = timed(.charged, .{
            .motion = .plunge,
            .damage = 30,
            .poise = 5,
            .reach = reach + 2,
            .stamina = 10,
        }),
        // the clinch: a dart in, the off hand grabs, the mob held `clinch_ticks`
        .lunge = timed(.lunge, .{
            .motion = .clinch,
            .poise = 2,
            .reach = reach,
            .stamina = 6,
        }),
        // the hamstring: a low cut behind the knee stepping away, the mob slowed
        .back_cut = timed(.back_cut, .{
            .motion = .hamstring,
            .reach = reach,
            .sweep = 22,
            .stamina = 4,
        }),
        .roll_attack = timed(.roll_attack, .{
            .motion = .shiv_rise,
            .reach = reach,
            .step = fixed.sub(1.6),
            .stamina = 5,
        }),
        .sprint_attack = timed(.sprint_attack, .{
            .motion = .shiv_run,
            .damage = 20,
            .poise = 2,
            .reach = reach + 2,
            .step = fixed.sub(2.2),
            .stamina = 6,
        }),
        .riposte = timed(.riposte, .{
            .motion = .shove_stab,
            .damage = 90,
            .poise = 0,
            .reach = reach,
            .stamina = 0,
            .chain = null,
            .invulnerable = true,
        }),
    };
}

pub const sounds: Sounds = .{
    .swing = .dreck_shiv,
    .hit = .dreck_hit,
    .clink = .dreck_clink,
    .motions = .{
        .shiv_low = .dreck_shiv_low,
        .drag = .dreck_drag,
        .twist = .dreck_twist,
        .plunge = .dreck_plunge,
        .clinch = .dreck_clinch,
        .hamstring = .dreck_hamstring,
        .shiv_rise = .dreck_rise,
        .shiv_run = .dreck_run,
        .shove_stab = .dreck_shove,
    },
    .levels = .{
        .{},
        .{ .swing = .dreck_hole_whistle, .hit = .dreck_rust_crumble },
        .{ .swing = .dreck_rot_whistle, .hit = .dreck_rot_tear },
    },
};
pub const hit_sprays = Spray.none;
