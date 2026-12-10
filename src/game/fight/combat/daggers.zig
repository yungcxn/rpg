//! Shears, the twin daggers (kb/design.txt Shears moves): snip pairs, the scissor snap, the run

const combat = @import("../combat.zig");
const Class = combat.Class;
const Move = combat.Move;

// ticks into a snip's active part the off hand's blade cuts again
pub const second_cut = 4;
// ticks a machine the scissor snap caught stays gripped, standing where it is
pub const grip_ticks = 20;
// the run through (Game/Shears.zig Run): a machine whose near edge lies within `run_reach` px
// ahead in the run's lane is run past, the player ending `run_past` px beyond its far edge (at
// most `run_most`); with none it is a plain dash of `run_px`
pub const run_px = 48.0;
pub const run_reach = 40.0;
pub const run_past = 4.0;
pub const run_most = 112.0;

// the lights that cut twice, one blade then the other
pub fn snips(m: Move) bool {
    return switch (m) {
        .light1, .light2, .light3, .roll_attack => true,
        else => false,
    };
}

// quick snip pairs, three of them, then the snap finisher closing both blades on the target as
// an X; the heavy spreads them wide and snaps them shut, gripping what it caught, the second
// heavy snaps again; the charged heavy runs through the machine in front and turns round
// behind it
pub const class: Class = .{ .lights = 4 };
pub const moves = .{
    .light1 = .{
        .windup = 4,
        .active = 8,
        .recover = 10,
        .motion = .daggers_cross,
        .reach = 14,
        .sweep = 20,
        .step = 0.5,
        .stamina = 16,
        .chain_from = 12,
        .cancel_from = 15,
    },
    .light2 = .{
        .windup = 4,
        .active = 8,
        .recover = 10,
        .motion = .daggers_back,
        .reach = 14,
        .sweep = 20,
        .step = 0.5,
        .stamina = 16,
        .chain_from = 12,
        .cancel_from = 15,
    },
    .light3 = .{
        .windup = 4,
        .active = 8,
        .recover = 10,
        .motion = .daggers_cross,
        .reach = 14,
        .sweep = 22,
        .step = 0.5,
        .stamina = 16,
        .chain_from = 12,
        .cancel_from = 15,
    },
    .light4 = .{
        .windup = 7,
        .active = 6,
        .recover = 16,
        .motion = .daggers_snap,
        .damage = 2,
        .poise = 2,
        .reach = 16,
        .sweep = 18,
        .step = 0.8,
        .stamina = 22,
        .chain_from = 14,
        .cancel_from = 20,
    },
    .heavy = .{
        .windup = 12,
        .active = 6,
        .recover = 16,
        .motion = .daggers_shear,
        .damage = 3,
        .poise = 4,
        .reach = 16,
        .sweep = 22,
        .step = 0.4,
        .stamina = 32,
        .chain_from = 18,
        .cancel_from = 24,
    },
    .heavy2 = .{
        .windup = 8,
        .active = 6,
        .recover = 18,
        .motion = .daggers_shear,
        .damage = 3,
        .poise = 4,
        .reach = 16,
        .sweep = 22,
        .step = 0.4,
        .stamina = 32,
        .chain_from = 16,
        .cancel_from = 24,
    },
    .charge = .{ .motion = .daggers_run },
    .charged = .{
        .windup = 10,
        .active = 12,
        .recover = 14,
        .motion = .daggers_run,
        .damage = 4,
        .poise = 5,
        .reach = 16,
        .sweep = 22,
        .step = 0,
        .stamina = 40,
        .invulnerable = true,
        .cancel_from = 30,
    },
    .roll_attack = .{ .motion = .daggers_cross, .reach = 14, .sweep = 18, .step = 1.0 },
    .sprint_attack = .{ .motion = .daggers_run, .reach = 16, .sweep = 16, .step = 2.0 },
    .riposte = .{ .motion = .daggers_snap },
};

test "every snip's second blade cuts inside its active part, after the first" {
    const std = @import("std");
    for (std.enums.values(Move)) |m| {
        if (snips(m)) try std.testing.expect(combat.spec(.daggers, m).active > second_cut);
    }
}
