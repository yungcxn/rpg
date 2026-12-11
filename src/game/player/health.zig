//! the player's health in half hearts: hits, death and healing; the stamina bar's size

const std = @import("std");
const art_hud = @import("../art/hud.zig");

// proofs/Proofs/Health.lean models it
pub const Hit = struct { left: u8, died: bool };

pub fn hit(health: u8, damage: u8) Hit {
    const left = health -| damage;
    return .{ .left = left, .died = left == 0 };
}

pub fn heal(health: u8, amount: u8, full: u8) u8 {
    return @min(full, health +| amount);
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
