//! sheet cells of the clouds: 8 px dither patches (agent/workfiles/art/clouds.txt)

const engine_sheet_cell = @import("engine:sheet/cell.zig");

const palette = @import("palette");

// the patches' block: each tile holds an 8 px patch in its top left; row k is frame k, the
// pattern slid 2 px further west
pub const col = 88;
pub const row = 156;
pub const frames = 4;
pub const slide_px = 2;
pub const patch_px = 8;

// where a kind's levels start in the block (thin to thick), and the tint it is drawn in
pub const Look = struct { first: u8, levels: u8, tint: palette.Color };

// the patch of `look` at `level` (1..levels) in frame `frame`
pub fn patch(look: Look, level: u8, frame: u8) u32 {
    return engine_sheet_cell.at(col + look.first + level - 1, row + frame);
}
