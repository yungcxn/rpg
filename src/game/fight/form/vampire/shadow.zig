//! the vampire's Shadow: its moves in ticks (kb/design/forms.txt), the jaws, the wings, the abyss

const combat = @import("../../combat.zig");
const weapon_set = @import("weapon_set.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");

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
// every move is heard by its own system (system/weapon/Shadow.zig); the riposte's own two
pub const sounds: Sounds = .{ .swing = .vamp_shadow_run, .hit = .vamp_shadow_jaw };
pub const hit_sprays = Spray.none;

// ticks a hold takes to its full charge, and runs at most
pub const full = 72;
const hold_most = 600;
/// ticks held to the crescent's second and third size; the third from level 2
pub const stages = [_]u16{ 32, 54 };

/// the tick the coat is out as wings and may strike
pub const unfurled = 20;
/// from the let go to the crescent leaving the stroke, to the coat back on him
pub const thrown_after = 4;
pub const worn_after = 22;

// the abyss from the let go, in ticks (the mockup's frames): the stroke springs him off, gone from
// the dive on; into the ground, the beast out of it, down on its spot, the clap, he rises, stands
pub const abyss = struct {
    pub const dive = 6;
    pub const under = 14;
    pub const burst = 20;
    pub const land = 40;
    pub const clap = 46;
    pub const rise = 50;
    pub const stood = 60;
    const total = 66;
    /// a whole bar of the first vessel (Skilltree.start_vessel 25)
    pub const mana = 24;
};
const crescent_mana = 6;

pub const moves = .{
    .light1 = light(20),
    .light2 = light(22),
    .heavy = stroke,
    .heavy2 = stroke,
    .channel = .{ .windup = hold_most, .active = 0, .recover = 0, .motion = .jaws_hold },
    // the palm lifted, what it held climbs out
    .channeled = .{
        .windup = 0,
        .active = 2,
        .recover = 14,
        .motion = .jaws_end,
        .cast = .own,
        .chain = .light1,
        .chain_from = 8,
        .cancel_from = 4,
    },
    .charge = .{ .windup = hold_most, .active = 0, .recover = 0, .motion = .wings },
    .charged = stroke,
    // held to full at level 3 (Player.niche.taut)
    .finisher = .{
        .windup = 0,
        .active = abyss.stood,
        .recover = abyss.total - abyss.stood,
        .motion = .abyss,
        .damage = 60,
        .poise = 8,
        .step = 0,
        .cast = .own,
        .stamina = 0,
        .mana = abyss.mana,
        .charges = false,
        .invulnerable = true,
        .chain_from = abyss.stood,
        .cancel_from = abyss.stood,
    },
    .roll_attack = light(20),
    .sprint_attack = light(20),
    .riposte = .{ .windup = 8, .active = 6, .recover = 18, .motion = .jaws, .reach = 20 },
};

const Light = struct {
    windup: u16 = 8,
    active: u16 = 6,
    recover: u16,
    motion: combat.Motion = .jaws,
    damage: u16 = 9,
    poise: u8 = 1,
    step: i32 = 0,
    cast: combat.Cast = .own,
    stamina: u16 = 3,
    charges: bool = true,
    chain_from: u16 = 18,
    cancel_from: u16 = 16,
    niche: struct { stance: combat.Move } = .{ .stance = .channel },
};

// the jaws: beckoned (the wind up), then his shadow runs; held on, he kneels into the channel
fn light(recover: u16) Light {
    return .{ .recover = recover };
}

// the coat unfurls (the wind up), one beat throws the crescent, the coat is tossed and worn again
const stroke = .{
    .windup = unfurled,
    .active = 8,
    .recover = 36,
    .motion = .stroke,
    .damage = 16,
    .poise = 4,
    .step = 0,
    .cast = .own,
    .stamina = 0,
    .mana = crescent_mana,
    .charges = true,
    .chain = .light1,
    .chain_from = unfurled + worn_after,
    .cancel_from = unfurled + 14,
};
