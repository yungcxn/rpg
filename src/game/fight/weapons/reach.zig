//! Shepherd's Reach, the spear: thrusts, the levelled run, bell strike and rake
// kb/design/weapons.txt

const combat = @import("../combat.zig");
const Class = combat.Class;
const charge_min = combat.charge_min;

// px short of its full reach a thrust's point holds a light mob off at
pub const bay_short = 4.0;
// px a tick the levelled run throws a light mob aside, and how far that throw leans ahead
// (1: as much ahead as aside)
pub const aside_knock = 4.0;
pub const aside_ahead = 0.4;
// px the heavies hop back
const hop_px = 30.0;
// the rake: px it reaches round the feet by blade level, px out its catch is heaped ahead, px
// apart in the heap across and behind
pub const rake_reach = [3]f32{ 34, 48, 48 };
pub const heap_px = 24.0;
pub const heap_across = 10.0;
pub const heap_behind = 8.0;
// stamina each stride of the held run
pub const ram_stamina = 5;

// long and narrow: two jabs and a stepping thrust, the point holding light mobs off at its
// end; light held levels Reach for a run through the herd while stamina lasts, let go into a
// thrust; the heavy strikes one with the bell, the held heavy rakes a full round into one heap,
// both hopping back out
pub const class: Class = .{};
pub const moves = .{
    .light1 = .{
        .windup = 6,
        .active = 5,
        .recover = 13,
        .motion = .reach_jab,
        .reach = 28,
        .sweep = 12,
        .step = 0.5,
        .stamina = 18,
        .chain_from = 13,
        .cancel_from = 16,
        .niche = .{ .stance = .level },
    },
    .light2 = .{
        .windup = 6,
        .active = 5,
        .recover = 13,
        .motion = .reach_jab,
        .reach = 28,
        .sweep = 12,
        .step = 0.5,
        .stamina = 18,
        .chain_from = 12,
        .cancel_from = 16,
        .niche = .{ .stance = .level },
    },
    .light3 = .{
        .windup = 9,
        .active = 6,
        .recover = 18,
        .motion = .reach_thrust,
        .reach = 34,
        .sweep = 14,
        .step = 1.6,
        .stamina = 25,
        .chain_from = 18,
        .cancel_from = 22,
        .niche = .{ .stance = .level },
    },
    // the stance a held light comes level in, until the run starts (Player.leveling)
    .level = .{ .windup = charge_min, .active = 0, .recover = 0, .motion = .reach_level },
    .ram = .{
        .windup = 1,
        .active = 9,
        .recover = 2,
        .motion = .reach_level,
        .damage = 1,
        .poise = 1,
        .reach = 22,
        .sweep = 18,
        .step = 0,
        .stamina = ram_stamina,
        .chain_from = 10,
        .cancel_from = 10,
        .niche = .{ .walk = 1.6, .steers = true, .held = .ram, .let_go = .sprint_attack },
    },
    .heavy = .{
        .windup = 14,
        .active = 6,
        .recover = 24,
        .motion = .reach_hook,
        .reach = 32,
        .sweep = 20,
        .step = 0.8,
        .stamina = 32,
        .charges = true,
        .chain_from = 36,
        .cancel_from = 24,
        .niche = .{ .back_hop = hop_px },
    },
    // pressed again it springs back in over the ground the hop gave
    .heavy2 = .{
        .windup = 12,
        .active = 6,
        .recover = 24,
        .motion = .reach_hook,
        .reach = 32,
        .sweep = 20,
        .step = 3.0,
        .stamina = 32,
        .chain_from = 34,
        .cancel_from = 22,
        .niche = .{ .back_hop = hop_px },
    },
    .charge = .{ .motion = .reach_rake },
    // `area` is the widest level's ring; the rake itself strikes by `rake_reach`, lightly: at no
    // level may it fell the light herd it heaps to fight itself
    .charged = .{
        .windup = 8,
        .active = 16,
        .recover = 26,
        .motion = .reach_rake,
        .damage = 1,
        .reach = 0,
        .step = 0,
        .stamina = 45,
        .cancel_from = 28,
        .niche = .{ .area = rake_reach[2], .back_hop = hop_px },
    },
    .roll_attack = .{ .motion = .reach_jab, .reach = 28, .sweep = 12 },
    .sprint_attack = .{ .motion = .reach_thrust, .reach = 32, .sweep = 14 },
    .riposte = .{ .motion = .reach_thrust, .reach = 24 },
};
