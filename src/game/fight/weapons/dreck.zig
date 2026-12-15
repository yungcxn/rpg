//! Dreck, the never washed knife: stabs, the flurry, the stuck heavy and the rip

const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

// Dreck, the never washed knife (kb/design/weapons.txt Dreck): the fastest lights and the shortest
// reach; three quick stabs and a backhand rip; light still held after the rip keeps stabbing
// (a stab every 6 ticks, `flurry_stamina` each) until the bar runs dry; the heavy stab sticks
// in a struck mob up to `rip_window` ticks, a heavy press rips it out; the second heavy drags
// the blade across the whole body (the gunk is systems/weapons/dreck.zig)
pub const flurry_stamina = 1;
pub const rip_window = 40;
pub const class: combat.Class = .{ .lights = 4, .bag = true };
pub const finish = combat.Class.as_built;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .dreck_shiv,
    .hit = .dreck_hit,
    .clink = .dreck_clink,
    .motions = .{
        .shiv_low = .dreck_shiv_low,
        .rip_back = .dreck_rip,
        .twist = .dreck_twist,
        .drag = .dreck_drag,
    },
};
pub const hit_sprays = FxSpray.none;

pub const moves = .{
    .light1 = .{
        .windup = 3,
        .active = 4,
        .recover = 9,
        .motion = .shiv,
        .reach = 14,
        .sweep = 18,
        .step = 0.8,
        .stamina = 3,
        .chain_from = 8,
        .cancel_from = 10,
        .charges = false,
        .niche = .{ .held = .flurry },
    },
    .light2 = .{
        .windup = 3,
        .active = 4,
        .recover = 9,
        .motion = .shiv_low,
        .reach = 14,
        .sweep = 18,
        .step = 0.8,
        .stamina = 3,
        .chain_from = 8,
        .cancel_from = 10,
        .charges = false,
        .niche = .{ .held = .flurry },
    },
    .light3 = .{
        .windup = 3,
        .active = 4,
        .recover = 9,
        .motion = .shiv,
        .damage = 10,
        .reach = 14,
        .sweep = 18,
        .step = 0.8,
        .stamina = 3,
        .chain_from = 8,
        .cancel_from = 10,
        .charges = false,
        .niche = .{ .held = .flurry },
    },
    .light4 = .{
        .windup = 6,
        .active = 5,
        .recover = 16,
        .motion = .rip_back,
        .damage = 20,
        .poise = 2,
        .reach = 14,
        .sweep = 30,
        .step = 0.4,
        .stamina = 5,
        .chain_from = 13,
        .cancel_from = 18,
        .charges = false,
        .niche = .{ .held = .flurry },
    },
    .heavy = .{
        .windup = 8,
        .active = 4,
        .recover = 18,
        .motion = .twist,
        .damage = 20,
        .poise = 3,
        .reach = 14,
        .sweep = 18,
        .step = 1.0,
        .stamina = 6,
        .chain_from = 12,
        .cancel_from = 22,
        .niche = .{ .stick = rip_window },
    },
    .heavy2 = .{
        .windup = 10,
        .active = 8,
        .recover = 18,
        .motion = .drag,
        .damage = 20,
        .poise = 3,
        .reach = 15,
        .sweep = 40,
        .step = 0.4,
        .stamina = 8,
        .chain_from = 20,
        .cancel_from = 24,
    },
};
