//! the vampire's Bloodslash: its moves in ticks, what each costs and deals (kb/design/forms.txt)

const combat = @import("../../combat.zig");
const weapon_set = @import("weapon_set.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const blades = @import("../../../art/form/vampire/blades.zig");

pub const class: combat.Class = .{
    .kind = .form,
    .own_hit_look = true,
    .stop = weapon_set.stop,
    .lights = 2,
    .walks_from = null,
    .charge = .{ .min = 0, .full = full, .max = hold_most },
};
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .vamp_blade_over, .hit = .vamp_blade_cut };
pub const hit_sprays = Spray.none;

/// ticks a hold takes to its full charge, counted from its press
pub const full = 68;
const hold_most = 600;

/// ticks from the press to the circle opening, to the whirl's first turn
pub const light_windup = 8;
pub const heavy_windup = 12;

/// the set drinks nothing, it spends blood stacks, never his own hp (kb/design/forms.txt): with
/// none left the light swings a dry blade that cuts this share as deep, all else does not start
pub const dry_share = 2;
pub const swing_stacks = 1;
pub const forge_stacks = 2;
pub const whirl_stacks = 1;
/// the held whirl's next stack, and the ticks it spins at most
pub const whirl_paid_every = 60;
pub const whirl_most = 4 * whirl_paid_every;

/// px past his feet the flying sword cuts, by level; level 3's backhand runs on into a thrust
pub const swing_reach = [3]i32{ 46, 52, 56 };
pub const thrust_reach = 74;
pub const thrust_damage = 10;

/// a held whirl's cut (a pressed one deals its move's damage) and a blade shot out of it
pub const hold_cut = 8;
pub const shot_damage = 16;

pub const Forge = struct { size: f32, circle: f32, far: f32 };
/// the great sword by level: its size (the circle's), px its hilt flies out
pub const forges = [3]Forge{
    .{ .size = 0.6, .circle = 0.75, .far = 70 },
    .{ .size = 0.8, .circle = 0.87, .far = 102 },
    .{ .size = 1, .circle = 1, .far = 132 },
};

pub const Hold = struct { blades: u8, widen: f32, shot: f32 };
/// the held whirl by level: the blades it grows to, px its orbit widens, px they are shot out
/// (none: they vanish)
pub const holds = [3]Hold{
    .{ .blades = 5, .widen = 6, .shot = 0 },
    .{ .blades = 7, .widen = 10, .shot = 74 },
    .{ .blades = blades.whirl_blades_most, .widen = 14, .shot = 130 },
};

pub const moves = .{
    .light1 = over,
    .light2 = back,
    .heavy = heavy,
    .heavy2 = heavy,
    .channel = .{ .windup = hold_most, .active = 0, .recover = 0, .motion = .forge },
    .channeled = .{
        .windup = 0,
        .active = 12,
        .recover = 20,
        .motion = .forge_throw,
        .damage = 50,
        .poise = 5,
        .cast = .own,
        .stamina = 0,
        .charges = false,
        .chain_from = 20,
        .cancel_from = 16,
    },
    .charge = .{ .windup = hold_most, .active = 0, .recover = 0, .motion = .whirl_hold },
    .charged = .{
        .windup = 0,
        .active = 10,
        .recover = 20,
        .motion = .whirl_shot,
        .damage = shot_damage,
        .poise = 3,
        .cast = .own,
        .stamina = 0,
        .charges = false,
        .chain_from = 20,
        .cancel_from = 16,
    },
    .roll_attack = over,
    .sprint_attack = over,
    .riposte = .{
        .windup = light_windup,
        .active = 6,
        .recover = 18,
        .motion = .blood_sword,
        .reach = 34,
        .sweep = 30,
    },
};

const over = .{
    .windup = light_windup,
    .active = 6,
    .recover = 14,
    .motion = .blood_sword,
    .damage = 14,
    .poise = 1,
    .sweep = 34,
    .step = 0,
    .cast = .own,
    .stamina = 3,
    .charges = true,
    .chain_from = 16,
    .cancel_from = 18,
    .niche = .{ .stance = .channel },
};
const back = .{
    .windup = 7,
    .active = 6,
    .recover = 19,
    .motion = .blood_sword_back,
    .damage = 14,
    .poise = 1,
    .sweep = 34,
    .step = 0,
    .cast = .own,
    .stamina = 3,
    .charges = true,
    .chain_from = 18,
    .cancel_from = 20,
    .niche = .{ .stance = .channel },
};
// its blades spin as long as their level's (art/form/vampire/blades.zig) through the recover; a
// roll or parry may cut them off once they are up to speed
const heavy = .{
    .windup = heavy_windup,
    .active = 12,
    .recover = 50,
    .motion = .whirl_blades,
    .damage = 16,
    .poise = 3,
    .step = 0,
    .cast = .own,
    .stamina = 9,
    .charges = true,
    .chain_from = 58,
    .cancel_from = 32,
};

// px he floats up into the held whirl, over so many ticks once the hold begins
const hover_px = 3;
const hover_ticks = 18;

/// px the held whirl lifts the body at tick `ticks` of the hold
pub fn hover(ticks: u32) f32 {
    const into: f32 = @floatFromInt(ticks -| heavy_windup);
    return hover_px * @min(1, into / hover_ticks);
}
