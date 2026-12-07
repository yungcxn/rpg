//! Homesick: a roll soon after a hit snaps the player back to where it stood a second ago

const std = @import("std");

const Homesick = @This();

pub const window_ticks = 20;
pub const back_ticks = 60;
pub const returns_half_hearts = 1;

// ticks since the last hit, held at `window_ticks` once the window is shut
since_hit: u8 = window_ticks,
// where the player stood each of the last `back_ticks` ticks, oldest at `next` once full
trail: [back_ticks][2]f32 = @splat(.{ 0, 0 }),
next: u8 = 0,
len: u8 = 0,

pub fn step(self: *Homesick, at: [2]f32, hit: bool) void {
    self.since_hit = if (hit) 0 else @min(self.since_hit + 1, window_ticks);
    self.trail[self.next] = at;
    self.next = (self.next + 1) % back_ticks;
    self.len = @min(self.len + 1, back_ticks);
}

pub fn open(self: *const Homesick) bool {
    return self.since_hit < window_ticks and self.len > 0;
}

// where the player stood a second ago (the oldest kept, early in a run)
pub fn back(self: *const Homesick) [2]f32 {
    const oldest = if (self.len < back_ticks) 0 else self.next;
    return self.trail[oldest];
}

pub fn spend(self: *Homesick) void {
    self.since_hit = window_ticks;
}

test "the trail keeps the last second: back is where the player stood 60 ticks before" {
    const t = std.testing;
    var h: Homesick = .{};
    h.step(.{ 5, 5 }, false);
    try t.expectEqual([2]f32{ 5, 5 }, h.back());
    for (1..200) |k| {
        const x: f32 = @floatFromInt(k);
        h.step(.{ x, 0 }, false);
        const want: f32 = if (k < back_ticks) 5 else x - (back_ticks - 1);
        try t.expectEqual(want, h.back()[0]);
    }
}

test "the window: open for 20 ticks from a hit, shut after, shut once spent" {
    const t = std.testing;
    var h: Homesick = .{};
    h.step(.{ 0, 0 }, false);
    try t.expect(!h.open());
    h.step(.{ 0, 0 }, true);
    for (0..window_ticks - 1) |_| {
        try t.expect(h.open());
        h.step(.{ 0, 0 }, false);
    }
    try t.expect(h.open());
    h.step(.{ 0, 0 }, false);
    try t.expect(!h.open());
    h.step(.{ 0, 0 }, true);
    h.spend();
    try t.expect(!h.open());
}
