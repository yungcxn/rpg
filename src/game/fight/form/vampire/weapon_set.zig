//! the vampire's weapon sets (kb/design/forms.txt): the class of each, the swap key's cycle

const std = @import("std");
const combat = @import("../../combat.zig");

pub const Id = enum(u3) { slash_drink, batcall, veinleash, shadow, bloodslash };

/// only his own hand, teeth or body on a foe holds the world, once a move (kb/design/forms.txt)
pub const stop: combat.Stop = .{ .most = 6, .once = true };

/// a set's level, 0 not found yet
pub const Levels = std.EnumArray(Id, u2);
// Slash&Drink is his from the start
pub const base: Levels = .initDefault(0, .{ .slash_drink = 1 });

/// the sets as the player holds them: the one in hand, their levels (set by the game)
pub const Held = struct {
    set: Id = .slash_drink,
    levels: Levels = base,

    pub fn weapon(self: Held) combat.Weapon {
        return weapon_of(if (self.levels.get(self.set) > 0) self.set else .slash_drink);
    }

    /// the next set found, in order
    pub fn cycle(self: *Held) void {
        const sets = std.enums.values(Id);
        const from: usize = @backingInt(self.set);
        for (1..sets.len + 1) |step| {
            const next = sets[(from + step) % sets.len];
            if (self.levels.get(next) == 0) continue;
            self.set = next;
            return;
        }
    }
};

fn weapon_of(set: Id) combat.Weapon {
    return switch (set) {
        .slash_drink => .talons,
        .batcall => .bats,
        .veinleash => .vein,
        .shadow => .shadow,
        .bloodslash => .bloodslash,
    };
}

/// the set a class is, null for any other form's or hand's
pub fn id_of(weapon: combat.Weapon) ?Id {
    for (std.enums.values(Id)) |set| if (weapon_of(set) == weapon) return set;
    return null;
}

test "sets: the swap walks only the found ones and comes back round" {
    const t = std.testing;
    var held: Held = .{};
    held.cycle();
    try t.expectEqual(Id.slash_drink, held.set);
    held.levels.set(.veinleash, 1);
    held.levels.set(.bloodslash, 3);
    for ([_]combat.Weapon{ .vein, .bloodslash, .talons, .vein }) |weapon| {
        held.cycle();
        try t.expectEqual(weapon, held.weapon());
    }
    held.levels.set(.veinleash, 0);
    try t.expectEqual(combat.Weapon.talons, held.weapon());
    for (std.enums.values(Id)) |set| try t.expectEqual(set, id_of(weapon_of(set)).?);
    try t.expectEqual(@as(?Id, null), id_of(.moon));
}
