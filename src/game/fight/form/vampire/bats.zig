//! the vampire's Batcall: its moves in ticks (kb/design/forms.txt)

const fixed = @import("engine:fixed.zig");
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
    .charge = .{ .min = 0, .full = full, .max = hold_most },
};
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .vamp_flick, .hit = .vamp_nip };
pub const hit_sprays = Spray.none;

// ticks the held heavy takes to its full charge, and a hold runs at most
pub const full = 90;
const hold_most = 600;
// ticks a light must be held (counted from its press) for the cloud to go: its first stage, then
// the second, bigger one (from level 2); let go sooner it is a flick
pub const cloud_from = 42;
pub const cloud_whole_from = 58;
// a ward bat strikes for this share of the heavy's damage (the riposte deals three whole ones)
pub const ward_share = 3;

pub const moves = .{
    .light1 = flick(8, 20),
    .light2 = flick(12, 22),
    .heavy = heavy,
    .heavy2 = heavy,
    .channel = .{ .windup = hold_most, .active = 0, .recover = 0, .motion = .gather },
    .channeled = .{
        .windup = 0,
        .active = 12,
        .recover = 22,
        .motion = .cloud,
        .damage = 14,
        .poise = 3,
        .cast = .own,
        .mana = 12,
        .charges = false,
        .chain_from = 20,
        .cancel_from = 18,
    },
    .charge = .{ .windup = hold_most, .active = 0, .recover = 0, .motion = .ward_hold },
    // drawn in and gone, the dash, the spiral the body grows back out of, the settle
    .charged = .{
        .windup = 8,
        .active = 12,
        .recover = 28,
        .motion = .rush,
        .damage = 40,
        .poise = 5,
        .step = 0,
        .cast = .own,
        .stamina = 0,
        .charges = false,
        .invulnerable = true,
        .chain_from = 36,
        .cancel_from = 34,
        .niche = .{
            .lance = fixed.sub(82),
            .lance_gains = .{ fixed.sub(24), fixed.sub(78) },
        },
    },
    .roll_attack = flick(8, 20),
    .sprint_attack = flick(8, 20),
    .riposte = .{ .windup = 10, .active = 10, .recover = 12, .motion = .flick, .reach = 26 },
};

// a nip's damage; the bats come in to the hand over the wind up and leave it over the active part
fn flick(comptime recover: u16, comptime chain_from: u16) struct {
    windup: u16 = 10,
    active: u16 = 10,
    recover: u16 = recover,
    motion: combat.Motion = .flick,
    damage: u16 = 5,
    poise: u8 = 1,
    step: i32 = 0,
    cast: combat.Cast = .own,
    stamina: u16 = 3,
    charges: bool = true,
    chain_from: u16 = chain_from,
    cancel_from: u16 = chain_from + 1,
    niche: struct { stance: combat.Move = .channel } = .{},
} {
    return .{};
}

// the ward costs a mana point a bat (system/weapon/Bats.zig), no stamina
const heavy = .{
    .windup = 12,
    .active = 14,
    .recover = 14,
    .motion = .ward,
    .damage = 18,
    .poise = 2,
    .step = 0,
    .cast = .own,
    .stamina = 0,
    .charges = true,
    .chain_from = 26,
    .cancel_from = 26,
};
