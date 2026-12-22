//! the cyborg's arsenal: rockets

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const fins = @import("rockets/fins.zig");
const braid = @import("rockets/braid.zig");
const sting = @import("rockets/sting.zig");
const sling = @import("rockets/sling.zig");

pub const poses: []const []const u8 = &.{
    "rk_hop",      "rk_bow",       "rk_tube", "rk_low", "rk_sling",
    "arm_rk_tube", "arm_rk_sling",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("rk_fins_1", fins.draw(1)),
    cyborg_ideas.strip("rk_fins_2", fins.draw(2)),
    cyborg_ideas.strip("rk_fins_3", fins.draw(3)),
    cyborg_ideas.strip("rk_braid_1", braid.draw(1)),
    cyborg_ideas.strip("rk_braid_2", braid.draw(2)),
    cyborg_ideas.strip("rk_braid_3", braid.draw(3)),
    cyborg_ideas.strip("rk_sting_1", sting.draw(1)),
    cyborg_ideas.strip("rk_sting_2", sting.draw(2)),
    cyborg_ideas.strip("rk_sting_3", sting.draw(3)),
    cyborg_ideas.strip("rk_wheel_1", sling.draw(1)),
    cyborg_ideas.strip("rk_wheel_2", sling.draw(2)),
    cyborg_ideas.strip("rk_wheel_3", sling.draw(3)),
};
