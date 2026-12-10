//! the player's health in half hearts: hits, death and healing

// proofs/Proofs/Health.lean models it
pub const Hit = struct { left: u8, died: bool };

pub fn hit(health: u8, damage: u8) Hit {
    const left = health -| damage;
    return .{ .left = left, .died = left == 0 };
}

pub fn heal(health: u8, amount: u8, full: u8) u8 {
    return @min(full, health +| amount);
}

// FIXME: the stamina bar's tile count is hud layout, not a health rule: with Game's
// bar_fill_total and stamina_px in the hud (Game.zig FIXME)
pub const bar_middles_per_hundred = 8;

pub fn bar_middles(stamina_max: u16) u8 {
    return @intCast(@as(u32, stamina_max) * bar_middles_per_hundred / 100);
}
