//! the cyborg's thrower, three machines: the foe as a club, the juggler, the launcher

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const juggler = @import("grasp/juggler.zig");
const launcher = @import("grasp/launcher.zig");
const thrower = @import("grasp/thrower.zig");

pub const poses: []const []const u8 = &.{
    "bare_hn_club",    "bare_hn_drag",   "bare_hn_sole", "bare_hn_sole_down",
    "bare_hn_sole_up", "bare_hn_stamp",  "bare_hn_hurl", "bare_hn_heel",
    "bare_hn_juggle",  "bare_hn_under",  "hn_shell",     "bare_hn_shell",
    "bare_hn_carry",   "bare_hn_spring",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("hn_a_light_1", thrower.light(1)),
    cyborg_ideas.strip("hn_a_light_2", thrower.light(2)),
    cyborg_ideas.strip("hn_a_light_3", thrower.light(3)),
    cyborg_ideas.strip("hn_a_heavy_1", thrower.heavy(1)),
    cyborg_ideas.strip("hn_a_heavy_2", thrower.heavy(2)),
    cyborg_ideas.strip("hn_a_heavy_3", thrower.heavy(3)),
    cyborg_ideas.strip("hn_a_big", thrower.felling),
    cyborg_ideas.strip("hn_b_light_1", juggler.light(1)),
    cyborg_ideas.strip("hn_b_light_2", juggler.light(2)),
    cyborg_ideas.strip("hn_b_light_3", juggler.light(3)),
    cyborg_ideas.strip("hn_b_heavy_1", juggler.heavy(1)),
    cyborg_ideas.strip("hn_b_heavy_2", juggler.heavy(2)),
    cyborg_ideas.strip("hn_b_heavy_3", juggler.heavy(3)),
    cyborg_ideas.strip("hn_b_big", juggler.walled),
    cyborg_ideas.strip("hn_c_light_1", launcher.light(1)),
    cyborg_ideas.strip("hn_c_light_2", launcher.light(2)),
    cyborg_ideas.strip("hn_c_light_3", launcher.light(3)),
    cyborg_ideas.strip("hn_c_heavy_1", launcher.heavy(1)),
    cyborg_ideas.strip("hn_c_heavy_2", launcher.heavy(2)),
    cyborg_ideas.strip("hn_c_heavy_3", launcher.heavy(3)),
    cyborg_ideas.strip("hn_c_big", launcher.shoved),
};
