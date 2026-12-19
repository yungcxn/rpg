//! Back To Ashes, the fire scroll: fireballs, inferno bomb, fire circle (kb/design/combat.txt)

const combat = @import("../combat.zig");
const FightSounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

pub const class: combat.Class = .{ .lights = 2, .kind = .scroll, .bag = true };
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: FightSounds = .{ .swing = .claw, .hit = .rake };
pub const hit_sprays = Spray.none;

// the heavy lights or puts out the fire circle, its mana drawn while it burns
pub const moves = .{
    .light1 = combat.Spec{
        .windup = 8,
        .active = 2,
        .recover = 14,
        .motion = .read_fire,
        .damage = 10,
        .poise = 1,
        .mana = 4,
        .cast = .twin_balls,
        .charges = true,
        .chain_from = 10,
        .cancel_from = 14,
    },
    .light2 = combat.Spec{
        .windup = 8,
        .active = 2,
        .recover = 18,
        .motion = .read_fire,
        .damage = 20,
        .poise = 1,
        .mana = 4,
        .cast = .twin_balls,
        .charges = true,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .heavy = combat.Spec{
        .windup = 10,
        .active = 2,
        .recover = 14,
        .motion = .read_fire,
        .damage = 10,
        .poise = 1,
        .mana = 3,
        .cast = .fire_circle,
        .chain_from = 14,
        .cancel_from = 18,
    },
    .charge = combat.Spec{
        .windup = combat.charge_max,
        .active = 0,
        .recover = 0,
        .motion = .read_fire_hold,
    },
    .charged = combat.Spec{
        .windup = 8,
        .active = 2,
        .recover = 24,
        .motion = .read_fire,
        .damage = 40,
        .poise = 6,
        .mana = 11,
        .cast = .inferno,
        .chain_from = 26,
        .cancel_from = 28,
    },
};
