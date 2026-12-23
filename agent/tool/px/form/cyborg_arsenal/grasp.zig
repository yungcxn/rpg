//! the cyborg's thrower, the foe is the weapon; three heavies: the rally, the tower, the claw

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const borrowed_claw = @import("grasp/borrowed_claw.zig");
const rally = @import("grasp/rally.zig");
const grasp_thrower = @import("grasp/thrower.zig");
const tower = @import("grasp/tower.zig");

pub const poses: []const []const u8 = &.{
    "bare_hn_club",    "bare_hn_drag",  "bare_hn_sole",  "bare_hn_sole_down",
    "bare_hn_sole_up", "bare_hn_hurl",  "bare_hn_heel",  "bare_hn_under",
    "bare_hn_carry",   "bare_hn_tower", "bare_hn_guard",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("hn_light_1", grasp_thrower.light(1)),
    cyborg_ideas.strip("hn_light_2", grasp_thrower.light(2)),
    cyborg_ideas.strip("hn_light_3", grasp_thrower.light(3)),
    cyborg_ideas.strip("hn_a_heavy_1", rally.heavy(1, false)),
    cyborg_ideas.strip("hn_a_heavy_2", rally.heavy(2, false)),
    cyborg_ideas.strip("hn_a_heavy_3", rally.heavy(3, false)),
    cyborg_ideas.strip("hn_a_big", rally.heavy(2, true)),
    cyborg_ideas.strip("hn_b_heavy_1", tower.heavy(1, false)),
    cyborg_ideas.strip("hn_b_heavy_2", tower.heavy(2, false)),
    cyborg_ideas.strip("hn_b_heavy_3", tower.heavy(3, false)),
    cyborg_ideas.strip("hn_b_big", tower.heavy(2, true)),
    cyborg_ideas.strip("hn_c_heavy_1", borrowed_claw.heavy(1, false)),
    cyborg_ideas.strip("hn_c_heavy_2", borrowed_claw.heavy(2, false)),
    cyborg_ideas.strip("hn_c_heavy_3", borrowed_claw.heavy(3, false)),
    cyborg_ideas.strip("hn_c_big", borrowed_claw.heavy(2, true)),
};
