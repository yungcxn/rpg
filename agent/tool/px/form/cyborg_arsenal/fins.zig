//! the cyborg's weapons page: the rockets on his back, a passive of every weapon

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const volley = @import("fins/volley.zig");

pub const poses: []const []const u8 = &.{ "rk_hop", "rk_load", "rk_stride" };
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("rk_a_1", volley.draw(.forge, 1)),
    cyborg_ideas.strip("rk_a_2", volley.draw(.forge, 2)),
    cyborg_ideas.strip("rk_a_3", volley.draw(.forge, 3)),
    cyborg_ideas.strip("rk_b_1", volley.draw(.crackle, 1)),
    cyborg_ideas.strip("rk_b_2", volley.draw(.crackle, 2)),
    cyborg_ideas.strip("rk_b_3", volley.draw(.crackle, 3)),
    cyborg_ideas.strip("rk_c_1", volley.draw(.drawn, 1)),
    cyborg_ideas.strip("rk_c_2", volley.draw(.drawn, 2)),
    cyborg_ideas.strip("rk_c_3", volley.draw(.drawn, 3)),
};
