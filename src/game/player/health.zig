//! the player's health in hp: hits, death and healing, a heart's look; the stamina bar's size

const std = @import("std");
const art_hud = @import("../art/hud.zig");

pub const half_heart: u16 = 10;
pub const heart: u16 = 2 * half_heart;

// proofs/Proofs/Health.lean models it
pub const Hit = struct { left: u16, died: bool };

pub fn hit(health: u16, damage: u16) Hit {
    const left = health -| damage;
    return .{ .left = left, .died = left == 0 };
}

pub fn heal(health: u16, amount: u16, full: u16) u16 {
    return @min(full, health +| amount);
}

/// the halves heart `i` shows at `health`: a half shows while it holds any hp
pub fn halves(health: u16, i: usize) u2 {
    const before = i * heart;
    if (health <= before) return 0;
    return @intCast(@min(2, (health - before + half_heart - 1) / half_heart));
}

// the stamina bar: its middle tiles grow with the stamina max (the hud draws it, Game fills it)
pub const bar_middles_per_hundred = 8;

pub fn bar_middles(stamina_max: u16) u8 {
    return @intCast(@as(u32, stamina_max) * bar_middles_per_hundred / 100);
}

pub fn bar_fill_total(stamina_max: u16) u8 {
    const middles = bar_middles(stamina_max);
    const fill = art_hud.stamina.fill_px;
    return fill[0] + fill[2] + middles * fill[1];
}

pub fn stamina_px(stamina: f32, stamina_max: u16) u8 {
    const share = std.math.clamp(stamina / @as(f32, @floatFromInt(stamina_max)), 0, 1);
    return @intFromFloat(@round(share * @as(f32, @floatFromInt(bar_fill_total(stamina_max)))));
}

test "a heart shows a half while the half holds any hp, whole hearts as before" {
    const t = std.testing;
    try t.expectEqual(2, halves(3 * heart, 2));
    try t.expectEqual(0, halves(3 * heart, 3));
    try t.expectEqual(1, halves(heart + half_heart, 1));
    try t.expectEqual(1, halves(heart + 1, 1));
    try t.expectEqual(2, halves(heart + half_heart + 1, 1));
    try t.expectEqual(0, halves(heart, 1));
    try t.expectEqual(0, halves(0, 0));
}
