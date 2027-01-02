//! the cyborg's weapons page: the punch's light, the ram

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const fist_ram = @import("fist/ram.zig");

pub const poses: []const []const u8 = &.{ "bare_pl_ram", "bare_pl_ram_tap", "bare_pl_walk" };
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("pl_light_1", fist_ram.one),
    cyborg_ideas.strip("pl_light_2", fist_ram.two),
    cyborg_ideas.strip("pl_light_3", fist_ram.three),
    cyborg_ideas.strip("pl_big", fist_ram.big),
};
