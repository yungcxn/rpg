//! one hand of the box: where it is, where it goes and how far its fingers are open

/// px of the world as seen
tip: [2]f64 = .{ 0, 0 },
from: [2]f64 = .{ 0, 0 },
to: [2]f64 = .{ 0, 0 },
goes: Glide = .{},
/// 0 a fist, 1 all its fingers spread
open: f64 = 0,
open_from: f64 = 0,
open_to: f64 = 0,
bow: nailed_box.Bow = .up,
does: enum { inside, reaches, comes_home } = .inside,
/// where it was in the last frames, the oldest first
was: [frames][2]f64 = @splat(.{ 0, 0 }),
known: u8 = 0,

const std = @import("std");
const number = @import("../../../art/base/number.zig");
const nailed_box = @import("../../../art/form/zombie/nailed_box.zig");
const Glide = @import("Glide.zig");

// the rule: Limb of agent/workfiles/art/zombie/boxjaw.py
const Hand = @This();
pub const frames = 4;

pub const Way = struct { ticks: u8, ease: Glide.Ease, open: f64 };

pub fn is_out(self: *const Hand) bool {
    return self.does != .inside;
}

/// out of the box at its `mouth`
pub fn comes_out(self: *Hand, mouth: [2]f64, bow: nailed_box.Bow) void {
    if (self.is_out()) return;
    self.tip = mouth;
    self.open = 0.6;
    self.known = 0;
    self.bow = bow;
}

pub fn reaches(self: *Hand, to: [2]f64, way: Way) void {
    self.from = self.tip;
    self.to = to;
    self.goes = .over(way.ticks, way.ease);
    self.open_from = self.open;
    self.open_to = way.open;
    self.does = .reaches;
}

pub fn goes_home(self: *Hand, ticks: u8) void {
    if (!self.is_out()) return;
    self.reaches(self.tip, .{ .ticks = ticks, .ease = .both, .open = 0.1 });
    self.does = .comes_home;
}

/// it is in at once, whatever it did
pub fn is_in(self: *Hand) void {
    self.does = .inside;
    self.known = 0;
}

/// a tick on its way; `mouth`: where it comes out of the box now
pub fn step(self: *Hand, mouth: [2]f64) void {
    if (!self.is_out() or !self.goes.runs()) return;
    if (self.does == .comes_home) self.to = mouth;
    const share = self.goes.step();
    self.tip = .{
        number.mix(self.from[0], self.to[0], share),
        number.mix(self.from[1], self.to[1], share),
    };
    self.open = number.mix(self.open_from, self.open_to, share);
    if (self.does == .comes_home and !self.goes.runs()) self.is_in();
}

/// once a frame, before it goes on
pub fn frame(self: *Hand) void {
    if (!self.is_out()) return;
    if (self.known == frames) {
        for (self.was[0 .. frames - 1], self.was[1..]) |*old, next| old.* = next;
        self.known -= 1;
    }
    self.was[self.known] = self.tip;
    self.known += 1;
}

/// where it was `frames` ago, null: it is not out that long
pub fn came_from(self: *const Hand) ?[2]f64 {
    return if (self.is_out() and self.known == frames) self.was[0] else null;
}

test "hand: out of the box, on whom it is sent at, home again wherever the box is by then" {
    const t = std.testing;
    var hand: Hand = .{};
    try t.expect(!hand.is_out());
    hand.comes_out(.{ 10, 10 }, .up);
    hand.reaches(.{ 40, 30 }, .{ .ticks = 6, .ease = .into, .open = 1 });
    for (0..6) |tick| {
        if (tick % 2 == 0) hand.frame();
        hand.step(.{ 10, 10 });
    }
    try t.expectEqual([2]f64{ 40, 30 }, hand.tip);
    try t.expectEqual(1, hand.open);
    try t.expectEqual(null, hand.came_from());
    hand.frame();
    try t.expectEqual([2]f64{ 10, 10 }, hand.came_from().?);
    hand.goes_home(4);
    for (0..3) |_| hand.step(.{ 20, 10 });
    try t.expect(hand.is_out() and hand.tip[0] < 40);
    hand.step(.{ 20, 10 });
    try t.expect(!hand.is_out());
}
