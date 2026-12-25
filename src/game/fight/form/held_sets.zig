//! a form's weapon sets as the player holds them: the one in hand, their levels, the swap's next

const std = @import("std");
const combat = @import("../combat.zig");

/// a set's level, 0 not found yet
pub fn Levels(comptime Set: type) type {
    return std.EnumArray(Set, u2);
}

/// the sets of `Set` by the class each fights as; `first` is his from the start
pub fn Held(
    comptime Set: type,
    comptime first: Set,
    comptime weapon_of: fn (Set) combat.Weapon,
) type {
    const sets = std.enums.values(Set);
    return struct {
        const Self = @This();
        pub const base: Levels(Set) = blk: {
            var out: Levels(Set) = .initFill(0);
            out.set(first, 1);
            break :blk out;
        };

        set: Set = first,
        levels: Levels(Set) = base,

        pub fn weapon(self: Self) combat.Weapon {
            return weapon_of(if (self.levels.get(self.set) > 0) self.set else first);
        }

        /// the next set found, in order, the one in hand when there is no other
        pub fn next(self: *const Self) Set {
            return self.after(self.set);
        }

        /// the next set found after `last`, itself when there is no other
        pub fn after(self: *const Self, last: Set) Set {
            const from: usize = @backingInt(last);
            for (1..sets.len) |step| {
                const set = sets[(from + step) % sets.len];
                if (self.levels.get(set) > 0) return set;
            }
            return last;
        }

        /// the set a class is, null for any other form's or hand's
        pub fn id_of(held: combat.Weapon) ?Set {
            for (sets) |set| if (weapon_of(set) == held) return set;
            return null;
        }
    };
}
