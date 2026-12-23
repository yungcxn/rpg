//! the cyborg's weapons page: the glass pipe

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const big_front = @import("blower/big_front.zig");
const bubbles = @import("blower/bubbles.zig");
const far_shot = @import("blower/far_shot.zig");
const hot_cold = @import("blower/hot_cold.zig");

pub const poses: []const []const u8 = &.{ "gl_lash", "gl_blow", "gl_bat", "gl_far", "gl_easy" };
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("gl_a_light_1", hot_cold.light(1)),
    cyborg_ideas.strip("gl_a_light_2", hot_cold.light(2)),
    cyborg_ideas.strip("gl_a_light_3", hot_cold.light(3)),
    cyborg_ideas.strip("gl_a_heavy_1", bubbles.heavy(1)),
    cyborg_ideas.strip("gl_a_heavy_2", bubbles.heavy(2)),
    cyborg_ideas.strip("gl_a_heavy_3", bubbles.heavy(3)),
    cyborg_ideas.strip("gl_far_1", far_shot.strips[0]),
    cyborg_ideas.strip("gl_far_2", far_shot.strips[1]),
    cyborg_ideas.strip("gl_far_3", far_shot.strips[2]),
    cyborg_ideas.strip("gl_big", big_front.draw),
};
