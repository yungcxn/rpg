//! Homesick: a roll soon after a hit snaps the player back to where it stood a second ago

const std = @import("std");

const Homesick = @This();

pub const window_ticks = 20;
pub const back_ticks = 60;
pub const returns_hp = 10;

// ticks since the last hit, held at `window_ticks` once the window is shut
since_hit: u8 = window_ticks,
// where the player stood each of the last `back_ticks` ticks in subpixels, oldest at `next`
// once full
trail: [back_ticks]@Vector(2, i32) = @splat(.{ 0, 0 }),
next: u8 = 0,
len: u8 = 0,

pub fn step(self: *Homesick, at: @Vector(2, i32), hit: bool) void {
    self.since_hit = if (hit) 0 else @min(self.since_hit + 1, window_ticks);
    self.trail[self.next] = at;
    self.next = (self.next + 1) % back_ticks;
    self.len = @min(self.len + 1, back_ticks);
}

pub fn open(self: *const Homesick) bool {
    return self.since_hit < window_ticks and self.len > 0;
}

// where the player stood a second ago (the oldest kept, early in a run)
pub fn back(self: *const Homesick) @Vector(2, i32) {
    const oldest = if (self.len < back_ticks) 0 else self.next;
    return self.trail[oldest];
}

// the trail from where the player stands now back to `back`, a point a tick
pub fn path(self: *const Homesick, out: *[back_ticks]@Vector(2, i32)) []const @Vector(2, i32) {
    const newest = self.next + back_ticks - 1;
    for (out[0..self.len], 0..) |*point, k| point.* = self.trail[(newest - k) % back_ticks];
    return out[0..self.len];
}

pub fn spend(self: *Homesick) void {
    self.since_hit = window_ticks;
}

/// he was set down elsewhere: nothing leads back
pub fn forget(self: *Homesick) void {
    self.spend();
    self.next = 0;
    self.len = 0;
}

test "set down elsewhere he has no way back, a hit there leads only as far as he stood there" {
    const t = std.testing;
    var homesick: Homesick = .{};
    for (0..back_ticks + 7) |_| homesick.step(.{ 1, 1 }, true);
    homesick.forget();
    try t.expect(!homesick.open());
    homesick.step(.{ 9, 9 }, false);
    homesick.step(.{ 8, 8 }, true);
    try t.expect(homesick.open());
    try t.expectEqual(.{ 9, 9 }, homesick.back());
}

test "the path walked whole: every reachable ring state reads newest first, ends on back" {
    const t = std.testing;
    var homesick: Homesick = .{};
    var out: [back_ticks]@Vector(2, i32) = undefined;
    try t.expectEqual(@as(usize, 0), homesick.path(&out).len);
    // (next, len) is (n % back_ticks, min(n, back_ticks)) after n steps: three laps reach
    // every pair the ring can hold, the full ring at every next twice
    for (1..3 * back_ticks + 1) |n| {
        homesick.step(.{ @intCast(n), 0 }, false);
        const got = homesick.path(&out);
        try t.expectEqual(@min(n, back_ticks), got.len);
        for (got, 0..) |point, k| try t.expectEqual(@as(i32, @intCast(n - k)), point[0]);
        try t.expectEqual(homesick.back(), got[got.len - 1]);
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
