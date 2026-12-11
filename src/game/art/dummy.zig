//! sheet cells of the training dummy

const cell_file = @import("engine").cell;

const cell = cell_file.cell;

pub const stand = cell(0, 42);
pub const lean = cell(1, 42);
pub const lean_back = cell(2, 42);
pub const straw = cell(3, 42);
