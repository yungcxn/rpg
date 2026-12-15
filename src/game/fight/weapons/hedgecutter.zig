//! Hedgecutter, the plain sword: the moves every class starts from

const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
const forms_wolf = @import("../forms/wolf.zig");
const dreck = @import("dreck.zig");
const branch_moves = @import("../branch_moves.zig");

pub const class: combat.Class = .{ .hone = 10, .bag = true };
pub const finish = combat.Class.heavy_charges;
// its moves are the base every class starts from
pub const moves = .{};
// stick tricks on the lights, a late chop, a finisher after a landed heavy; the order is the
// priority: the first row that fits wins, and no row fits means the plain chain
pub const branches: []const BranchRow = &.{
    .{ .from = .lights, .press = .light, .want = .back, .to = .back_cut },
    .{ .from = .lights, .press = .light, .want = .side, .to = .side_cut, .turn = true },
    .{ .from = .lights, .press = .heavy, .want = .forward, .to = .lunge },
    .{ .from = .heavies, .press = .light, .hit = true, .to = .finisher },
    .{ .from = .early_lights, .press = .light, .at = 4, .to = .late_light },
};
pub const sounds: Sounds = .{ .swing = .swing, .hit = .clank, .motions = .{
    .back_cut = .swing_flick,
    .turn = .swing_whirl,
    .held = .swing_late,
} };
pub const hit_sprays: [3][]const FxSpray = .{
    &.{FxSpray.of(.spark, 3, 0.6, 1.4, 1.2)},
    &.{},
    &.{.{ .kind = .spark, .count = 3, .spread = 0.5, .speed = 0.8, .lift = 0.4, .up = true }},
};

// the plain sword (Hedgecutter): damage, poise and motions every class starts from
// lights chip 1 poise, heavies 4, the charged swing 8; a heavy chains into the second heavy
// and back
pub const base_moves = combat.Table.init(.{
    .light1 = .{
        .windup = 5,
        .active = 6,
        .recover = 12,
        .motion = .swing,
        .damage = 10,
        .poise = 1,
        .stamina = 5,
        .chain_from = 11,
        .cancel_from = 15,
        .charges = true,
    },
    // a backhand, a little quicker
    .light2 = .{
        .windup = 4,
        .active = 6,
        .recover = 12,
        .motion = .back,
        .damage = 10,
        .poise = 1,
        .stamina = 5,
        .chain_from = 10,
        .cancel_from = 14,
        .charges = true,
    },
    // the sword's finisher: bigger, steps further, recovers longer, then the chain starts over
    .light3 = .{
        .windup = 8,
        .active = 7,
        .recover = 18,
        .motion = .chop,
        .damage = 20,
        .poise = 1,
        .reach = 22,
        .sweep = 30,
        .step = 1.0,
        .stamina = 6,
        .chain_from = 15,
        .cancel_from = 22,
        .charges = true,
    },
    // a stab to end a long chain (Glowy's)
    .light4 = .{
        .windup = 6,
        .active = 6,
        .recover = 16,
        .motion = .thrust,
        .damage = 20,
        .poise = 1,
        .reach = 24,
        .sweep = 20,
        .step = 1.2,
        .stamina = 6,
        .chain_from = 12,
        .cancel_from = 20,
        .charges = true,
    },
    .heavy = .{
        .windup = 14,
        .active = 7,
        .recover = 20,
        .motion = .chop,
        .damage = 20,
        .poise = 4,
        .reach = 22,
        .sweep = 32,
        .step = 0.8,
        .stamina = 8,
        .chain = .light1,
        .chain_heavy = .heavy2,
        .chain_from = 24,
        .cancel_from = 26,
    },
    // the heavy after a heavy: a wide sweep, the chop carried on, a little sooner
    .heavy2 = .{
        .windup = 12,
        .active = 7,
        .recover = 22,
        .motion = .sweep,
        .damage = 20,
        .poise = 4,
        .reach = 22,
        .sweep = 36,
        .step = 1.0,
        .stamina = 8,
        .chain = .light1,
        .chain_from = 23,
        .cancel_from = 26,
    },
    // held attack: the stance while it charges; it ends by release (`charge_full`)
    .charge = .{ .windup = combat.charge_max, .active = 0, .recover = 0, .motion = .chop },
    .charged = .{
        .windup = 14,
        .active = 8,
        .recover = 22,
        .motion = .chop,
        .damage = 30,
        .poise = 8,
        .reach = 26,
        .sweep = 36,
        .step = 1.4,
        .stamina = 10,
        .cancel_from = 30,
    },
    // out of a roll: a quick thrust, narrow
    .roll_attack = .{
        .windup = 3,
        .active = 6,
        .recover = 14,
        .motion = .back,
        .damage = 10,
        .poise = 1,
        .reach = 20,
        .sweep = 18,
        .step = 1.5,
        .stamina = 5,
        .chain = .light2,
        .chain_from = 9,
        .cancel_from = 16,
    },
    // out of a sprint: a lunge that carries the run
    .sprint_attack = .{
        .windup = 6,
        .active = 8,
        .recover = 16,
        .motion = .thrust,
        .damage = 20,
        .poise = 2,
        .reach = 22,
        .sweep = 24,
        .step = 2.0,
        .stamina = 8,
        .chain = .light2,
        .chain_from = 14,
        .cancel_from = 20,
    },
    // into an open mob (parried or its bar broken): untouchable, `riposte_heavies` heavies
    .riposte = .{
        .windup = 10,
        .active = 6,
        .recover = 20,
        .motion = .thrust,
        .reach = 20,
        .step = 0.3,
        .invulnerable = true,
    },
    // the parry window is the active part; a missed parry recovers in full (no cancel); the
    // guard stands
    .parry = .{
        .windup = 1,
        .active = 12,
        .recover = 18,
        .motion = .guard,
        .step = 0,
        .stamina = 4,
    },
    .howl = forms_wolf.howl,
    .flurry = .{
        .windup = 1,
        .active = 3,
        .recover = 2,
        .motion = .shiv,
        .damage = 10,
        .poise = 1,
        .reach = 14,
        .sweep = 16,
        .step = 0.2,
        .stamina = dreck.flurry_stamina,
        .chain_from = 5,
        .cancel_from = 5,
        .niche = .{ .held = .flurry },
    },
    .rip = .{
        .windup = 2,
        .active = 5,
        .recover = 16,
        .motion = .rip_back,
        .damage = 40,
        .poise = 4,
        .reach = 14,
        .sweep = 24,
        .stamina = 3,
        .chain = .light1,
        .chain_from = 12,
        .cancel_from = 16,
    },
    .late_light = branch_moves.late_light,
    .late_heavy = branch_moves.late_heavy,
    .lunge = branch_moves.lunge,
    .back_cut = branch_moves.back_cut,
    .side_cut = branch_moves.side_cut,
    .finisher = branch_moves.finisher,
    .caught = combat.unreleased,
    .catch_cut = combat.unreleased,
    .whirl = combat.unreleased,
    .reel = combat.unreleased,
    .leap = combat.unreleased,
    .level = combat.unreleased,
    .ram = combat.unreleased,
    .ram_hop = combat.unreleased,
    .level1 = combat.unreleased,
    .level2 = combat.unreleased,
    .level3 = combat.unreleased,
    .level4 = combat.unreleased,
    .level5 = combat.unreleased,
});
