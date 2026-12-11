//! sheet cells every mob shares: walk, alert, wind up, lunge, stagger, wreck

const cell_file = @import("engine").cell;

const cell = cell_file.cell;
const glowing = cell_file.glowing;

pub const walk = [4]u32{ at(36, 29), at(39, 29), at(42, 29), at(45, 29) };
pub const w = 3;
pub const alert = at(77, 1);
pub const alert_dark = at(98, 1);
pub const windup = [2]u32{ at(80, 1), at(83, 1) };
pub const lunge = at(86, 1);
pub const recover = at(89, 1);
pub const stagger = at(92, 1);
pub const wreck = at(95, 1);

fn at(tx: u8, ty: u8) u32 {
    return glowing(cell(tx, ty));
}
