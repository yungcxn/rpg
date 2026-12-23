//! the cyborg's weapons page: the tuning fork

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const tuned = @import("pitch/tuned.zig");
const climbing = @import("pitch/climbing.zig");
const sunk = @import("pitch/sunk.zig");

pub const poses: []const []const u8 = &.{
    "fk_cut",   "fk_back",  "fk_stab", "fk_break", "fk_hold",   "fk_pluck",
    "fk_stamp", "fk_press", "fk_plow", "fk_reach", "fk_listen", "fk_carry",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("fk_light_1", tuned.light_1),
    cyborg_ideas.strip("fk_light_2", tuned.light_2),
    cyborg_ideas.strip("fk_light_3", tuned.light_3),
    cyborg_ideas.strip("fk_heavy_1", sunk.heavy_1),
    cyborg_ideas.strip("fk_heavy_2", sunk.heavy_2),
    cyborg_ideas.strip("fk_heavy_3", sunk.heavy_3),
    cyborg_ideas.strip("fk_pitch", climbing.pitched),
    cyborg_ideas.strip("fk_big", climbing.big),
};
