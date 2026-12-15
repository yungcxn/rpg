//! A Billion Volt, the thunder scroll's moves: forked bolts, the called strike, the big one
// (kb/design/combat.txt magic)

const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

// A Billion Volt's forks: a bolt chips `bolt_poise` where it lands
pub const bolt_poise = 1;
const fork1: combat.Spec = .{
    .windup = 6,
    .active = 2,
    .recover = 14,
    .motion = .read_thunder,
    .damage = 10,
    .poise = bolt_poise,
    .mana = 5,
    .cast = .fork,
    .chain_from = 8,
    .cancel_from = 12,
};
const fork2: combat.Spec = .{
    .windup = 5,
    .active = 2,
    .recover = 14,
    .motion = .read_thunder,
    .damage = 10,
    .poise = bolt_poise,
    .mana = 5,
    .cast = .fork,
    .chain_from = 7,
    .cancel_from = 12,
};
pub const class: combat.Class = .{ .casts = true, .kind = .scroll, .bag = true };
pub const finish = combat.Class.as_built;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .claw, .hit = .rake };
pub const hit_sprays = FxSpray.none;

// A Billion Volt, the thunder scroll: two forked bolts and a bigger one that jumps twice on the
// attack key; heavy a called strike a beat after, held past `charge_full` the big strike
// (kb/design/combat.txt magic)
pub const moves = .{
    .light1 = fork1,
    .light2 = fork2,
    .light3 = combat.Spec{
        .windup = 9,
        .active = 2,
        .recover = 18,
        .motion = .read_thunder,
        .damage = 20,
        .poise = 2,
        .mana = 8,
        .cast = .fork_big,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .heavy = combat.Spec{
        .windup = 12,
        .active = 2,
        .recover = 20,
        .motion = .read_thunder,
        .damage = 20,
        .poise = 3,
        .mana = 10,
        .cast = .strike,
        .charges = true,
        .chain_from = 18,
        .cancel_from = 22,
    },
    .charge = combat.Spec{
        .windup = combat.charge_max,
        .active = 0,
        .recover = 0,
        .motion = .read_thunder_hold,
    },
    .charged = combat.Spec{
        .windup = 6,
        .active = 2,
        .recover = 24,
        .motion = .read_thunder,
        .damage = 40,
        .poise = 6,
        .mana = 15,
        .cast = .strike_big,
        .chain_from = 24,
        .cancel_from = 26,
    },
};
