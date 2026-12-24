//! the black cloth of the pirate's flag on a small foe's head: it walks blind

left: u16 = 0,
mob: u8 = 0,
goal: @Vector(2, i32) = .{ 0, 0 },

const Hood = @This();

pub fn on(hood: *const Hood, i: usize) bool {
    return hood.left > 0 and hood.mob == i;
}

/// where mob i under one of `hoods` stumbles to: null, it sees
pub fn blind(hoods: []const Hood, i: usize) ?@Vector(2, i32) {
    for (hoods) |*hood| if (hood.on(i)) return hood.goal;
    return null;
}
