//! the vampire's Veinleash: its moves in ticks (kb/design/forms.txt)

const combat = @import("../../combat.zig");
const weapon_set = @import("weapon_set.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");

pub const class: combat.Class = .{
    .kind = .form,
    .own_hit_look = true,
    .stop = weapon_set.stop,
    .lights = 2,
    .walks_from = null,
    .charge = .{ .min = 0, .full = stage_ticks[0], .max = hold_most },
};
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .vamp_lash, .hit = .vamp_lash_crack };
pub const hit_sprays = Spray.none;

// ticks the reel is held to each stage of its charge (a level opens each, the last the mockup's
// full), and at most
pub const stage_ticks = [3]u16{ 40, 64, 88 };
const hold_most = 600;

// the heavy with a vein out is turned into one of two answers as it starts (system/weapon/Vein.zig
// answer): `.reel` hauls the light mobs up and slams them, `.leap` tears the vein out of a heavy
// one too; with none it is the crimson reel, let go before its first stage `.finisher`: nothing
pub const moves = .{
    .light1 = lash(.lash, 16),
    .light2 = lash(.lash_across, 22),
    .heavy = sweep(true, 0),
    .heavy2 = sweep(true, 0),
    .charge = .{ .windup = hold_most, .active = 0, .recover = 0, .motion = .reel_hold },
    .charged = sweep(false, 10),
    .finisher = .{
        .windup = 0,
        .active = 0,
        .recover = slack_ticks,
        .motion = .reel_hold,
        .step = 0,
        .stamina = 0,
        .cancel_from = 6,
        .chain_from = 10,
    },
    .reel = .{
        .windup = haul_up,
        .active = haul_land - haul_up,
        .recover = 22,
        .motion = .haul,
        .damage = 26,
        .poise = 5,
        .step = 0,
        .cast = .own,
        .stamina = 0,
        .chain_from = haul_land + 8,
        .cancel_from = haul_land + 8,
    },
    .leap = .{
        .windup = haul_up,
        .active = tear_rip - haul_up,
        .recover = 28,
        .motion = .tear,
        .damage = 34,
        .poise = 7,
        .step = 0,
        .cast = .own,
        .stamina = 0,
        .chain_from = tear_rip + 12,
        .cancel_from = tear_rip + 12,
    },
    .roll_attack = lash(.lash, 18),
    .sprint_attack = lash(.lash, 18),
    .riposte = .{ .windup = 10, .active = 4, .recover = 18, .motion = .lash, .reach = 24 },
};

const slack_ticks = 20;
// ticks into the haul the mobs leave the ground, hang at the top, fall and land
pub const haul_up = 8;
pub const haul_top = 20;
pub const haul_slam = 28;
pub const haul_land = 32;
// ticks into the tear his feet slip toward the mob, plant again, the vein comes out
pub const tear_slip = 20;
pub const tear_brace = 26;
pub const tear_rip = 40;
// ticks a lash winds before it cracks
const lash_wind = 10;

fn lash(motion: combat.Motion, recover: u16) Lash {
    return .{ .motion = motion, .recover = recover };
}

const Lash = struct {
    windup: u16 = lash_wind,
    active: u16 = 4,
    recover: u16,
    motion: combat.Motion,
    damage: u16 = 8,
    poise: u8 = 1,
    // the lane the first lash cracks down, from the feet: the whip's reach past the hand
    reach: i32 = 58,
    sweep: i32 = 24,
    step: i32 = 0,
    cast: combat.Cast = .own,
    stamina: u16 = 3,
    charges: bool = false,
    chain_from: u16 = lash_wind + 8,
    cancel_from: u16 = lash_wind + 10,
};

fn sweep(charges: bool, mana: u16) Sweep {
    return .{
        .charges = charges,
        .mana = mana,
        .stamina = if (charges) 9 else 0,
        .damage = if (charges) 18 else 40,
        .poise = if (charges) 3 else 5,
    };
}

const Sweep = struct {
    windup: u16 = 14,
    active: u16 = 16,
    recover: u16 = 24,
    motion: combat.Motion = .reel,
    // the tap's; a stage of the charge its share (system/weapon/Vein.zig reel_stages)
    damage: u16,
    poise: u8,
    step: i32 = 0,
    cast: combat.Cast = .own,
    stamina: u16,
    mana: u16,
    charges: bool,
    chain_from: u16 = 38,
    cancel_from: u16 = 38,
};
