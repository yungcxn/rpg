//! the pirate's hats: the weapon each is, the swap's ticks, their moves and the body each shows

const std = @import("std");
const combat = @import("../combat.zig");
const held_sets = @import("held_sets.zig");
const fight_form_pirate_flag = @import("pirate/flag.zig");
const fight_form_pirate_gun = @import("pirate/gun.zig");
const fight_form_pirate_anchor = @import("pirate/anchor.zig");
const fight_form_pirate_cutlass = @import("pirate/cutlass.zig");
const fight_form_pirate_captain = @import("pirate/captain.zig");
const pirate_pack = @import("../../art/form/pirate/pack.zig");

pub const Hat = pirate_pack.Hat;
pub const Levels = held_sets.Levels(Hat);
/// the skull tricorn is his from the start
pub const Held = held_sets.Held(Hat, .tricorn, weapon_of);
pub const hat_of = Held.id_of;

pub fn weapon_of(hat: Hat) combat.Weapon {
    return switch (hat) {
        .tricorn => .flag,
        .bicorn => .gun,
        .navy => .anchor,
        .feather => .cutlass,
        .scarf => .captain,
    };
}

/// the change of hats by the bow: a frame's ticks, all of it, and the tick from which the new hat
/// counts (it has turned under water)
pub const frame_ticks = 2;
pub const swap_ticks = (pirate_pack.loose_frames + 1) * frame_ticks;
pub const turned_at = pirate_pack.swap_turn * frame_ticks;

pub const files = std.EnumArray(Hat, type).init(.{
    .tricorn = fight_form_pirate_flag,
    .bicorn = fight_form_pirate_gun,
    .navy = fight_form_pirate_anchor,
    .feather = fight_form_pirate_cutlass,
    .scarf = fight_form_pirate_captain,
});

pub const Pose = fight_form_pirate_gun.Pose;
pub const Look = fight_form_pirate_gun.Look;

/// the strip `move` shows under `hat` after `ticks`, the tick in it and the way it looks
pub fn pose(hat: Hat, move: combat.Move, gain: usize, ticks: u32, look: Look) Pose {
    return switch (hat) {
        .tricorn => {
            const shown = fight_form_pirate_flag.pose(move, gain, ticks);
            return .{ .move = shown.move, .tick = shown.tick, .dir = look.dir };
        },
        .bicorn => fight_form_pirate_gun.pose(move, gain, ticks, look),
        .navy => fight_form_pirate_anchor.pose(move, gain, ticks, look.dir),
        .feather => fight_form_pirate_cutlass.pose(move, ticks, look.dir, .{}),
        .scarf => fight_form_pirate_captain.pose(move, ticks, look.dir, .{}),
    };
}

test "every hat is a weapon of its own and back" {
    for (std.enums.values(Hat)) |hat| {
        try std.testing.expectEqual(hat, hat_of(weapon_of(hat)).?);
    }
    try std.testing.expectEqual(null, hat_of(.moon));
}

test "the swap: its ticks are the bow's, at every hat, level and facing" {
    for (std.enums.values(Hat)) |hat| for (1..pirate_pack.levels + 1) |level| {
        for (std.enums.values(pirate_pack.Facing)) |facing| {
            const strip = pirate_pack.table.strip(hat, @intCast(level), .swap, facing);
            var ticks: u32 = 0;
            for (pirate_pack.table.ticks[strip.first..][0..strip.count]) |shown| ticks += shown;
            try std.testing.expectEqual(swap_ticks, ticks);
            try std.testing.expectEqual(pirate_pack.loose_frames + 1, strip.count);
        }
    };
}
