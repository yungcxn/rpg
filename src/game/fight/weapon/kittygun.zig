//! Kittygun, the cat that shoots: bursts, full auto, the shotgun blast, the recoil hop, the pounce
const engine_fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
// kb/design/weapons.txt Kittygun; the rounds and the pounce: system/weapon/Kittygun.zig

// px the bullets fly (the burst's mid range) and px across the pull reaches there: the ground a
// round covers, paid for in stamina (fight/balance.zig)
const range = 96;
const pull_width = 48;
// px the shotgun's cone covers ahead and across at level 1
const blast_range = 32;
const blast_width = 36;
// stamina a round: range is paid for, the most a hp of any class (fight/balance.zig)
const round_stamina = 2;

// the held light after a burst fires on, one round a cycle, the player walking slowly; the
// heavy blasts, the second heavy blasts again and its kick hops the player back
pub const class: combat.Class = .{ .bag = true };
pub const finish = combat.Class.heavy_charges;
pub const branches: []const BranchRow = &.{};
// the rounds' reports and strikes are their own (entity/Shots.zig); `hit` is the pounce's rake
pub const sounds: Sounds = .{ .swing = .kitty_raise, .hit = .kitty_rake };

/// the cat's voice at each level (the black tom, the ginger, the snow kitten): the spit under a
/// blast, the growl of the charge, the pounce's yowl, the chirp home in the arms, the idle purr
pub const Calls = struct {
    hiss: recipe.Id,
    growl: recipe.Id,
    yowl: recipe.Id,
    chirp: recipe.Id,
    purr: recipe.Id,
};
pub const calls = [3]Calls{
    .{
        .hiss = .kitty_hiss_1,
        .growl = .kitty_growl_1,
        .yowl = .kitty_yowl_1,
        .chirp = .kitty_chirp_1,
        .purr = .kitty_purr_1,
    },
    .{
        .hiss = .kitty_hiss_2,
        .growl = .kitty_growl_2,
        .yowl = .kitty_yowl_2,
        .chirp = .kitty_chirp_2,
        .purr = .kitty_purr_2,
    },
    .{
        .hiss = .kitty_hiss_3,
        .growl = .kitty_growl_3,
        .yowl = .kitty_yowl_3,
        .chirp = .kitty_chirp_3,
        .purr = .kitty_purr_3,
    },
};
pub const hit_sprays = FxSpray.none;

fn burst(windup: u16, rounds: u8, more_rounds: u8, recover: u16) combat.Spec {
    const active = rounds * combat.round_ticks;
    return .{
        .windup = windup,
        .active = active,
        .recover = recover,
        .motion = .kitty_burst,
        .damage = 4,
        .poise = 1,
        .reach = range,
        .sweep = pull_width,
        .step = 0,
        .stamina = round_stamina * @as(f32, rounds),
        .chain_from = windup + active,
        .cancel_from = windup + active + 2,
        .charges = false,
        .niche = .{ .rounds = rounds, .more_rounds = more_rounds, .held = .flurry },
    };
}

fn blast(windup: u16, recover: u16) combat.Spec {
    return .{
        .windup = windup,
        .active = 2,
        .recover = recover,
        .motion = .kitty_blast,
        .damage = 5,
        .poise = 2,
        .reach = blast_range,
        .sweep = blast_width,
        .step = 0,
        .stamina = 10,
        .chain = .light1,
        .chain_from = windup + 6,
        .cancel_from = windup + 10,
        .niche = .{ .rounds = 1 },
    };
}

fn chained(volley: combat.Spec, to: combat.Move) combat.Spec {
    var out = volley;
    out.chain = to;
    return out;
}

const long_burst = burst(4, 5, 2, 12);

pub const moves = .{
    .light1 = burst(4, 3, 1, 8),
    .light2 = burst(4, 3, 1, 8),
    .light3 = blk: {
        var out = long_burst;
        out.niche.extends = .finisher;
        break :blk out;
    },
    // full auto: one round a cycle, walking slowly
    .flurry = .{
        .windup = 0,
        .active = combat.round_ticks,
        .recover = 4,
        .motion = .kitty_burst,
        .damage = 4,
        .poise = 1,
        .reach = range,
        .sweep = pull_width,
        .step = 0,
        .stamina = round_stamina,
        .chain_from = combat.round_ticks + 3,
        .cancel_from = combat.round_ticks + 3,
        .niche = .{ .rounds = 1, .walk = engine_fixed.sub(0.5), .held = .flurry },
    },
    .heavy = blk: {
        var out = blast(10, 18);
        out.chain_heavy = .heavy2;
        break :blk out;
    },
    .heavy2 = blk: {
        var out = blast(8, 18);
        out.niche.back_hop = engine_fixed.sub(16);
        break :blk out;
    },
    // the release: the cat leaps out of the arms; `damage` and `poise` are each rake's
    .charged = .{
        .windup = 4,
        .active = 2,
        .recover = 10,
        .motion = .kitty_release,
        .damage = 12,
        .poise = 4,
        .reach = 64,
        .sweep = 16,
        .step = 0,
        .stamina = 14,
        .cancel_from = 10,
    },
    // level 3's heavy round after the long burst: hard, then straight back into the first burst
    .finisher = .{
        .windup = 3,
        .active = 2,
        .recover = 3,
        .motion = .kitty_blast,
        .damage = 16,
        .poise = 6,
        .reach = range,
        .sweep = 8,
        .step = 0,
        .stamina = 5,
        .chain = .light1,
        .chain_from = 5,
        .cancel_from = 6,
        .niche = .{ .rounds = 1 },
    },
    .charge = .{ .windup = combat.charge_max, .active = 0, .recover = 0, .motion = .kitty_burst },
    .roll_attack = chained(burst(3, 3, 0, 10), .light2),
    .sprint_attack = chained(burst(4, 3, 0, 12), .light2),
    // point blank, a blast; class.zig sets its damage (each pellet's)
    .riposte = .{
        .windup = 8,
        .active = 2,
        .recover = 16,
        .motion = .kitty_blast,
        .poise = 2,
        .reach = blast_range,
        .sweep = blast_width,
        .step = 0,
        .invulnerable = true,
        .niche = .{ .rounds = 1 },
    },
};
