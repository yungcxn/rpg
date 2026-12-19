//! Well Chain, the chain: momentum lashes, the whirl, the cast
const engine_fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
// kb/design/weapons.txt Well Chain moves

// stamina each turn of the held whirl
const whirl_stamina = 1;
// px a tick the cast's hook flies out; the line it flies is the heavy's reach
pub const cast_speed = 6;

// light held after the third whirls the chain overhead, the player walking slowly; the heavy
// casts the hook along a thin line, the charged one slams it down far ahead
pub const class: combat.Class = .{ .momentum = true, .bag = true };
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .wellchain_lash,
    .hit = .wellchain_hit,
    .clink = .wellchain_clink,
    .motions = .{
        .wellchain_back = .wellchain_back,
        .wellchain_whirl = .wellchain_whirl,
        .wellchain_cast = .wellchain_cast,
        .wellchain_slam = .wellchain_slam,
    },
    .levels = .{
        .{},
        .{ .swing = .chain_tines_jingle, .hit = .chain_tines_bite },
        .{ .swing = .chain_magnet_hum, .hit = .chain_magnet_clunk },
    },
};
// the bucket hook splashes well water, the grapnel sheds rust, the magnet sparks
pub const hit_sprays: [3][]const FxSpray = .{
    &.{FxSpray.of(.drop, 4, 1.0, 0.8, 1.2)},
    &.{FxSpray.of(.scrap, 4, 1.0, 1.0, 1.2)},
    &.{FxSpray.of(.spark, 3, 0.8, 1.4, 1.0)},
};
pub const moves = .{
    .light1 = .{
        .windup = 6,
        .active = 7,
        .recover = 14,
        .motion = .wellchain_lash,
        .reach = 30,
        .sweep = 36,
        .step = engine_fixed.sub(0.3),
        .stamina = 6,
        .chain_from = 13,
        .cancel_from = 18,
    },
    .light2 = .{
        .windup = 5,
        .active = 7,
        .recover = 14,
        .motion = .wellchain_back,
        .reach = 30,
        .sweep = 36,
        .step = engine_fixed.sub(0.3),
        .stamina = 6,
        .chain_from = 12,
        .cancel_from = 17,
    },
    .light3 = .{
        .windup = 8,
        .active = 8,
        .recover = 18,
        .motion = .wellchain_lash,
        .poise = 2,
        .reach = 32,
        .sweep = 40,
        .step = engine_fixed.sub(0.4),
        .stamina = 7,
        .chain_from = 16,
        .cancel_from = 22,
        .charges = false,
        .niche = .{ .held = .whirl },
    },
    .whirl = .{
        .windup = 1,
        .active = 8,
        .recover = 3,
        .motion = .wellchain_whirl,
        .damage = 10,
        .poise = 1,
        .reach = 0,
        .step = 0,
        .stamina = whirl_stamina,
        .chain_from = 11,
        .cancel_from = 11,
        .niche = .{ .area = 26, .walk = engine_fixed.sub(0.5), .held = .whirl },
    },
    .heavy = .{
        .windup = 12,
        .active = 8,
        .recover = 16,
        .motion = .wellchain_cast,
        .poise = 4,
        .reach = cast_speed * 8,
        .sweep = 8,
        .step = 0,
        .stamina = 8,
        .chain_from = 20,
        .cancel_from = 24,
    },
    // the hook yanked in hand over hand; a heavy out of it swings the round, pressed from the
    // moment the hook bites
    .reel = .{
        .windup = 1,
        .active = 7,
        .recover = 14,
        .motion = .wellchain_reel,
        .step = 0,
        .chain = .light1,
        .chain_heavy = .heavy2,
        .chain_from = 8,
        .cancel_from = 8,
    },
    // the closing leap rides the chain to the big thing it hooked, a kick at the end
    .leap = .{
        .windup = 12,
        .active = 5,
        .recover = 14,
        .motion = .wellchain_leap,
        .damage = 20,
        .poise = 4,
        .reach = 14,
        .sweep = 20,
        .step = 0,
        .knock = engine_fixed.sub(1.2),
        .chain = .light1,
        .chain_from = 17,
        .cancel_from = 22,
    },
    .heavy2 = .{
        .windup = 12,
        .active = 10,
        .recover = 20,
        .motion = .wellchain_whirl,
        .poise = 4,
        .reach = 0,
        .step = 0,
        .stamina = 9,
        .knock = engine_fixed.sub(1.0),
        .chain_from = 22,
        .cancel_from = 26,
        .niche = .{ .area = 34 },
    },
    .charge = .{ .motion = .wellchain_slam },
    .charged = .{
        .windup = 14,
        .active = 6,
        .recover = 24,
        .motion = .wellchain_slam,
        .reach = cast_speed * 8,
        .step = 0,
        .stamina = 10,
        .knock = engine_fixed.sub(1.4),
        .cancel_from = 30,
        .niche = .{ .area = 16 },
    },
    .roll_attack = .{ .motion = .wellchain_lash, .reach = 24, .sweep = 28 },
    .sprint_attack = .{ .motion = .wellchain_lash, .reach = 30, .sweep = 32 },
    .riposte = .{ .motion = .wellchain_lash, .reach = 24 },
};
