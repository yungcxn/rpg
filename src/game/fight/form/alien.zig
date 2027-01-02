//! the alien's weapons: the class each fights as and their files, the one in hand sets his body

const std = @import("std");
const combat = @import("../combat.zig");
const held_sets = @import("held_sets.zig");
const alien_arms = @import("alien/arms.zig");
const fight_form_alien_mantis = @import("alien/mantis.zig");
const fight_form_alien_lure = @import("alien/lure.zig");
const fight_form_alien_colony = @import("alien/colony.zig");
const fight_form_alien_plumb = @import("alien/plumb.zig");
const fight_form_alien_nerve = @import("alien/nerve.zig");
const fight_form_alien_shard = @import("alien/shard.zig");

/// the weapons he changes between; arms: Red Arms
pub const Set = enum { arms, mantis, lure, colony, plumb, nerve, shard };
pub const Held = held_sets.Held(Set, .arms, weapon_of);
pub const Levels = held_sets.Levels(Set);
pub const set_of = Held.id_of;

pub fn weapon_of(set: Set) combat.Weapon {
    return switch (set) {
        .arms => .redarms,
        .mantis => .mantis,
        .lure => .lure,
        .colony => .colony,
        .plumb => .plumb,
        .shard => .shard,
        .nerve => .nerve,
    };
}

/// a weapon's file besides its class: pressed, moves_on, pose (what he shows and starts)
pub const files = std.EnumArray(Set, type).init(.{
    .arms = alien_arms,
    .mantis = fight_form_alien_mantis,
    .lure = fight_form_alien_lure,
    .colony = fight_form_alien_colony,
    .plumb = fight_form_alien_plumb,
    .shard = fight_form_alien_shard,
    .nerve = fight_form_alien_nerve,
});
