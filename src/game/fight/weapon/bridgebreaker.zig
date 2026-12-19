//! Bridgebreaker: slow and wide, hits hard and breaks bars

const engine_fixed = @import("engine:fixed.zig");
const branch_move = @import("../branch_move.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

pub const class: combat.Class = .{
    .lights = 2,
    .armor = true,
    .guard_break = true,
    .bag = true,
    .roll = combat.heavy_roll,
};
pub const finish = combat.Class.heavy_charges;
pub const branches: []const BranchRow = &.{
    .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
    .{ .from = .heavies, .press = .light, .hit = true, .to = .finisher },
    .{ .from = .last_light, .press = .heavy, .hit = true, .to = .finisher },
    .{ .from = .heavies, .press = .heavy, .at = 6, .to = .late_heavy },
};
pub const sounds: Sounds = .{
    .swing = .swing_bridgebreaker,
    .hit = .clank_heavy,
    .motions = .{
        .long_lunge = .lunge_bridgebreaker,
    },
    .levels = .{
        .{ .hit = .bridge_rivet },
        .{ .swing = .bridge_truss_hoot, .hit = .bridge_truss_ring },
        .{ .swing = .bridge_span_groan, .hit = .bridge_span_boom },
    },
};
// the painted span's flakes: its hit stronger than the others (the user 2026-12-07)
const span_flakes = 8;
pub const hit_sprays: [3][]const FxSpray = .{
    &.{FxSpray.of(.clod, 4, 1.0, 1.0, 1.6)},
    &.{FxSpray.of(.spark, 2, 1.2, 1.6, 1.0)},
    &.{ FxSpray.of(.paint, span_flakes, 1.4, 1.2, 1.4), FxSpray.of(.spark, 3, 0.8, 1.6, 1.2) },
};

pub const moves = .{
    .light1 = .{
        .windup = 10,
        .active = 7,
        .recover = 18,
        .damage = 20,
        .poise = 2,
        .reach = 26,
        .sweep = 36,
        .step = engine_fixed.sub(0.8),
        .stamina = 8,
        .chain_from = 17,
        .cancel_from = 24,
    },
    .light2 = .{
        .windup = 12,
        .active = 8,
        .recover = 24,
        .damage = 30,
        .poise = 2,
        .reach = 28,
        .sweep = 40,
        .step = engine_fixed.sub(1.2),
        .stamina = 9,
        .chain_from = 20,
        .cancel_from = 30,
    },
    .heavy = .{
        .windup = 22,
        .active = 8,
        .recover = 26,
        .damage = 30,
        .poise = 6,
        .reach = 28,
        .sweep = 40,
        .step = engine_fixed.sub(1.0),
        .stamina = 10,
        .chain_from = 30,
        .cancel_from = 36,
    },
    .heavy2 = .{
        .windup = 18,
        .active = 8,
        .recover = 28,
        .damage = 30,
        .poise = 6,
        .reach = 30,
        .sweep = 44,
        .step = engine_fixed.sub(1.2),
        .stamina = 10,
        .chain_from = 28,
        .cancel_from = 36,
    },
    .charged = .{
        .windup = 22,
        .active = 9,
        .recover = 30,
        .damage = 40,
        .poise = 12,
        .reach = 32,
        .sweep = 44,
        .step = engine_fixed.sub(1.8),
        .stamina = 13,
        .cancel_from = 40,
    },
    .roll_attack = .{
        .windup = 6,
        .active = 7,
        .recover = 20,
        .damage = 20,
        .poise = 2,
        .reach = 24,
        .sweep = 24,
        .step = engine_fixed.sub(1.6),
        .stamina = 8,
        .chain_from = 13,
        .cancel_from = 22,
    },
    // the greatsword raised back over the shoulder, brought down ahead
    .sprint_attack = .{
        .windup = 10,
        .active = 9,
        .recover = 22,
        .motion = .chop,
        .damage = 30,
        .poise = 4,
        .reach = 26,
        .sweep = 30,
        .step = engine_fixed.sub(2.2),
        .stamina = 10,
        .chain_from = 19,
        .cancel_from = 28,
    },
    .riposte = .{ .windup = 14, .active = 7, .recover = 24, .reach = 24 },
    .parry = .{ .windup = 2, .recover = 22 },
    .late_heavy = branch_move.bridgebreaker.late_heavy,
    .lunge = branch_move.bridgebreaker.lunge,
    .finisher = branch_move.bridgebreaker.finisher,
};
