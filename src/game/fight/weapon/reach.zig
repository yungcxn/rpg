//! Shepherd's Reach, the spear: thrusts, levelled run, bell strike, rake (kb/design/weapons.txt)

const engine_fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

// px short of its full reach a thrust's point holds a light mob off at
pub const bay_short = 4;
// px a tick the levelled run throws a light mob aside, and how far that throw leans ahead
// (1: as much ahead as aside)
pub const aside_knock = engine_fixed.sub(4);
pub const aside_ahead = 40;
// the heavies hop back off a heavy body this far, and the px short of one that ends the run in a
// hop back
const hop = engine_fixed.sub(30);
pub const bump_px = 4.0;
// the rake: px it reaches round the feet by blade level, px out its catch is heaped ahead, px
// apart in the heap across and behind
pub const rake_reach = [3]i32{ 34, 48, 48 };
// the rake turns this many rounds of `rake_round` ticks each (the user 2026-12-14: "a bit faster
// and a lot more rounds, one turn is too boring"; was one round of 32)
pub const rake_rounds = 4;
pub const rake_round = 24;
const rake_windup = 8;
pub const heap_px = 24.0;
pub const heap_across = 10.0;
pub const heap_behind = 8.0;
// stamina each stride of the held run
const ram_stamina = 1;

// the point holds light mobs off at its end; the heavy strikes with the bell, the held heavy
// rakes the herd into one heap
pub const class: combat.Class = .{ .bag = true };
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// the hits by move and level: system/weapon/Reach.zig hit_sound
pub const sounds: Sounds = .{
    .swing = .reach_jab,
    .hit = .reach_stab,
    .clink = .reach_clink,
    .motions = .{
        .reach_thrust = .reach_thrust,
        .reach_level = .reach_level,
        .reach_hook = .reach_hook,
        .reach_rake = .reach_rake,
    },
    .levels = .{
        .{ .swing = .reach_ding },
        .{ .swing = .reach_dang },
        .{ .swing = .reach_dong },
    },
};
// the plain crook kicks up dust, the bell's sparks of brass, the leaf blade steel and the
// ribbon's flecks
pub const hit_sprays: [3][]const FxSpray = .{
    &.{FxSpray.of(.dust, 3, 1.2, 0.8, 0.6)},
    &.{FxSpray.of(.spark, 3, 1.4, 1.0, 1.2)},
    &.{ FxSpray.of(.spark, 3, 0.6, 1.8, 1.0), FxSpray.of(.paint, 3, 1.2, 1.0, 1.2) },
};
pub const moves = .{
    .light1 = .{
        .windup = 6,
        .active = 5,
        .recover = 13,
        .motion = .reach_jab,
        .reach = 28,
        .sweep = 12,
        .step = engine_fixed.sub(0.5),
        .stamina = 5,
        .chain_from = 13,
        .cancel_from = 16,
        .niche = .{ .stance = .reach_level },
    },
    .light2 = .{
        .windup = 6,
        .active = 5,
        .recover = 13,
        .motion = .reach_jab,
        .reach = 28,
        .sweep = 12,
        .step = engine_fixed.sub(0.5),
        .stamina = 5,
        .chain_from = 12,
        .cancel_from = 16,
        .niche = .{ .stance = .reach_level },
    },
    .light3 = .{
        .windup = 9,
        .active = 6,
        .recover = 18,
        .motion = .reach_thrust,
        .reach = 34,
        .sweep = 14,
        .step = engine_fixed.sub(1.6),
        .stamina = 6,
        .chain_from = 18,
        .cancel_from = 22,
        .niche = .{ .stance = .reach_level },
    },
    // the stance a held light comes level in, until the run starts (Player.leveling)
    .reach_level = .{
        .windup = combat.charge_min,
        .active = 0,
        .recover = 0,
        .motion = .reach_level,
    },
    .reach_run = .{
        .windup = 1,
        .active = 9,
        .recover = 2,
        .motion = .reach_level,
        .damage = 10,
        .poise = 1,
        .reach = 22,
        .sweep = 18,
        .step = 0,
        .stamina = ram_stamina,
        .chain_from = 10,
        .cancel_from = 10,
        .niche = .{
            .walk = engine_fixed.sub(1.6),
            .steers = true,
            .held = .reach_run,
            .let_go = .sprint_attack,
        },
    },
    .heavy = .{
        .windup = 14,
        .active = 6,
        .recover = 24,
        .motion = .reach_hook,
        .reach = 32,
        .sweep = 20,
        .step = engine_fixed.sub(0.8),
        .stamina = 8,
        .charges = true,
        .chain_from = 36,
        .cancel_from = 24,
        .niche = .{ .back_hop = hop },
    },
    // pressed again it springs back in over the ground the hop gave
    .heavy2 = .{
        .windup = 12,
        .active = 6,
        .recover = 24,
        .motion = .reach_hook,
        .reach = 32,
        .sweep = 20,
        .step = engine_fixed.sub(0.8),
        .stamina = 8,
        .chain_from = 34,
        .cancel_from = 22,
        .niche = .{ .back_hop = hop, .spring = engine_fixed.sub(3.0) },
    },
    .charge = .{ .motion = .reach_rake },
    // `area` is the widest level's ring; the rake itself strikes by `rake_reach`, lightly: at no
    // level may it fell the light herd it heaps to fight itself
    .charged = .{
        .windup = rake_windup,
        .active = rake_rounds * rake_round,
        .recover = 26,
        .motion = .reach_rake,
        .damage = 10,
        .reach = 0,
        .step = 0,
        .stamina = 18,
        .cancel_from = rake_windup + rake_rounds * rake_round + 4,
        .niche = .{ .area = rake_reach[2], .back_hop = hop },
    },
    // the run stopped short of a heavy body: the level spear held, a hop back out of its reach
    .run_hop = .{
        .windup = 1,
        .active = 1,
        .recover = combat.hop_wait + combat.back_hop_ticks + 2,
        .motion = .reach_level,
        .damage = 0,
        .reach = 0,
        .step = 0,
        .stamina = 0,
        .niche = .{ .back_hop = hop },
    },
    .roll_attack = .{ .motion = .reach_jab, .reach = 28, .sweep = 12 },
    .sprint_attack = .{ .motion = .reach_thrust, .reach = 32, .sweep = 14 },
    .riposte = .{ .motion = .reach_thrust, .reach = 24 },
};
