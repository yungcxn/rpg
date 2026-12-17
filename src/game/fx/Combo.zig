//! the player's blow chain: a tick a blow lands is a step a note higher (system/fx/combo.zig)

const std = @import("std");
const Numbers = @import("Numbers.zig");

const Combo = @This();

// the steps climb a major scale to its octave, the top note held (kb/design/sound.txt combo)
pub const scale = [_]i8{ 0, 2, 4, 5, 7, 9, 11, 12 };
// a chain this long ends on the cadence
pub const cadence_from = 4;

steps: u8 = 0,
// the chain ends as the hit numbers' does, this long after its last blow
since: u16 = Numbers.chain_ticks,

/// a blow landed this tick: the step it makes, null when this tick made one already
pub fn land(self: *Combo) ?u8 {
    if (self.since == 0 and self.steps > 0) return null;
    if (self.since >= Numbers.chain_ticks) self.steps = 0;
    self.steps +|= 1;
    self.since = 0;
    return self.steps;
}

/// the scale note step `steps` sounds (its index), the top held
pub fn note_of(steps: u8) usize {
    return @min(steps, scale.len) - 1;
}

/// a tick passed (before this tick's blows); true when a chain of cadence_from or more ended
pub fn step(self: *Combo) bool {
    if (self.since >= Numbers.chain_ticks) return false;
    self.since += 1;
    return self.since == Numbers.chain_ticks and self.steps >= cadence_from;
}

test "a step a tick: two blows in one tick are one step, the window holds, then a new chain" {
    const t = std.testing;
    var combo: Combo = .{};
    try t.expectEqual(1, combo.land());
    try t.expectEqual(null, combo.land());
    for (0..Numbers.chain_ticks - 1) |_| try t.expect(!combo.step());
    try t.expectEqual(2, combo.land());
    for (0..Numbers.chain_ticks) |_| try t.expect(!combo.step());
    try t.expectEqual(1, combo.land());
}

test "the cadence: once, only after a chain of cadence_from; the scale holds its top" {
    const t = std.testing;
    var combo: Combo = .{};
    var cadences: usize = 0;
    for (0..cadence_from - 1) |_| {
        _ = combo.land();
        _ = combo.step();
    }
    for (0..2 * Numbers.chain_ticks) |_| cadences += @intFromBool(combo.step());
    try t.expectEqual(0, cadences);
    for (0..cadence_from) |_| {
        _ = combo.land();
        _ = combo.step();
    }
    for (0..2 * Numbers.chain_ticks) |_| cadences += @intFromBool(combo.step());
    try t.expectEqual(1, cadences);
    try t.expectEqual(0, note_of(1));
    try t.expectEqual(scale.len - 1, note_of(scale.len));
    try t.expectEqual(scale.len - 1, note_of(40));
}
