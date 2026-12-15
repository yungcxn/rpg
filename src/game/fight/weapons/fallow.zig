//! Fallow, the scythe: low wide reaps, the hook and the reaping dash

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
};
// its poison spurts out of the body instead (systems/fx/particles.zig poison_spurts)
pub const hit_sprays = FxSpray.none;

// Fallow, the scythe (kb/design/weapons.txt Fallow): the reaper; low wide reaps (the widest sweep,
// short reach), the hook last (the tip reaches, the drag: systems/weapons/fallow.zig); the heavy is
// the reaping dash, the whole player carried along the facing with the blade out, the second
// heavy dashes back, the charged one long, whirling twice round and a turn more a level
pub const moves = .{
    .light1 = .{
        .windup = 7,
        .active = 7,
        .recover = 14,
        .motion = .reap,
        .reach = 16,
        .sweep = 46,
        .step = 0.6,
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
        .step = 0.6,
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
        .step = dash_px / 12,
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
        .step = -dash_px / 12,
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
        .step = 80.0 / 18.0,
        .niche = .{ .whirls = 2, .turn_px = 20 },
        .stamina = 11,
        .cancel_from = 36,
    },
    // the charge holds the spin's wind up, the parry the scythe up, the riposte a reaping dash
    .charge = .{ .motion = .spin },
    .parry = .{ .motion = .fallow_guard },
    .riposte = .{ .motion = .dash },
    .roll_attack = .{ .motion = .reap, .reach = 16, .sweep = 40, .step = 1.2, .stamina = 6 },
    .sprint_attack = .{
        .windup = 6,
        .active = 8,
        .recover = 16,
        .motion = .reap,
        .reach = 16,
        .sweep = 44,
        .step = 2.2,
        .stamina = 8,
    },
};
// px the reaping dash carries the player
pub const dash_px = 48.0;
