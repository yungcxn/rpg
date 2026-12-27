//! Hedgecutter: The Whet, a dull edge jams, a bright one goes through; every class's first moves

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
const fight_weapon_dreck = @import("dreck.zig");
const branch_move = @import("../branch_move.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const hedgecutter_beats = @import("../../art/weapon/hedgecutter/beats.zig");

// three strokes of the stone fill its hold, none shorter than a stroke in the clips
pub const class: combat.Class = .{
    .hone = 4,
    .bag = true,
    .own_swings = true,
    .charge = .{ .full = 62 },
};
pub const finish = combat.Class.keeps_holds;

// the bright moves: a light, the heavies
pub const flat: combat.Move = .arm_light1;
pub const back: combat.Move = .arm_light2;
pub const hook: combat.Move = .arm_light3;
pub const fells: combat.Move = .arm_heavy1;

const dull = [_]combat.Move{ .light1, .light2, .light3, .heavy, .heavy2 };
const bright = [_]combat.Move{ flat, back, hook, fells, fells };

/// what `move` is with a whetted edge
pub fn whetted(move: combat.Move) combat.Move {
    return bright[std.mem.indexOfScalar(combat.Move, &dull, move) orelse return move];
}

/// the lights as they follow each other: the dull chain ends whetted, the bright one dull again
pub const cycle = dull[0..3].* ++ bright[0..3].*;

/// what a blow lands on one foe: the draw cut goes through it twice, the second time for half
pub fn cut(move: combat.Move, damage: u16) u16 {
    if (move == .light3) return damage + damage / 2;
    return if (plain(move) != move) damage + class.hone else damage;
}

/// the move a bright one is in a chain: the branches ask for it
pub fn plain(move: combat.Move) combat.Move {
    return dull[std.mem.indexOfScalar(combat.Move, &bright, move) orelse return move];
}

const Drawn = std.enums.EnumArray(combat.Move, ?hedgecutter_beats.Id);
const drawn_by: Drawn = blk: {
    var out: Drawn = .initFill(null);
    out.set(.light1, .hack);
    out.set(.light2, .tear);
    out.set(.light3, .draw);
    out.set(flat, .flat);
    out.set(back, .back);
    out.set(hook, .hook);
    out.set(.channeled, .flat);
    out.set(.heavy, .chop);
    out.set(.heavy2, .second);
    out.set(fells, .fells);
    out.set(.charged, .charged);
    out.set(.parry, .parry);
    out.set(.roll_attack, .rise);
    out.set(.sprint_attack, .run);
    out.set(.lunge, .lunge);
    out.set(.riposte, .riposte);
    out.set(.back_cut, .back_cut);
    out.set(.side_cut, .side_cut);
    out.set(.late_light, .late);
    out.set(.finisher, .finish);
    break :blk out;
};
// what sticks in a foe swings on where it meets none
const in_air: Drawn = blk: {
    var out: Drawn = .initFill(null);
    out.set(.light1, .hack_air);
    out.set(.heavy, .chop_air);
    out.set(.heavy2, .second_air);
    break :blk out;
};

/// how his body and the blade go through `move`, null: no blow of its own; `met`: it struck
pub fn drawn(move: combat.Move, gain: u2, met: bool) ?BladeBeat.Move {
    const swung = if (met) null else in_air.get(move);
    return hedgecutter_beats.of(swung orelse drawn_by.get(move) orelse return null, gain);
}

// px past his feet the blade reaches at a weapon level, the chop falls a little further
pub const reaches = [3]i32{ 20, 26, 31 };
/// px from between his feet the bright line goes: a light, the held heavy; how wide it cuts
pub const lines = [3]i32{ 48, 64, 92 };
pub const wide_lines = [3]i32{ 66, 90, 116 };
const line_wide = 18;

const feet_half = 5;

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
    channeled: combat.Spec,
    heavy: combat.Spec,
    heavy2: combat.Spec,
    arm_heavy1: combat.Spec,
    charged: combat.Spec,
    roll_attack: combat.Spec,
    sprint_attack: combat.Spec,
    side_cut: combat.Spec,
};

// what a blow says beside its beats
const Blow = struct {
    motion: combat.Motion,
    damage: u16,
    poise: u8 = 1,
    reach: i32,
    sweep: i32 = 26,
    step: i32 = 0,
    stamina: u16 = 5,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = .heavy,
    charges: bool = false,
    niche: combat.Niche = .{},
};

// its ticks as he is drawn; the next blow follows a quarter into its recover, a roll a third
fn timed(move: combat.Move, gain: u2, blow: Blow) combat.Spec {
    const beats = drawn(move, gain, true).?;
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
        .stamina = blow.stamina,
        .chain = blow.chain,
        .chain_heavy = blow.chain_heavy,
        .chain_from = end + after / 4,
        .cancel_from = end + after / 3,
        .charges = blow.charges,
        .niche = blow.niche,
    };
}

fn delta(gain: u2) Delta {
    const reach = reaches[gain];
    const line = lines[gain] - feet_half;
    return .{
        .light1 = timed(.light1, gain, .{
            .motion = .swing,
            .damage = 10,
            .reach = reach,
            .stamina = 5,
            .charges = true,
            .niche = .{ .stance = .channel },
        }),
        .light2 = timed(.light2, gain, .{ .motion = .rip_back, .damage = 10, .reach = reach }),
        .light3 = timed(.light3, gain, .{
            .motion = .sweep,
            .damage = 10,
            .reach = reach,
            .stamina = 6,
        }),
        .arm_light1 = timed(flat, gain, .{
            .motion = .broad_sweep,
            .damage = 10,
            .reach = line,
            .sweep = line_wide,
            .stamina = 6,
            .chain = .light2,
        }),
        .arm_light2 = timed(back, gain, .{
            .motion = .back,
            .damage = 10,
            .reach = line,
            .sweep = line_wide,
            .stamina = 6,
            .chain = .light3,
        }),
        .arm_light3 = timed(hook, gain, .{
            .motion = .hook,
            .damage = 20,
            .reach = line,
            .sweep = line_wide,
            .stamina = 7,
            .chain = .light1,
        }),
        .channeled = timed(flat, gain, .{
            .motion = .broad_sweep,
            .damage = 10,
            .reach = line,
            .sweep = line_wide,
            .stamina = 6,
            .chain = .light2,
        }),
        .heavy = timed(.heavy, gain, .{
            .motion = .chop,
            .damage = 20,
            .poise = 4,
            .reach = reach + 2,
            .sweep = 32,
            .stamina = 8,
            .chain = .light1,
            .chain_heavy = .heavy2,
            .charges = true,
        }),
        .heavy2 = timed(.heavy2, gain, .{
            .motion = .hook,
            .damage = 20,
            .poise = 4,
            .reach = reach + 2,
            .sweep = 36,
            .stamina = 8,
            .chain = .light1,
        }),
        .arm_heavy1 = timed(fells, gain, .{
            .motion = .chop,
            .damage = 20,
            .poise = 4,
            .reach = line,
            .stamina = 8,
            .chain = .light1,
            .chain_heavy = .heavy2,
        }),
        .charged = timed(.charged, gain, .{
            .motion = .broad_sweep,
            .damage = 30,
            .poise = 8,
            .reach = wide_lines[gain] - feet_half,
            .sweep = 36,
            .stamina = 10,
        }),
        .roll_attack = timed(.roll_attack, gain, .{
            .motion = .back,
            .damage = 10,
            .reach = reach,
            .sweep = 18,
            .step = fixed.sub(1.5),
            .chain = .light2,
        }),
        .sprint_attack = timed(.sprint_attack, gain, .{
            .motion = .thrust,
            .damage = 20,
            .poise = 2,
            .reach = reach,
            .sweep = 24,
            .step = fixed.sub(2.0),
            .stamina = 8,
            .chain = .light2,
        }),
        .side_cut = timed(.side_cut, gain, .{
            .motion = .turn,
            .damage = 10,
            .reach = reach,
            .sweep = 34,
            .step = fixed.sub(0.3),
            .chain = .light1,
        }),
    };
}
// in priority order (fight/class.zig files)
pub const branches: []const BranchRow = &.{
    .{ .from = .lights, .press = .light, .want = .back, .to = .back_cut },
    .{ .from = .lights, .press = .light, .want = .side, .to = .side_cut, .turn = true },
    .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
    .{ .from = .heavies, .press = .light, .hit = true, .to = .finisher },
    .{ .from = .early_lights, .press = .light, .at = 4, .to = .late_light },
};
// its system says when each is heard (system/weapon/Hedgecutter/din.zig)
pub const sounds: Sounds = .{ .swing = .hedge_air_dull_1, .hit = .hedge_jams_1 };
pub const hit_sprays: [3][]const Spray = .{
    // cut grass, the wire's sparks, leaves and thorns
    &.{ Spray.of(.blade, 4, 1.0, 1.1, 1.6), Spray.of(.spark, 2, 0.6, 1.4, 1.2) },
    &.{Spray.of(.spark, 6, 0.9, 1.7, 1.4)},
    &.{ Spray.of(.leaf_lime, 4, 1.1, 1.1, 1.8), Spray.of(.leaf_rust, 2, 0.7, 1.4, 1.2) },
};

// every class starts from these (fight/class.zig class)
pub const base_moves = combat.Table.init(.{
    .light1 = .{
        .windup = 5,
        .active = 6,
        .recover = 12,
        .motion = .swing,
        .damage = 10,
        .poise = 1,
        .stamina = 5,
        .chain_from = 11,
        .cancel_from = 15,
        .charges = true,
    },
    .light2 = .{
        .windup = 4,
        .active = 6,
        .recover = 12,
        .motion = .back,
        .damage = 10,
        .poise = 1,
        .stamina = 5,
        .chain_from = 10,
        .cancel_from = 14,
        .charges = true,
    },
    // the sword's finisher
    .light3 = .{
        .windup = 8,
        .active = 7,
        .recover = 18,
        .motion = .chop,
        .damage = 20,
        .poise = 1,
        .reach = 22,
        .sweep = 30,
        .step = fixed.sub(1.0),
        .stamina = 6,
        .chain_from = 15,
        .cancel_from = 22,
        .charges = true,
    },
    // a stab to end a long chain (Glowy's)
    .light4 = .{
        .windup = 6,
        .active = 6,
        .recover = 16,
        .motion = .thrust,
        .damage = 20,
        .poise = 1,
        .reach = 24,
        .sweep = 20,
        .step = fixed.sub(1.2),
        .stamina = 6,
        .chain_from = 12,
        .cancel_from = 20,
        .charges = true,
    },
    .heavy = .{
        .windup = 14,
        .active = 7,
        .recover = 20,
        .motion = .chop,
        .damage = 20,
        .poise = 4,
        .reach = 22,
        .sweep = 32,
        .step = fixed.sub(0.8),
        .stamina = 8,
        .chain = .light1,
        .chain_heavy = .heavy2,
        .chain_from = 24,
        .cancel_from = 26,
    },
    .heavy2 = .{
        .windup = 12,
        .active = 7,
        .recover = 22,
        .motion = .sweep,
        .damage = 20,
        .poise = 4,
        .reach = 22,
        .sweep = 36,
        .step = fixed.sub(1.0),
        .stamina = 8,
        .chain = .light1,
        .chain_from = 23,
        .cancel_from = 26,
    },
    // the stance while it charges; it ends by release
    .charge = .{ .windup = combat.charge_max, .active = 0, .recover = 0, .motion = .chop },
    // the vampire's sets' own (fight/form/vampire/), no blade holds its light into them
    .channel = .{ .windup = combat.charge_max, .active = 0, .recover = 0, .motion = .chop },
    .channeled = .{ .windup = 0, .active = 0, .recover = 1, .motion = .chop },
    .charged = .{
        .windup = 14,
        .active = 8,
        .recover = 22,
        .motion = .chop,
        .damage = 30,
        .poise = 8,
        .reach = 26,
        .sweep = 36,
        .step = fixed.sub(1.4),
        .stamina = 10,
        .cancel_from = 30,
    },
    .roll_attack = .{
        .windup = 3,
        .active = 6,
        .recover = 14,
        .motion = .back,
        .damage = 10,
        .poise = 1,
        .reach = 20,
        .sweep = 18,
        .step = fixed.sub(1.5),
        .stamina = 5,
        .chain = .light2,
        .chain_from = 9,
        .cancel_from = 16,
    },
    // carries the run's speed in
    .sprint_attack = .{
        .windup = 6,
        .active = 8,
        .recover = 16,
        .motion = .thrust,
        .damage = 20,
        .poise = 2,
        .reach = 22,
        .sweep = 24,
        .step = fixed.sub(2.0),
        .stamina = 8,
        .chain = .light2,
        .chain_from = 14,
        .cancel_from = 20,
    },
    // into an open mob (parried or its bar broken); class.zig sets its damage
    .riposte = .{
        .windup = 10,
        .active = 6,
        .recover = 20,
        .motion = .thrust,
        .reach = 20,
        .step = fixed.sub(0.3),
        .invulnerable = true,
    },
    // the parry window is the active part; a missed parry recovers in full (no cancel)
    .parry = .{
        .windup = 1,
        .active = 12,
        .recover = 18,
        .motion = .guard,
        .step = 0,
        .stamina = 4,
    },
    .flurry = .{
        .windup = 1,
        .active = 3,
        .recover = 2,
        .motion = .shiv,
        .damage = 10,
        .poise = 1,
        .reach = 14,
        .sweep = 16,
        .step = fixed.sub(0.2),
        .stamina = fight_weapon_dreck.flurry_stamina,
        .chain_from = 5,
        .cancel_from = 5,
        .niche = .{ .held = .flurry },
    },
    .rip = .{
        .windup = 2,
        .active = 5,
        .recover = 16,
        .motion = .rip_back,
        .damage = 40,
        .poise = 4,
        .reach = 14,
        .sweep = 24,
        .stamina = 3,
        .chain = .light1,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .late_light = branch_move.late_light,
    .late_heavy = branch_move.late_heavy,
    .lunge = branch_move.lunge,
    .back_cut = branch_move.back_cut,
    .side_cut = branch_move.side_cut,
    .finisher = branch_move.finisher,
    .caught = combat.unreleased,
    .catch_cut = combat.unreleased,
    .whirl = combat.unreleased,
    .reel = combat.unreleased,
    .leap = combat.unreleased,
    .reach_level = combat.unreleased,
    .reach_run = combat.unreleased,
    .run_hop = combat.unreleased,
    .stage1 = combat.unreleased,
    .stage2 = combat.unreleased,
    .stage3 = combat.unreleased,
    .stage4 = combat.unreleased,
    .stage5 = combat.unreleased,
    .arm_light1 = combat.unreleased,
    .arm_light2 = combat.unreleased,
    .arm_light3 = combat.unreleased,
    .arm_light4 = combat.unreleased,
    .arm_heavy1 = combat.unreleased,
    .arm_heavy2 = combat.unreleased,
    .arm_heavy3 = combat.unreleased,
    .arm_heavy4 = combat.unreleased,
});
