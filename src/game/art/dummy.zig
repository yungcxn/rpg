//! sheet cells of the training dummy

const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const stand = engine_sheet_cell.at(0, 42);
pub const lean = engine_sheet_cell.at(1, 42);
pub const lean_back = engine_sheet_cell.at(2, 42);
pub const straw = engine_sheet_cell.at(3, 42);
