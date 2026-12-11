//! sheet cells of the princess, the onlooker: one per facing

const std = @import("std");
const engine = @import("engine");
const Strip = @import("engine").Strip;

pub const princess = std.enums.EnumArray(Strip.Dir, u32).init(.{
    .down = engine.cell.at(0, 33),
    .up = engine.cell.at(1, 33),
    .right = engine.cell.at(2, 33),
    .left = engine.cell.at(3, 33),
});
