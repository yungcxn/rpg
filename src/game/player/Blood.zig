//! the vampire's blood stacks (kb/design/forms.txt): fed, soaking hits, popped, fading

const std = @import("std");

const Blood = @This();

pub const max = 5;
// each stack cuts this many percent off a hit's harm
const cut_percent = 10;
// unfed this many ticks, a stack fades; the next one as long after it
pub const fade_ticks = 4 * 60;

stacks: u3 = 0,
// ticks since a stack was fed or faded
unfed: u16 = 0,
// ticks since the last stack was gained (its pop of sparks), held at its top
gained_ago: u8 = std.math.maxInt(u8),

/// a stack more, up to `cap` (a move fills no further than its own share); true when one came
pub fn feed(self: *Blood, cap: u3) bool {
    self.unfed = 0;
    if (self.stacks >= @min(cap, max)) return false;
    self.stacks += 1;
    self.gained_ago = 0;
    return true;
}

/// a hit's harm cut by the stacks held, then one of them popped
pub fn soak(self: *Blood, harm: u16) u16 {
    const kept: u32 = 100 - @as(u32, self.stacks) * cut_percent;
    self.stacks -|= 1;
    return @intCast(@as(u32, harm) * kept / 100);
}

pub fn step(self: *Blood) void {
    self.gained_ago +|= 1;
    if (self.stacks == 0) return;
    self.unfed += 1;
    if (self.unfed < fade_ticks) return;
    self.unfed = 0;
    self.stacks -= 1;
}

test "blood: fed up to a cap, each stack 10 % off a hit that pops one, unfed they fade in turn" {
    const t = std.testing;
    var blood: Blood = .{};
    for (0..5) |_| _ = blood.feed(3);
    try t.expectEqual(@as(u3, 3), blood.stacks);
    try t.expect(!blood.feed(3) and blood.feed(5));
    try t.expectEqual(@as(u16, 60), blood.soak(100));
    try t.expectEqual(@as(u3, 3), blood.stacks);
    for (0..fade_ticks * 3) |_| blood.step();
    try t.expectEqual(@as(u3, 0), blood.stacks);
    try t.expectEqual(@as(u16, 100), blood.soak(100));
}
