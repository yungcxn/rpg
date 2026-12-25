//! the werewolf's weapons: the class each fights as and their files

const std = @import("std");
const combat = @import("../combat.zig");
const held_sets = @import("held_sets.zig");
const fight_form_wolf_claws = @import("wolf/claws.zig");

/// the weapons he changes between
pub const Set = enum { claws, night, jaw, tree, bone, howl, ring };
/// the claws are his from the start
pub const Held = held_sets.Held(Set, .claws, weapon_of);
pub const Levels = held_sets.Levels(Set);
pub const set_of = Held.id_of;

/// a weapon's own level, whichever he holds; one he has not found counts as the first
pub fn level_of(levels: Levels, set: Set) u2 {
    return @max(1, levels.get(set));
}

pub fn weapon_of(set: Set) combat.Weapon {
    return switch (set) {
        .claws => .claws,
        .night => .night,
        .jaw => .jaw,
        .tree => .tree,
        .bone => .bone,
        .howl => .howl,
        .ring => .ring,
    };
}

// a weapon's file besides its class: pressed, stands, pose, stance (what he shows and starts)
pub const files = std.EnumArray(Set, type).init(.{
    .claws = fight_form_wolf_claws,
    .night = @import("wolf/night.zig"),
    .jaw = @import("wolf/jaw.zig"),
    .tree = @import("wolf/tree.zig"),
    .bone = @import("wolf/bone.zig"),
    .howl = @import("wolf/howl.zig"),
    .ring = @import("wolf/ring.zig"),
});
