//! Glowy, the light blade: quick and light; its charged heavy throws it (system/weapon/Glowy.zig)

const engine_fixed = @import("engine:fixed.zig");
const branch_move = @import("../branch_move.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

pub const class: combat.Class = .{ .bag = true, .lights = 4 };
pub const finish = combat.Class.heavy_charges;
// the sword's, but the finisher comes off a landed last light
pub const branches: []const BranchRow = &.{
    .{ .from = .lights, .press = .light, .want = .back, .to = .back_cut },
    .{ .from = .lights, .press = .light, .want = .side, .to = .side_cut, .turn = true },
    .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
    .{ .from = .last_light, .press = .heavy, .hit = true, .to = .finisher },
    .{ .from = .early_lights, .press = .light, .at = 4, .to = .late_light },
};
pub const sounds: Sounds = .{ .swing = .swing_glowy, .hit = .sizzle_hit, .motions = .{
    .back_cut = .glowy_flick,
    .turn = .glowy_whirl,
    .held = .glowy_late,
    .glowy_throw = .glowy_throw,
}, .levels = .{ .{}, .{ .hit = .glowy_gleam_2 }, .{ .hit = .glowy_gleam_3 } } };
pub const hit_sprays: [3][]const FxSpray = .{
    &.{},
    &.{},
    &.{FxSpray.of(.ember, 3, 0.8, 0.5, 0.6)},
};

// the full charge throws the blade; caught it costs a beat, caught with a light it cuts at once
pub const moves = .{
    .light1 = .{
        .windup = 3,
        .active = 5,
        .recover = 9,
        .reach = 20,
        .step = engine_fixed.sub(0.6),
        .stamina = 4,
        .chain_from = 8,
        .cancel_from = 11,
    },
    .light2 = .{
        .windup = 3,
        .active = 5,
        .recover = 9,
        .reach = 20,
        .step = engine_fixed.sub(0.6),
        .stamina = 4,
        .chain_from = 8,
        .cancel_from = 11,
    },
    .light3 = .{
        .windup = 3,
        .active = 5,
        .recover = 10,
        .motion = .swing,
        .damage = 10,
        .reach = 20,
        .sweep = 26,
        .step = engine_fixed.sub(0.6),
        .stamina = 4,
        .chain_from = 8,
        .cancel_from = 12,
    },
    .light4 = .{
        .windup = 5,
        .active = 6,
        .recover = 14,
        .motion = .stab,
        .stamina = 5,
        .chain_from = 11,
        .cancel_from = 16,
    },
    .heavy = .{
        .windup = 10,
        .active = 6,
        .recover = 16,
        .poise = 3,
        .reach = 24,
        .stamina = 6,
        .chain_from = 16,
        .cancel_from = 20,
    },
    .heavy2 = .{
        .windup = 9,
        .active = 6,
        .recover = 16,
        .motion = .stab,
        .poise = 3,
        .reach = 26,
        .sweep = 20,
        .step = engine_fixed.sub(1.4),
        .stamina = 6,
        .chain_from = 15,
        .cancel_from = 20,
    },
    // the held heavy coils for the throw, the blade laid back at the hip
    .charge = .{ .motion = .glowy_throw },
    // the throw: the blade leaves the hand as the release comes (Shots glowy), the arm follows
    // through; its blow is the blade's (Shots.specs glowy poise)
    .charged = .{
        .windup = 10,
        .active = 4,
        .recover = 12,
        .motion = .glowy_throw,
        .stamina = 9,
        .cancel_from = 18,
    },
    .roll_attack = .{
        .windup = 2,
        .active = 5,
        .recover = 12,
        .reach = 22,
        .step = engine_fixed.sub(1.6),
        .stamina = 4,
        .chain_from = 7,
        .cancel_from = 13,
    },
    .sprint_attack = .{
        .windup = 4,
        .active = 7,
        .recover = 14,
        .poise = 1,
        .reach = 24,
        .step = engine_fixed.sub(2.2),
        .stamina = 6,
        .chain_from = 11,
        .cancel_from = 17,
    },
    .caught = .{ .windup = 0, .active = 0, .recover = 14, .motion = .glowy_catch, .step = 0 },
    .catch_cut = .{
        .windup = 1,
        .active = 5,
        .recover = 12,
        .motion = .swing,
        .damage = 20,
        .poise = 3,
        .reach = 22,
        .sweep = 30,
        .step = engine_fixed.sub(1.0),
        .cancel_from = 12,
    },
    .riposte = .{ .windup = 8, .recover = 18 },
    .parry = .{ .recover = 16 },
    .late_light = branch_move.glowy.late_light,
    .lunge = branch_move.glowy.lunge,
    .back_cut = branch_move.glowy.back_cut,
    .side_cut = branch_move.glowy.side_cut,
    .finisher = branch_move.glowy.finisher,
};
