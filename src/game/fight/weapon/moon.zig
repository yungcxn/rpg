//! the moon sword: Bridgebreaker's chain slower and shorter, its own heavier heavies

const std = @import("std");
const combat = @import("../combat.zig");
const FightSounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");
const fight_weapon_bridgebreaker = @import("bridgebreaker.zig");

// Bridgebreaker's chain a quarter slower and 2 px shorter (broad, not long), no armor and no
// guard break: its mist slows, not its hits (kb/design/weapons.txt moon sword)
const pace = 1.25;
const shorter = 2;
const carry_halves = 3;

pub const class: combat.Class = .{ .lights = 2, .bag = true, .roll = combat.heavy_roll };
pub const moves = fight_weapon_bridgebreaker.moves;
pub const branches = fight_weapon_bridgebreaker.branches;
pub const sounds: FightSounds = .{
    .swing = .moon_swing,
    .hit = .moon_hit,
    .clink = .moon_clink,
    .motions = .{
        .long_lunge = .moon_lunge,
    },
    .levels = .{
        .{},
        .{ .swing = .moon_mist_breath, .hit = .moon_chime_2 },
        .{ .swing = .moon_shimmer, .hit = .moon_chime_3 },
    },
};
pub const hit_sprays = Spray.none;

pub fn finish(comptime built: combat.Class) combat.Class {
    return combat.Class.heavy_charges(heavies(slower(built)));
}

// the stone hangs longer overhead, lands later and carries the body further (the user
// 2026-12-08: a bigger difference, a slower hit)
fn heavies(comptime base: combat.Class) combat.Class {
    var out = base;
    for ([_]combat.Move{ .heavy, .charge, .charged }) |move| out.moves.getPtr(
        move,
    ).motion = .cleave;
    out.moves.getPtr(.heavy2).motion = .broad_sweep;
    for ([_]combat.Move{ .heavy, .heavy2, .charged }) |move| {
        const move_spec = out.moves.getPtr(move);
        const later = move_spec.windup / 2 + move_spec.active / 4;
        move_spec.windup += move_spec.windup / 2;
        move_spec.active += move_spec.active / 4;
        move_spec.chain_from += later;
        move_spec.cancel_from += later;
        if (move_spec.cancel_hit != combat.never) move_spec.cancel_hit += later;
        move_spec.step = @divTrunc(move_spec.step * carry_halves, 2);
    }
    return out;
}

fn slower(comptime base: combat.Class) combat.Class {
    const at = struct {
        fn tick(ticks: u16) u16 {
            if (ticks == combat.never) return combat.never;
            return @intFromFloat(@round(@as(f32, @floatFromInt(ticks)) * pace));
        }
    }.tick;
    var out = base;
    for (std.enums.values(combat.Move)) |move| {
        const slowed = out.moves.getPtr(move);
        if (!base.uses(move) or !slowed.blade()) continue;
        const blade_in = slowed.windup + slowed.active;
        const ends = blade_in + slowed.recover;
        // the first light winds up within charge_min, as every blade's (fight/class.zig test)
        const windup = at(slowed.windup);
        slowed.windup = if (move == .light1) @min(windup, combat.charge_min - 1) else windup;
        slowed.active = at(blade_in) - slowed.windup;
        slowed.recover = at(ends) - at(blade_in);
        slowed.chain_from = at(slowed.chain_from);
        slowed.cancel_from = at(slowed.cancel_from);
        slowed.cancel_hit = at(slowed.cancel_hit);
        slowed.reach -= shorter;
    }
    return out;
}
