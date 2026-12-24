//! the vampire's weapon sets (kb/design/forms.txt): the class of each, the swap key's cycle

const std = @import("std");
const combat = @import("../../combat.zig");
const held_sets = @import("../held_sets.zig");

pub const Id = enum(u3) { slash_drink, batcall, veinleash, shadow, bloodslash };

/// only his own hand, teeth or body on a foe holds the world, once a move (kb/design/forms.txt)
pub const stop: combat.Stop = .{ .most = 6, .once = true };

pub const Levels = held_sets.Levels(Id);
/// Slash&Drink is his from the start
pub const Held = held_sets.Held(Id, .slash_drink, weapon_of);
pub const base = Held.base;
pub const id_of = Held.id_of;

fn weapon_of(set: Id) combat.Weapon {
    return switch (set) {
        .slash_drink => .talons,
        .batcall => .bats,
        .veinleash => .vein,
        .shadow => .shadow,
        .bloodslash => .bloodslash,
    };
}

test "sets: the swap walks only the found ones and comes back round" {
    const t = std.testing;
    var held: Held = .{};
    held.set = held.next();
    try t.expectEqual(Id.slash_drink, held.set);
    held.levels.set(.veinleash, 1);
    held.levels.set(.bloodslash, 3);
    for ([_]combat.Weapon{ .vein, .bloodslash, .talons, .vein }) |weapon| {
        held.set = held.next();
        try t.expectEqual(weapon, held.weapon());
    }
    held.levels.set(.veinleash, 0);
    try t.expectEqual(combat.Weapon.talons, held.weapon());
    for (std.enums.values(Id)) |set| try t.expectEqual(set, id_of(weapon_of(set)).?);
    try t.expectEqual(@as(?Id, null), id_of(.moon));
}
