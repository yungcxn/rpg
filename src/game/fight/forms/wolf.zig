//! the wolf's moves: claws, the pounce and the howl

const combat = @import("../combat.zig");
const BranchRow = @import("../BranchRow.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");

// the werewolf's howl: mobs around it stagger (it breaks a grazer's bar); it costs wolf
// time, no mana
pub const howl: combat.Spec = .{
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

// the claws, the wolf's class (fight/classes.zig files)
pub const claws = struct {
    pub const class: combat.Class = .{ .spell = .howl, .finale = .howl, .kind = .form };
    pub const moves = claw_moves;
    pub const finish = combat.Class.as_built;
    pub const branches: []const BranchRow = &.{};
    pub const sounds: Sounds = .{ .swing = .claw, .hit = .rake, .clink = .wolf_scrape };
    pub const hit_sprays = FxSpray.none;
};

// the werewolf: claws (swipe, swipe, maul), a long pounce for heavy and charged (a second
// pounce after the first; its weight costs: 35, charged 45), the claws quick and cheap; no
// parry (its form cannot) and no mana spells, the howl instead
const claw_moves = .{
    .light1 = .{
        .windup = 3,
        .active = 5,
        .recover = 8,
        .motion = .claw,
        .sweep = 28,
        .step = 1.0,
        .stamina = 3,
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
        .stamina = 3,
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
        .stamina = 5,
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
        .stamina = 9,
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
        .stamina = 9,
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
        .stamina = 11,
    },
    .roll_attack = .{
        .windup = 2,
        .active = 5,
        .recover = 10,
        .motion = .claw,
        .sweep = 22,
        .step = 1.8,
        .stamina = 3,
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
        .stamina = 5,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .riposte = .{ .windup = 8, .active = 6, .recover = 16, .motion = .claw, .reach = 18 },
};
