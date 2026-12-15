//! the art libs the build's bakes, the agent's px and the tests share: grids, blades, grades

pub const Grid = @import("art/Grid.zig");
pub const Rect = @import("art/Rect.zig");
pub const hash = @import("art/hash.zig");
pub const flood = @import("art/flood.zig");
pub const shadow = @import("art/shadow.zig");
pub const cli = @import("art/cli.zig");
pub const normal_rgb = @import("art/normal_rgb.zig");
pub const blade = @import("art/blade.zig");
pub const grade = @import("art/grade.zig");
pub const blade_overlay = @import("art/blade/overlay.zig");
pub const blade_look = @import("art/blade/look.zig");
pub const blade_saber = @import("art/blade/saber.zig");
pub const blade_paint = @import("art/blade/paint.zig");

test {
    @import("std").testing.refAllDecls(@This());
}
