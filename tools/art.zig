//! the art libs the build's bakes, the agent's px and the tests share: grids, blades, grades

pub const Grid = @import("art/Grid.zig");
pub const cli = @import("art/cli.zig");
pub const blade = @import("art/blade.zig");
pub const grade = @import("art/grade.zig");

test {
    @import("std").testing.refAllDecls(@This());
}
