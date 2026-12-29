//! the pieces the plough's furrow is laid of: its bed, the clods turned out of it, the wheat in it

// the rule: agent/workfiles/art/zombie/game/furrow_moves.py, which wrote sheet furrow
const zombie_pack = @import("pack.zig");

pub const Strips = zombie_pack.Tables.Of(.furrow);
const levels = zombie_pack.levels;

/// px along the furrow each of the four clods is wide
pub const clods = [levels][4]u8{ .{ 6, 8, 9, 11 }, .{ 8, 10, 12, 14 }, .{ 6, 8, 9, 11 } };
/// px from the middle of a furrow to its rim
pub const deep = [levels]f64{ 3.2, 3.8, 2.2 };
/// furrows side by side, px apart
pub const rows = [levels]u8{ 1, 1, 3 };
pub const rows_most = 3;
pub const apart = 9;

/// how far across from the plough's own the `nth` furrow lies
pub fn row_off(level: u2, nth: usize) f64 {
    if (rows[level - 1] == 1) return 0;
    return (@as(f64, @floatFromInt(nth)) - 1) * apart;
}
