//! the cyborg's weapons page: the punch's light, the ram

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const ram = @import("fist/ram.zig");

pub const poses: []const []const u8 = &.{ "bare_pl_ram", "bare_pl_ram_tap", "bare_pl_walk" };
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("pl_light_1", ram.one),
    cyborg_ideas.strip("pl_light_2", ram.two),
    cyborg_ideas.strip("pl_light_3", ram.three),
    cyborg_ideas.strip("pl_big", ram.big),
};
