//! the foes that see nothing, and him lost to them all: what the werewolf's night does to them

/// ticks mob i sees nothing yet
left: [entity_mob.max]u16 = @splat(0),
/// where it gropes to meanwhile
goal: [entity_mob.max]@Vector(2, i32) = @splat(.{ 0, 0 }),
/// he is lost to every foe: where they saw him last
hides: ?@Vector(2, i32) = null,

const entity_mob = @import("mob.zig");

const Blinds = @This();

/// where mob i gropes to instead of him, null: it sees
pub fn gropes(self: *const Blinds, i: usize) ?@Vector(2, i32) {
    return if (self.left[i] > 0) self.goal[i] else self.hides;
}

test "a blind foe gropes to its own goal, one that sees to where he was lost" {
    const t = @import("std").testing;
    var blinds: Blinds = .{};
    try t.expectEqual(null, blinds.gropes(1));
    blinds.hides = .{ 5, 6 };
    blinds.left[1] = 3;
    blinds.goal[1] = .{ 8, 9 };
    try t.expectEqual(@Vector(2, i32){ 8, 9 }, blinds.gropes(1).?);
    try t.expectEqual(@Vector(2, i32){ 5, 6 }, blinds.gropes(0).?);
}
