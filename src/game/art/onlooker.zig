//! sheet cells of the princess, the onlooker: one per facing

const std = @import("std");
const cell_file = @import("engine").cell;
const strip_file = @import("engine").strip;

const cell = cell_file.cell;
const Dir = strip_file.Dir;

pub const princess = std.enums.EnumArray(Dir, u32).init(.{
    .down = cell(0, 33),
    .up = cell(1, 33),
    .right = cell(2, 33),
    .left = cell(3, 33),
});
