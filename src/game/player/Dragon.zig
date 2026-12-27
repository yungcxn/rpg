//! what the dragon carries from tick to tick: the last blow, a run to brake from, his breath

const std = @import("std");

/// ticks since a blow met him
since_struck: u16 = std.math.maxInt(u16),
/// he ran long enough to throw his wings open as he stops
halts: bool = false,
/// ticks he has stood out of breath, 0: he has it
sunk: u16 = 0,
/// ticks since it came back as he stood
risen: u16 = std.math.maxInt(u16),

const Dragon = @This();

const halts_from = 12;

pub fn step(self: *Dragon, stands: bool, tired: bool) void {
    self.since_struck +|= 1;
    self.risen +|= 1;
    if (stands and tired) {
        self.sunk +|= 1;
        return;
    }
    if (stands and self.sunk > 0) self.risen = 0;
    if (!stands) self.risen = std.math.maxInt(u16);
    self.sunk = 0;
}

pub fn struck(self: *Dragon) void {
    self.since_struck = 0;
}

/// he runs no longer, he ran for `ticks`
pub fn ran(self: *Dragon, ticks: u16) void {
    self.halts = ticks >= halts_from;
}

test "he sinks while his breath is gone and rises once, only where he stands" {
    const t = std.testing;
    var dragon: Dragon = .{};
    for (0..30) |_| dragon.step(true, true);
    try t.expectEqual(30, dragon.sunk);
    dragon.step(true, false);
    try t.expectEqual(0, dragon.sunk);
    try t.expectEqual(0, dragon.risen);
    dragon.step(true, false);
    try t.expectEqual(1, dragon.risen);

    dragon.step(true, true);
    dragon.step(false, false);
    try t.expect(dragon.risen > 1000);
}
