//! the wolf's moves: claws, the pounce and the howl

const combat = @import("../combat.zig");
const Spec = combat.Spec;

// the werewolf's howl: mobs around it stagger (it breaks a grazer's bar); it costs wolf
// time, no mana
pub const howl: Spec = .{
    .windup = 10,
    .active = 4,
    .recover = 24,
    .motion = .howl,
    .poise = 2,
    .cast = .howl,
    .chain = .light1,
    .chain_from = 14,
    .cancel_from = 20,
};

// the werewolf: claws (swipe, swipe, maul), a long pounce for heavy and charged (a second
// pounce after the first; its weight costs: 35, charged 45), the claws quick and cheap; no
// parry (its form cannot) and no mana spells, the howl instead
pub const moves = .{
    .light1 = .{
        .windup = 3,
        .active = 5,
        .recover = 8,
        .motion = .claw,
        .sweep = 28,
        .step = 1.0,
        .stamina = 12,
        .chain_from = 8,
        .cancel_from = 10,
    },
    .light2 = .{
        .windup = 3,
        .active = 5,
        .recover = 8,
        .motion = .claw,
        .sweep = 28,
        .step = 1.0,
        .stamina = 12,
        .chain_from = 8,
        .cancel_from = 10,
    },
    .light3 = .{
        .windup = 6,
        .active = 6,
        .recover = 14,
        .motion = .claw,
        .reach = 20,
        .sweep = 32,
        .step = 1.4,
        .stamina = 18,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .heavy = .{
        .windup = 10,
        .active = 10,
        .recover = 16,
        .motion = .pounce,
        .reach = 20,
        .sweep = 28,
        .step = 3.0,
        .stamina = 35,
        .chain_from = 20,
        .cancel_from = 24,
    },
    .heavy2 = .{
        .windup = 8,
        .active = 10,
        .recover = 16,
        .motion = .pounce,
        .reach = 20,
        .sweep = 28,
        .step = 3.0,
        .stamina = 35,
        .chain_from = 18,
        .cancel_from = 24,
    },
    .charge = .{ .motion = .pounce },
    .charged = .{
        .windup = 10,
        .active = 12,
        .recover = 18,
        .motion = .pounce,
        .reach = 24,
        .sweep = 32,
        .step = 3.6,
        .stamina = 45,
    },
    .roll_attack = .{
        .windup = 2,
        .active = 5,
        .recover = 10,
        .motion = .claw,
        .sweep = 22,
        .step = 1.8,
        .stamina = 12,
        .chain_from = 7,
        .cancel_from = 11,
    },
    .sprint_attack = .{
        .windup = 4,
        .active = 8,
        .recover = 12,
        .motion = .claw,
        .sweep = 26,
        .step = 2.8,
        .stamina = 18,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .riposte = .{ .windup = 8, .active = 6, .recover = 16, .motion = .claw, .reach = 18 },
};
