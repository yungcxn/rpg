//! the cyborg's weapons page: the umbrella's four sets

const FormStrip = @import("../Strip.zig");
const strip = @import("../cyborg_ideas.zig").strip;
const choice = @import("canopy/choice.zig");
const garden = @import("canopy/garden.zig");
const gathered = @import("canopy/gathered.zig");
const lofted = @import("canopy/lofted.zig");

pub const poses: []const []const u8 = &.{ "um_cane", "um_wind", "um_mix" };
pub const strips: []const FormStrip = &.{
    strip("um_a_light_1", lofted.light_1),
    strip("um_a_light_2", lofted.light_2),
    strip("um_a_light_3", lofted.light_3),
    strip("um_a_heavy_1", lofted.heavy_1),
    strip("um_a_heavy_2", lofted.heavy_2),
    strip("um_a_heavy_3", lofted.heavy_3),
    strip("um_b_light_1", gathered.light_1),
    strip("um_b_light_2", gathered.light_2),
    strip("um_b_light_3", gathered.light_3),
    strip("um_b_heavy_1", gathered.heavy_1),
    strip("um_b_heavy_2", gathered.heavy_2),
    strip("um_b_heavy_3", gathered.heavy_3),
    strip("um_c_light_1", choice.light_1),
    strip("um_c_light_2", choice.light_2),
    strip("um_c_light_3", choice.light_3),
    strip("um_c_heavy_1", choice.heavy_1),
    strip("um_c_heavy_2", choice.heavy_2),
    strip("um_c_heavy_3", choice.heavy_3),
    strip("um_d_light_1", garden.light_1),
    strip("um_d_light_2", garden.light_2),
    strip("um_d_light_3", garden.light_3),
    strip("um_d_heavy_1", garden.heavy_1),
    strip("um_d_heavy_2", garden.heavy_2),
    strip("um_d_heavy_3", garden.heavy_3),
};
