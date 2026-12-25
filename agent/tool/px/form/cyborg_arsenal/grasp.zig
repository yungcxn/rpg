//! the cyborg's thrower, the foe is the weapon; the heavy stacks them on his palm and fells them

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const grasp_thrower = @import("grasp/thrower.zig");
const tower = @import("grasp/tower.zig");

pub const poses: []const []const u8 = &.{
    "bare_hn_club",    "bare_hn_drag", "bare_hn_sole", "bare_hn_sole_down",
    "bare_hn_sole_up", "bare_hn_hurl", "bare_hn_heel", "bare_hn_under",
    "bare_hn_tower",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("hn_light_1", grasp_thrower.light(1)),
    cyborg_ideas.strip("hn_light_2", grasp_thrower.light(2)),
    cyborg_ideas.strip("hn_light_3", grasp_thrower.light(3)),
    cyborg_ideas.strip("hn_b_heavy_1", tower.heavy(1, false)),
    cyborg_ideas.strip("hn_b_heavy_2", tower.heavy(2, false)),
    cyborg_ideas.strip("hn_b_heavy_3", tower.heavy(3, false)),
    cyborg_ideas.strip("hn_b_big", tower.heavy(2, true)),
};
