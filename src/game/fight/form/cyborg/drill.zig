//! the cyborg's lance drill: its keys, its moves by level, its bodies

const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_drill = @import("../../../art/form/cyborg/drill.zig");

/// a thrust, a thrust, the last blow; held the bit stays in the foe; the heavy goes below
/// which: system/weapon/Drill.zig
pub const bores: combat.Move = .arm_light1;
pub const lasts: combat.Move = .arm_light2;
/// the short way below of a tap
pub const digs: combat.Move = .arm_light3;
pub const dives: combat.Move = .arm_heavy1;
pub const burrows: combat.Move = .arm_heavy2;
pub const leaps: combat.Move = .arm_heavy3;
pub const hops: combat.Move = .arm_heavy4;

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 3,
    .keys = .{
        .light = .{ .tap = .light1, .hold = bores, .let_go = lasts },
        .heavy = .{ .tap = dives, .hold = burrows, .let_go = leaps },
    },
};

/// the tick the bit comes out ahead and the one it strikes: the first and the second thrust
pub const thrust_from = [2]u32{ 16, 8 };
pub const thrust_blow = [2]u32{ 18, 10 };
/// boring: the first bite, then one each so many ticks
pub const first_bite = 2;
pub const bite_every = 10;
/// the last blow: gathered so long; at level 1 it bites as he lands, bores on, flings
pub const gathers = 16;
pub const steps_blow = 18;
const steps_ticks = 24;
pub const flings = 38;
/// from level 2 on he flies, brakes, turns round to those he threw up
pub const flies = 20;
pub const flight_px = [3]f32{ 0, 50, 72 };
pub const brakes = 20;
pub const lands = gathers + flies;
pub const turns_round = lands + brakes;
/// crouched, off the ground, under it
pub const jumps = 12;
pub const under = 30;
pub const digs_ticks = 18;
/// out of the ground: the tick it strikes, how long he is in the air
pub const bursts = 2;
pub const hop_air = 32;
pub const leap_air = 42;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

/// per move what differs from the hedgecutter's (fight/class.zig)
fn table(comptime gain: usize) Moves {
    return .{
        .light1 = .{
            .windup = thrust_from[0],
            .active = 8,
            .recover = 16,
            .damage = 6 + gain,
            .poise = 1,
            .chain = .light2,
            .chain_from = 28,
            .cancel_from = 26,
        },
        .light2 = .{
            .windup = thrust_from[1],
            .active = 8,
            .recover = 14,
            .damage = 7 + gain,
            .poise = 1,
            .chain = .light3,
            .chain_from = 18,
            .cancel_from = 18,
        },
        .light3 = last(gain),
        .arm_light1 = .{
            .active = 8,
            .recover = 8,
            .damage = 3 + gain,
            .cancel_from = 8,
            .niche = .{ .walk = fixed.sub(0.55), .drain = 8 },
        },
        .arm_light2 = last(gain),
        .arm_light3 = .{
            .active = digs_ticks,
            .recover = 4,
            .cancel_from = digs_ticks,
            .invulnerable = true,
        },
        // on water and boards he does not go down and pays nothing
        .arm_heavy1 = .{
            .windup = under,
            .recover = 4,
            .cancel_from = under + 4,
            .stamina = 6,
            .niche = .{ .pays_late = true },
        },
        .arm_heavy2 = .{
            .active = 8,
            .recover = 8,
            .cancel_from = combat.never,
            .niche = .{ .walk = fixed.sub(2.25), .drain = 24 },
            .invulnerable = true,
        },
        .arm_heavy3 = .{
            .windup = bursts,
            .active = leap_air - bursts,
            .recover = 14,
            .damage = 14 + 3 * gain,
            .poise = 3,
            .chain_from = leap_air + 4,
            .cancel_from = leap_air,
        },
        .arm_heavy4 = .{
            .windup = bursts,
            .active = hop_air - bursts,
            .recover = 14,
            .damage = 9 + 2 * gain,
            .poise = 2,
            .chain_from = hop_air + 2,
            .cancel_from = hop_air,
        },
    };
}

fn last(gain: usize) Swing {
    return .{
        .windup = gathers,
        .active = if (gain == 0) steps_ticks else flies,
        .recover = if (gain == 0) 20 else brakes + 6,
        .damage = 12 + 3 * gain,
        .poise = 3,
        .chain_from = if (gain == 0) 50 else turns_round,
        .cancel_from = if (gain == 0) 42 else lands + 8,
    };
}

const Swing = struct {
    windup: u16 = 0,
    active: u16 = 4,
    recover: u16,
    cast: combat.Cast = .own,
    step: i32 = 0,
    damage: u16 = 0,
    poise: u8 = 0,
    stamina: u16 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = dives,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
    invulnerable: bool = false,
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    arm_light3: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
    arm_heavy4: Swing,
};

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_drill_swing_1, .hit = .cyborg_drill_hit1_1 };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/drill.zig)
pub const bodies: []const Shown = &.{
    .{ .move = .light1, .body = &art_form_cyborg_drill.thrusts },
    .{ .move = .light2, .body = &art_form_cyborg_drill.thrusts_on },
    .{ .move = .light3, .body = &art_form_cyborg_drill.steps_through },
    .{ .move = .light3, .gain = 1, .body = &art_form_cyborg_drill.flies_through },
    .{ .move = bores, .body = &art_form_cyborg_drill.bores },
    .{ .move = lasts, .body = &art_form_cyborg_drill.steps_through },
    .{ .move = lasts, .gain = 1, .body = &art_form_cyborg_drill.flies_through },
    .{ .move = digs, .body = &art_form_cyborg_drill.below },
    .{ .move = dives, .body = &art_form_cyborg_drill.dives },
    .{ .move = burrows, .body = &art_form_cyborg_drill.below },
    .{ .move = leaps, .body = &art_form_cyborg_drill.leaps_out },
    .{ .move = hops, .body = &art_form_cyborg_drill.hops_out },
};
