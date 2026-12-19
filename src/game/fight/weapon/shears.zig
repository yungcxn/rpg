//! Shears, the twin daggers: snip pairs, the scissor snap, the run (kb/design/weapons.txt)

const engine_fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

// ticks into a snip's active part the off hand's blade cuts again, a bit weaker: tenths of
// the first cut's damage
pub const second_cut = 4;
const second_tenths = 7;
// ticks a mob the scissor snap caught stays gripped, standing where it is
pub const grip_ticks = 20;
// the run through (system/weapon/Shears.zig): a mob or the dummy whose near edge lies within
// `run_reach` px ahead in the run's lane is run past at `run_speed` a tick, the player ending
// `run_past` px beyond its far edge (at most `run_most`); with none a plain dash at `dash_speed`
// over the whole run (subpixels)
pub const dash_speed = engine_fixed.sub(4);
pub const run_speed = engine_fixed.sub(10);
pub const run_reach = 40;
pub const run_past = 4;
pub const run_most = engine_fixed.sub(112);

pub fn second(damage: u16) u16 {
    return @intCast((@as(u32, damage) * second_tenths + 5) / 10);
}

// the lights that cut twice, one blade then the other
pub fn snips(move: combat.Move) bool {
    return switch (move) {
        .light1, .light2, .light3, .roll_attack => true,
        else => false,
    };
}

// the finisher closes both blades on the target as an X; the heavy grips what it snaps shut on,
// the charged heavy runs through the mob in front and turns round behind it
pub const class: combat.Class = .{ .lights = 4, .bag = true };
pub const finish = combat.Class.heavy_charges;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .shears_snip,
    .hit = .shears_hit,
    .clink = .shears_clink,
    .motions = .{
        .shears_snap = .shears_snap,
        .shears_shear = .shears_shear,
        .shears_run = .shears_run,
    },
    .levels = .{
        .{},
        .{ .swing = .shears_needle_zing, .hit = .shears_needle_prick },
        .{ .swing = .shears_spring_sproing, .hit = .shears_spring_snap },
    },
};
// the split half throws steel slivers, the needle and spring shears fleece
pub const hit_sprays: [3][]const FxSpray = .{
    &.{FxSpray.of(.spark, 2, 0.6, 1.2, 1.0)},
    &.{FxSpray.of(.tuft, 3, 1.0, 0.8, 0.8)},
    &.{ FxSpray.of(.tuft, 4, 1.2, 0.9, 1.0), FxSpray.of(.spark, 2, 0.6, 1.4, 1.0) },
};
pub const moves = .{
    .light1 = .{
        .windup = 4,
        .active = 8,
        .recover = 10,
        .motion = .shears_cross,
        .reach = 14,
        .sweep = 20,
        .step = engine_fixed.sub(0.5),
        .stamina = 4,
        .chain_from = 12,
        .cancel_from = 15,
    },
    .light2 = .{
        .windup = 4,
        .active = 8,
        .recover = 10,
        .motion = .shears_back,
        .reach = 14,
        .sweep = 20,
        .step = engine_fixed.sub(0.5),
        .stamina = 4,
        .chain_from = 12,
        .cancel_from = 15,
    },
    .light3 = .{
        .windup = 4,
        .active = 8,
        .recover = 10,
        .motion = .shears_cross,
        .reach = 14,
        .sweep = 22,
        .step = engine_fixed.sub(0.5),
        .stamina = 4,
        .chain_from = 12,
        .cancel_from = 15,
    },
    .light4 = .{
        .windup = 7,
        .active = 6,
        .recover = 16,
        .motion = .shears_snap,
        .damage = 20,
        .poise = 2,
        .reach = 16,
        .sweep = 18,
        .step = engine_fixed.sub(0.8),
        .stamina = 6,
        .chain_from = 14,
        .cancel_from = 20,
    },
    .heavy = .{
        .windup = 12,
        .active = 6,
        .recover = 16,
        .motion = .shears_shear,
        .damage = 30,
        .poise = 4,
        .reach = 16,
        .sweep = 22,
        .step = engine_fixed.sub(0.4),
        .stamina = 8,
        .chain_from = 18,
        .cancel_from = 24,
    },
    .heavy2 = .{
        .windup = 8,
        .active = 6,
        .recover = 18,
        .motion = .shears_shear,
        .damage = 30,
        .poise = 4,
        .reach = 16,
        .sweep = 22,
        .step = engine_fixed.sub(0.4),
        .stamina = 8,
        .chain_from = 16,
        .cancel_from = 24,
    },
    .charge = .{ .motion = .shears_run },
    .charged = .{
        .windup = 10,
        .active = 12,
        .recover = 14,
        .motion = .shears_run,
        .damage = 40,
        .poise = 5,
        .reach = 16,
        .sweep = 22,
        .step = 0,
        .stamina = 10,
        .invulnerable = true,
        .cancel_from = 30,
    },
    .roll_attack = .{
        .motion = .shears_cross,
        .reach = 14,
        .sweep = 18,
        .step = engine_fixed.sub(1.0),
    },
    .sprint_attack = .{
        .motion = .shears_run,
        .reach = 16,
        .sweep = 16,
        .step = engine_fixed.sub(2.0),
    },
    .riposte = .{ .motion = .shears_snap },
};

test "every snip's second blade cuts inside its active part, after the first" {
    const std = @import("std");
    for (std.enums.values(combat.Move)) |move| {
        const spec = @import("../class.zig").spec(.shears, move);
        if (snips(move)) try std.testing.expect(spec.active > second_cut);
    }
}
