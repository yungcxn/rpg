//! the moves only a branch reaches (late cuts, lunge, back and side cuts, the finisher), per class

const engine_fixed = @import("engine:fixed.zig");
const std = @import("std");
const combat = @import("combat.zig");

fn tuned(comptime base: combat.Spec, comptime delta: anytype) combat.Spec {
    var spec = base;
    for (std.meta.fieldNames(@TypeOf(delta))) |field| @field(spec, field) = @field(delta, field);
    return spec;
}

// a light pressed late in a chain's recover: out of a held coil, a chop that starts the chain
// over
pub const late_light: combat.Spec = .{
    .windup = 6,
    .active = 6,
    .recover = 14,
    .motion = .held,
    .smear = .late,
    .damage = 10,
    .poise = 1,
    .reach = 20,
    .sweep = 28,
    .step = engine_fixed.sub(0.8),
    .stamina = 6,
    .chain = .light1,
    .chain_from = 12,
    .cancel_from = 18,
};
// a heavy pressed late: the wide sweep a beat after the first blow
pub const late_heavy: combat.Spec = .{
    .windup = 12,
    .active = 7,
    .recover = 22,
    .motion = .sweep,
    .damage = 20,
    .poise = 4,
    .reach = 22,
    .sweep = 36,
    .step = engine_fixed.sub(1.0),
    .stamina = 8,
    .chain = .light1,
    .chain_from = 22,
    .cancel_from = 26,
};
// heavy with the stick ahead: a long thrust that carries the player forward
pub const lunge: combat.Spec = .{
    .windup = 12,
    .active = 6,
    .recover = 22,
    .motion = .thrust,
    .smear = .lunge,
    .damage = 20,
    .poise = 3,
    .reach = 28,
    .sweep = 18,
    .step = engine_fixed.sub(2.4),
    .stamina = 8,
    .chain = .light1,
    .chain_from = 21,
    .cancel_from = 28,
};
// light with the stick back: a backhand that steps away from the target
pub const back_cut: combat.Spec = .{
    .windup = 4,
    .active = 6,
    .recover = 12,
    .motion = .back_cut,
    .damage = 10,
    .poise = 1,
    .reach = 20,
    .sweep = 30,
    .step = engine_fixed.sub(-1.0),
    .stamina = 5,
    .chain = .light1,
    .chain_from = 10,
    .cancel_from = 14,
};
// light with the stick to the side: the body turns into a wide cut
pub const side_cut: combat.Spec = .{
    .windup = 5,
    .active = 6,
    .recover = 12,
    .motion = .turn,
    .damage = 10,
    .poise = 1,
    .reach = 20,
    .sweep = 34,
    .step = engine_fixed.sub(0.3),
    .stamina = 5,
    .chain = .light1,
    .chain_from = 11,
    .cancel_from = 15,
};
// after a blow that landed: the big finishing chop
pub const finisher: combat.Spec = .{
    .windup = 10,
    .active = 7,
    .recover = 22,
    .motion = .chop,
    .smear = .finisher,
    .damage = 30,
    .poise = 4,
    .reach = 24,
    .sweep = 34,
    .step = engine_fixed.sub(1.2),
    .stamina = 8,
    .chain = .light1,
    .chain_from = 20,
    .cancel_from = 28,
};

pub const bridgebreaker = .{
    .late_heavy = tuned(late_heavy, .{
        .smear = .late_heavy,
        .windup = 18,
        .recover = 28,
        .damage = 30,
        .poise = 6,
        .reach = 30,
        .sweep = 44,
        .stamina = 10,
        .chain_from = 28,
        .cancel_from = 36,
    }),
    .lunge = tuned(lunge, .{
        .motion = .long_lunge,
        .smear = .baked,
        .windup = 18,
        .active = 7,
        .recover = 26,
        .damage = 30,
        .poise = 6,
        .reach = 34,
        .step = engine_fixed.sub(2.6),
        .stamina = 10,
        .chain_from = 27,
        .cancel_from = 36,
    }),
    .finisher = tuned(finisher, .{
        .windup = 16,
        .active = 8,
        .recover = 28,
        .damage = 40,
        .poise = 8,
        .reach = 30,
        .sweep = 44,
        .stamina = 10,
        .chain_from = 28,
        .cancel_from = 38,
    }),
};

pub const glowy = .{
    .late_light = tuned(late_light, .{
        .windup = 3,
        .active = 5,
        .recover = 10,
        .reach = 20,
        .stamina = 4,
        .chain_from = 8,
        .cancel_from = 12,
    }),
    .lunge = tuned(lunge, .{
        .windup = 6,
        .active = 6,
        .recover = 14,
        .damage = 20,
        .poise = 2,
        .reach = 34,
        .step = engine_fixed.sub(2.8),
        .stamina = 5,
        .chain_from = 12,
        .cancel_from = 17,
    }),
    .back_cut = tuned(back_cut, .{
        .windup = 3,
        .active = 5,
        .recover = 10,
        .stamina = 4,
        .chain_from = 8,
        .cancel_from = 11,
    }),
    .side_cut = tuned(side_cut, .{
        .windup = 3,
        .active = 5,
        .recover = 10,
        .stamina = 4,
        .chain_from = 8,
        .cancel_from = 12,
    }),
    .finisher = tuned(finisher, .{
        .windup = 6,
        .active = 6,
        .recover = 16,
        .poise = 3,
        .reach = 28,
        .stamina = 5,
        .chain_from = 12,
        .cancel_from = 18,
    }),
};
