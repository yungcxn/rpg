//! Fallow, the scythe: low wide reaps, the hook and the reaping dash

const engine_fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

pub const class: combat.Class = .{ .bag = true };
pub const finish = combat.Class.heavy_charges;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .fallow_reap,
    .hit = .fallow_hit,
    .clink = .fallow_clink,
    .motions = .{
        .back = .fallow_back,
        .chop = .fallow_hook,
        .thrust = .fallow_dash,
    },
    .levels = .{
        .{},
        .{ .swing = .fallow_sap_fling, .hit = .fallow_squirt },
        .{ .swing = .fallow_glass_sing, .hit = .fallow_glass_crack },
    },
};
// its poison spurts out of the body instead (system/fx/particle.zig poison_spurts)
pub const hit_sprays = FxSpray.none;

// kb/design/weapons.txt Fallow; the hook's drag: system/weapon/fallow.zig; the heavy carries
// the player along the facing, the second dashes back; the charged whirls a turn more a level
pub const moves = .{
    .light1 = .{
        .windup = 7,
        .active = 7,
        .recover = 14,
        .motion = .reap,
        .reach = 16,
        .sweep = 46,
        .step = engine_fixed.sub(0.6),
        .stamina = 6,
        .chain_from = 14,
        .cancel_from = 18,
    },
    .light2 = .{
        .windup = 6,
        .active = 7,
        .recover = 14,
        .motion = .back_reap,
        .reach = 16,
        .sweep = 44,
        .step = engine_fixed.sub(0.6),
        .stamina = 6,
        .chain_from = 13,
        .cancel_from = 17,
    },
    .light3 = .{
        .windup = 9,
        .active = 6,
        .recover = 20,
        .motion = .hook,
        .damage = 20,
        .poise = 2,
        .reach = 24,
        .sweep = 22,
        .step = 0,
        .stamina = 7,
        .chain_from = 16,
        .cancel_from = 22,
    },
    .heavy = .{
        .windup = 12,
        .active = 12,
        .recover = 18,
        .motion = .dash,
        .reach = 14,
        .sweep = 30,
        .step = engine_fixed.sub(dash_px / 12),
        .stamina = 9,
        .chain_from = 24,
        .cancel_from = 28,
    },
    .heavy2 = .{
        .windup = 6,
        .active = 12,
        .recover = 20,
        .motion = .dash,
        .poise = 4,
        .reach = 14,
        .sweep = 30,
        .step = -engine_fixed.sub(dash_px / 12),
        .stamina = 9,
        .chain_from = 20,
        .cancel_from = 26,
    },
    .charged = .{
        .windup = 12,
        .active = 18,
        .recover = 22,
        .motion = .spin,
        .reach = 16,
        .sweep = 32,
        .step = engine_fixed.sub(80.0 / 18.0),
        .niche = .{ .whirls = 2, .turn_carry = engine_fixed.sub(20) },
        .stamina = 11,
        .cancel_from = 36,
    },
    .charge = .{ .motion = .spin },
    .parry = .{ .motion = .fallow_guard },
    .riposte = .{ .motion = .dash },
    .roll_attack = .{
        .motion = .reap,
        .reach = 16,
        .sweep = 40,
        .step = engine_fixed.sub(1.2),
        .stamina = 6,
    },
    .sprint_attack = .{
        .windup = 6,
        .active = 8,
        .recover = 16,
        .motion = .reap,
        .reach = 16,
        .sweep = 44,
        .step = engine_fixed.sub(2.2),
        .stamina = 8,
    },
};
// px the reaping dash carries the player
pub const dash_px = 48.0;
