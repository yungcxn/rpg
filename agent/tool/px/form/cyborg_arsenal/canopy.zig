//! the cyborg's weapons page: the umbrella's strips

const FormStrip = @import("../Strip.zig");
const strip = @import("../cyborg_ideas.zig").strip;
const taut_cloth = @import("canopy/taut_cloth.zig");

pub const poses: []const []const u8 = &.{"um_cane"};
pub const strips: []const FormStrip = &.{
    strip("um_c_light_1", taut_cloth.light_1),
    strip("um_c_light_2", taut_cloth.light_2),
    strip("um_c_light_3", taut_cloth.light_3),
    strip("um_c_heavy_1", taut_cloth.heavy_1),
    strip("um_c_heavy_2", taut_cloth.heavy_2),
    strip("um_c_heavy_3", taut_cloth.heavy_3),
};
