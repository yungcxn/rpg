//! the player's health in hp: hits, death, healing, a heart's look; the stamina and mana bars

const std = @import("std");
const art_hud = @import("../art/hud.zig");

pub const half_heart: u16 = 10;
pub const heart: u16 = 2 * half_heart;
// stamina and mana share the vessel: their max, raised by vessel pieces (Skilltree)
pub const start_vessel = 25;

// proofs/Proofs/Health.lean models it
pub const Hit = struct { left: u16, died: bool };

pub fn hit(health: u16, damage: u16) Hit {
    const left = health -| damage;
    return .{ .left = left, .died = left == 0 };
}

pub fn heal(health: u16, amount: u16, full: u16) u16 {
    return @min(full, health +| amount);
}

/// how heart `i` looks at `health`: each half full at 10 hp, cracked under that, else empty
pub const Look = enum { empty, cracked, half, full_cracked, full };

pub fn look(health: u16, i: usize) Look {
    const held = @min(heart, health -| @as(u16, @intCast(i * heart)));
    if (held == heart) return .full;
    if (held > half_heart) return .full_cracked;
    if (held == half_heart) return .half;
    return if (held > 0) .cracked else .empty;
}

// the stamina and mana bars: a middle tile per 10 points of the vessel (the hud draws them)
pub const points_per_middle = 10;

pub fn bar_middles(vessel: u16) u8 {
    return @intCast(vessel / points_per_middle);
}

pub fn bar_fill_total(vessel: u16) u8 {
    const middles = bar_middles(vessel);
    const fill = art_hud.stamina.fill_px;
    return fill[0] + fill[2] + middles * fill[1];
}

pub fn bar_fill(points: f32, vessel: u16) u8 {
    const share = std.math.clamp(points / @as(f32, @floatFromInt(vessel)), 0, 1);
    return @intFromFloat(@round(share * @as(f32, @floatFromInt(bar_fill_total(vessel)))));
}

test "a heart's halves: full at 10 hp, cracked under that, empty at none" {
    const t = std.testing;
    try t.expectEqual(.full, look(3 * heart, 2));
    try t.expectEqual(.empty, look(3 * heart, 3));
    try t.expectEqual(.half, look(heart + half_heart, 1));
    try t.expectEqual(.cracked, look(heart + 1, 1));
    try t.expectEqual(.cracked, look(heart + half_heart - 1, 1));
    try t.expectEqual(.full_cracked, look(heart + half_heart + 1, 1));
    try t.expectEqual(.full_cracked, look(2 * heart - 1, 1));
    try t.expectEqual(.empty, look(heart, 1));
    try t.expectEqual(.empty, look(0, 0));
    try t.expectEqual(.full, look(std.math.maxInt(u16), 7));
}
