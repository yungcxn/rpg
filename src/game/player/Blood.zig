//! the vampire's blood stacks (kb/design/forms.txt blood economy): fed, soak, pop, leak

const std = @import("std");

const Blood = @This();

pub const max = 5;
// each stack cuts this many percent off a hit's harm
const cut_percent = 10;
// his blood leaks: a stack every this many ticks, fed or not (the user 2026-12-21)
const leak_ticks = 4 * 60;

stacks: u3 = 0,
// ticks since the last stack leaked (or the first was fed)
leaking: u16 = 0,
// ticks since the last stack was gained (its pop of sparks), held at its top
gained_ago: u8 = std.math.maxInt(u8),

/// a stack more, up to `cap` (a move fills no further than its own share); true when one came
pub fn feed(self: *Blood, cap: u3) bool {
    if (self.stacks == 0) self.leaking = 0;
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
    self.leaking += 1;
    if (self.leaking < leak_ticks) return;
    self.leaking = 0;
    self.stacks -= 1;
}

test "blood: fed up to a cap, each stack 10 % off a hit that pops one, they leak in turn" {
    const t = std.testing;
    var blood: Blood = .{};
    for (0..5) |_| _ = blood.feed(3);
    try t.expectEqual(@as(u3, 3), blood.stacks);
    try t.expect(!blood.feed(3) and blood.feed(5));
    try t.expectEqual(@as(u16, 60), blood.soak(100));
    try t.expectEqual(@as(u3, 3), blood.stacks);
    for (0..leak_ticks * 3) |_| blood.step();
    try t.expectEqual(@as(u3, 0), blood.stacks);
    try t.expectEqual(@as(u16, 100), blood.soak(100));
}

test "blood: it leaks a stack every few seconds even while fed" {
    const t = std.testing;
    var blood: Blood = .{};
    for (0..4) |_| _ = blood.feed(max);
    for (0..leak_ticks - 1) |tick| {
        if (tick % 30 == 0) _ = blood.feed(max);
        blood.step();
    }
    try t.expectEqual(@as(u3, 5), blood.stacks);
    blood.step();
    try t.expectEqual(@as(u3, 4), blood.stacks);
}
