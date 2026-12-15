//! sheet cells of the princess, the onlooker: one per facing

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const princess = std.enums.EnumArray(EngineSheetStrip.Dir, u32).init(.{
    .down = engine_sheet_cell.at(0, 33),
    .up = engine_sheet_cell.at(1, 33),
    .right = engine_sheet_cell.at(2, 33),
    .left = engine_sheet_cell.at(3, 33),
});
