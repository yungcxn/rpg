//! sheet cells of the princess, the onlooker: one per facing

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");

pub const princess = std.enums.EnumArray(SheetStrip.Dir, u32).init(.{
    .down = cell.at(0, 33),
    .up = cell.at(1, 33),
    .right = cell.at(2, 33),
    .left = cell.at(3, 33),
});
