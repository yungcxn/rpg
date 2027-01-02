//! Ebur, the ivory bow turning to light: far arrows, the fan, the volley, the piercing shot
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const recipe = @import("recipe");
const Spray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
const layout = @import("engine:shader/layout.zig");
const weapon_ebur_high = @import("../../art/weapon/ebur/high.zig");
// kb/design/weapons.txt Ebur; the arrows, the levels and the perfect release:
// system/weapon/Ebur.zig

const tile = layout.tile_px;
// px an arrow flies at level 1 (each level a tile further), the volley's mid reach, the piercing
// shot's long line
pub const range = 8 * tile;
const volley_range = 5 * tile;
pub const pierce_range = 12 * tile;
const arrow_width = 8;
// stamina an arrow: range is paid for (fight/balance.zig)
const arrow_stamina = 5;
const both_stamina = 8;
// ticks the bow takes up into the sky
const tipping = 8;

// a held light keeps the draw: the body walks slowly, facing locked, and the release looses; the
// heavy volleys, the second heavy steps back and shoots; the charged heavy pierces
pub const class: combat.Class = .{ .bag = true };
pub const finish = combat.Class.heavy_charges;
pub const branches: []const BranchRow = &.{};
// the nock and the limbs' first creak at a move's start, the fingers settling off a held draw; the
// ember vein spits and the light rings in under the draw (kb/design/weapons.txt Ebur sounds)
pub const sounds: Sounds = .{
    .swing = .ebur_nock,
    .hit = .ebur_hit,
    .motions = .{ .ebur_release = .ebur_tense },
    .levels = .{ .{}, .{ .swing = .ebur_glint_2 }, .{ .swing = .ebur_glint_3 } },
};

/// the bow at each level (ivory, the ember vein, light): the air drawn in while the draw is held,
/// the ring as it comes full, the string's loose (the piercing shot's heavier) and the perfect
/// release's ring over it
pub const Bow = struct {
    breath: recipe.Id,
    ready: recipe.Id,
    loose: recipe.Id,
    loose_heavy: recipe.Id,
    perfect: recipe.Id,
};
pub const bows = [3]Bow{
    .{
        .breath = .ebur_breath_1,
        .ready = .ebur_ready_1,
        .loose = .ebur_string_1,
        .loose_heavy = .ebur_heavy_1,
        .perfect = .ebur_perfect_1,
    },
    .{
        .breath = .ebur_breath_2,
        .ready = .ebur_ready_2,
        .loose = .ebur_string_2,
        .loose_heavy = .ebur_heavy_2,
        .perfect = .ebur_perfect_2,
    },
    .{
        .breath = .ebur_breath_3,
        .ready = .ebur_ready_3,
        .loose = .ebur_string_3,
        .loose_heavy = .ebur_heavy_3,
        .perfect = .ebur_perfect_3,
    },
};
pub const hit_sprays = Spray.none;

/// does the move shoot into the sky
pub fn lofts(move: combat.Move) bool {
    return move == .light2 or move == .arm_light1;
}

/// the bow as the second light tips it up, `ticks` into it; null: it is level again
pub fn tip(ticks: u32) ?weapon_ebur_high.Tip {
    return switch (ticks) {
        0, 1 => .{ .degrees = -18, .drawn = false },
        2, 3 => .{ .degrees = -38, .drawn = false },
        4, 5 => .{ .degrees = -58, .drawn = true },
        6...tipping - 1 => .{ .degrees = -66, .drawn = true },
        tipping...tipping + 5 => .{ .degrees = -66, .drawn = false },
        tipping + 6...tipping + 9 => .{ .degrees = -34, .drawn = false },
        else => null,
    };
}

/// the arrows a move looses at once and the arc they spread over, the heads on its circle
pub const Spread = struct { arrows: u8 = 1, degrees: f32 = 0 };

/// a move's spread at `gain` levels over the first: two arrows more a level (kb/design/weapons.txt
/// Ebur levels), the arc growing with them to the top level's quarter circle for the fan, half
/// for the volley (the user 2026-12-19: "a real half or quarter circle"; 2026-12-20: fewer
/// arrows fanned out too far); the rest one arrow
pub fn spread(move: combat.Move, gain: u2) Spread {
    return switch (move) {
        .light3 => arc_of(3, 90, gain),
        .heavy => arc_of(5, 180, gain),
        .light1, .light2, .light4, .heavy2, .charge, .charged, .roll_attack => .{},
        .sprint_attack, .riposte, .parry, .flurry, .rip, .whirl, .reel, .leap => .{},
        .reach_level, .reach_run, .run_hop, .late_light, .late_heavy, .lunge => .{},
        .back_cut, .side_cut, .finisher, .caught, .catch_cut => .{},
        .stage1,
        .stage2,
        .stage3,
        .stage4,
        .stage5,
        .arm_light1,
        .arm_light2,
        .arm_light3,
        .arm_light4,
        .arm_heavy1,
        .arm_heavy2,
        .arm_heavy3,
        .arm_heavy4,
        .channel,
        .channeled,
        => .{},
    };
}

// `first` arrows at level 1, as far apart at every level as the top level's spread over
// `top_degrees`
fn arc_of(comptime first: u8, comptime top_degrees: f32, gain: u2) Spread {
    const top_gaps: f32 = first - 1 + 2 * (bows.len - 1);
    const arrows = first + 2 * @as(u8, gain);
    const gaps: f32 = @floatFromInt(arrows - 1);
    return .{ .arrows = arrows, .degrees = top_degrees * gaps / top_gaps };
}

// the ground across a move's arc at `reach`, its sweep (fight/balance.zig weighs it)
fn chord(move: combat.Move, reach: i32) i32 {
    const half = std.math.degreesToRadians(spread(move, 0).degrees) / 2;
    return @intFromFloat(2 * @as(f32, reach) * @sin(half));
}

fn shot(windup: u16, recover: u16, damage: u16, stamina: u16) combat.Spec {
    const active = 2;
    return .{
        .windup = windup,
        .active = active,
        .recover = recover,
        .motion = .ebur_loose,
        .damage = damage,
        .poise = 1,
        .reach = range,
        .sweep = arrow_width,
        .step = 0,
        .stamina = stamina,
        .chain_from = windup + active + 2,
        .cancel_from = windup + active + 4,
        .charges = false,
    };
}

fn chained(arrow: combat.Spec, to: combat.Move) combat.Spec {
    var out = arrow;
    out.chain = to;
    return out;
}

fn drawn_on(arrow: combat.Spec) combat.Spec {
    var out = arrow;
    out.niche.held = .flurry;
    return out;
}

// ticks a drawn walk lasts before the hold draws it on again
const draw_cycle = 30;

pub const moves = .{
    .light1 = drawn_on(shot(5, 12, 8, arrow_stamina)),
    // the bow tipped up, the arrow into the sky (system/weapon/Ebur/Lofted.zig)
    .light2 = drawn_on(shot(tipping, 12, 8, arrow_stamina)),
    // loosed off the drawn walk, from the full draw: one low and the high ones with it
    .arm_light1 = blk: {
        var out = drawn_on(shot(3, 12, 8, both_stamina));
        out.motion = .ebur_release;
        out.chain = .light3;
        break :blk out;
    },
    .light3 = blk: {
        var out = shot(8, 16, 14, arrow_stamina);
        out.poise = 2;
        out.sweep = chord(.light3, range);
        break :blk out;
    },
    // the drawn walk: the arrow nocked and held, the body walking slowly with its facing kept;
    // let go, one arrow and the high ones loose at once
    .flurry = .{
        .windup = 0,
        .active = 0,
        .recover = draw_cycle,
        .motion = .ebur_draw,
        .step = 0,
        .chain_from = draw_cycle - 1,
        .cancel_from = 0,
        .niche = .{ .walk = fixed.sub(0.5), .held = .flurry, .let_go = .arm_light1 },
    },
    .heavy = blk: {
        var out = shot(10, 18, 9, 10);
        out.poise = 2;
        out.reach = volley_range;
        out.sweep = chord(.heavy, volley_range);
        out.chain = .light1;
        out.chain_heavy = .heavy2;
        out.chain_from = 16;
        out.cancel_from = 20;
        break :blk out;
    },
    // a tile back as the arrow leaves (system/weapon/Ebur.zig step)
    .heavy2 = blk: {
        var out = shot(6, 16, 10, 8);
        out.poise = 2;
        out.chain = .light1;
        out.chain_from = 12;
        out.cancel_from = 16;
        out.niche.back_hop = fixed.sub(tile);
        break :blk out;
    },
    // the piercing shot: one long arrow through every machine on its line, off the held draw
    .charged = .{
        .windup = 4,
        .active = 2,
        .recover = 16,
        .motion = .ebur_release,
        .damage = 24,
        .poise = 6,
        .reach = pierce_range,
        .sweep = arrow_width,
        .step = 0,
        .stamina = 14,
        .cancel_from = 14,
    },
    .charge = .{ .windup = combat.charge_max, .active = 0, .recover = 0, .motion = .ebur_draw },
    .roll_attack = chained(shot(3, 12, 8, arrow_stamina), .light2),
    .sprint_attack = chained(shot(4, 14, 8, arrow_stamina), .light2),
    // point blank, an arrow; class.zig sets its damage
    .riposte = .{
        .windup = 8,
        .active = 2,
        .recover = 16,
        .motion = .ebur_loose,
        .poise = 2,
        .reach = 2 * tile,
        .sweep = arrow_width,
        .step = 0,
        .invulnerable = true,
    },
};
