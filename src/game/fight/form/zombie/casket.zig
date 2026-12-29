//! The Nails: his box; its arms strike, its lid shuts on who it takes in, he only pulls its chain

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const nailed_box = @import("../../../art/form/zombie/nailed_box.zig");
const acts = @import("../wolf/acts.zig");

const Tables = zombie_pack.Tables;
pub const Strips = Tables.Of(.box);
const levels = zombie_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1 },
        .heavy = .{ .tap = .heavy, .hold = chews, .let_go = spits },
    },
};

/// heavy held: the lid goes on and on; let go or out of breath who is in there is thrown out
pub const chews: combat.Move = .arm_heavy1;
pub const spits: combat.Move = .arm_heavy2;

pub const Act = enum { reaches, takes, chews, spits };
pub const act_of = acts.Of(Act, .init(.{
    .reaches = .light1,
    .takes = .heavy,
    .chews = chews,
    .spits = spits,
})).act;

/// what the box does by itself, in ticks; the kit's frame is two of them (game/jaws.py)
pub const reach = struct {
    /// its arms come out, each strikes a little after the one before
    pub const arms_out = 6;
    pub const strikes_from = 14;
    pub const strikes_apart = 4;
    pub const strike_ticks = 6;
    /// after the last one is due they hang on whom they struck, then go home
    pub const stays = 12;
    pub const home_ticks = 16;
    pub const lid_falls = 10;
    pub const lid_ticks = 8;
};
/// one arm has him and brings him in
pub const fetch = struct {
    pub const arm_out = 8;
    pub const goes_at_him = 16;
    pub const has_him = 22;
    pub const pulls = 26;
    pub const in = 44;
};
/// the lid falls to on him, that is the blow, and opens again
pub const bite = struct {
    pub const shuts = 4;
    pub const opens = 10;
    pub const ticks = 20;
};
pub const spit = struct {
    pub const out = 4;
    pub const lid_falls = 28;
    pub const ticks = 38;
};
/// one too big to go in: it is hauled up to the box, the lid bites it there
pub const grab = struct {
    pub const arm_out = 8;
    pub const has_it = 18;
    pub const hauled = 38;
    pub const bite_ticks = 18;
    pub const bite_opens = 8;
    pub const ends = 10;
};

/// blows of the lid on a tap
pub const bites = [levels]u8{ 2, 3, 4 };
/// stacks of fearshock who is thrown out has; a big one always one
pub const fears = [levels]u2{ 1, 2, 3 };
/// px he makes room for a big one
pub const makes_room = 6;

pub fn arm_damage(gain: usize) u16 {
    return ([levels]u16{ 9, 10, 11 })[gain];
}
pub fn bite_damage(gain: usize) u16 {
    return ([levels]u16{ 9, 10, 11 })[gain];
}

/// ticks till every arm is home again
fn arms_home(gain: usize) u16 {
    const most: u16 = nailed_box.arms[gain];
    return reach.strikes_from + reach.stays + reach.strikes_apart * (most + 1);
}

/// ticks of the whole tap, if it finds one
fn chewed(gain: usize) u16 {
    return fetch.in + bite.ticks * @as(u16, bites[gain]) + spit.ticks;
}

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

/// parts of a point of stamina a tick, two points a bite
const chews_drain = 24;
/// px a tick the stick walks him while the lid is at it
const walks = fixed.sub(0.5);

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
    heavy: Blow,
    arm_heavy1: Blow,
    arm_heavy2: Blow,
};

fn table(comptime gain: usize) Moves {
    const again = arms_home(gain);
    const last_strike = reach.strikes_from + reach.strike_ticks +
        reach.strikes_apart * @as(u16, nailed_box.arms[gain]);
    const reaches: Blow = .{
        .windup = reach.strikes_from,
        .recover = @max(ticks_of(.pull), again) - reach.strikes_from - 1,
        .damage = arm_damage(gain),
        .poise = 1,
        .stamina = 5,
        .chain = .light1,
        .chain_from = again,
        .cancel_from = last_strike,
    };
    return .{
        .light1 = reaches,
        // never pressed: his keys name his moves
        .roll_attack = reaches,
        .sprint_attack = reaches,
        // the key still held as the first one is in goes on into the held one
        .heavy = .{
            .windup = fetch.in,
            .recover = chewed(gain) - fetch.in - 1,
            .damage = bite_damage(gain),
            .poise = 2,
            .stamina = 9,
            .chain = .light1,
            .chain_from = chewed(gain) - 8,
            .cancel_from = fetch.in + 1,
            .niche = .{ .walk = walks },
        },
        .arm_heavy1 = .{
            .windup = 0,
            .recover = 1,
            .cancel_from = 1,
            .damage = bite_damage(gain),
            .niche = .{ .drain = chews_drain, .walk = walks },
        },
        .arm_heavy2 = .{
            .windup = 0,
            .recover = ticks_of(.pull) - 1,
            .chain = .light1,
            .chain_from = spit.ticks,
            .cancel_from = spit.lid_falls,
        },
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: stand-ins, until his own are picked (zombie-sounds)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .thud };
pub const hit_sprays = Spray.none;

/// the strip runs alike at every level and to every side (test)
pub fn ticks_of(strip: Strips.Move) u16 {
    return Strips.ticks(strip, 1, .right);
}

test "casket: he pulls as long at every level and to every side" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (1..levels + 1) |level| for (facings) |facing| {
        try t.expectEqual(ticks_of(.pull), Strips.ticks(.pull, @intCast(level), facing));
    };
}

test "casket: a level more has more arms, more bites, more fear, and none comes before the last" {
    const t = std.testing;
    for (0..levels - 1) |gain| {
        try t.expect(bites[gain] < bites[gain + 1] and fears[gain] < fears[gain + 1]);
        try t.expect(bite_damage(gain) < bite_damage(gain + 1));
        try t.expect(arms_home(gain) < arms_home(gain + 1));
    }
    inline for (.{ moves, raised[0], raised[1] }) |own| {
        const whole = own.light1.windup + own.light1.active + own.light1.recover;
        try t.expect(own.light1.chain_from <= whole);
        try t.expect(own.light1.cancel_from <= own.light1.chain_from);
    }
}
