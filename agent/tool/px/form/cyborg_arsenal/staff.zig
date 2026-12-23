//! the cyborg's weapons page: the staff, the vaulter

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const hops = @import("staff/hops.zig");
const vault = @import("staff/vault.zig");

pub const poses: []const []const u8 = &.{ "sf_rest", "sf_stab", "sf_whirl", "sf_vault", "sf_hop" };

pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("sf_light_1", vault.light(1)),
    cyborg_ideas.strip("sf_light_2", vault.light(2)),
    cyborg_ideas.strip("sf_light_3", vault.light(3)),
    cyborg_ideas.strip("sf_heavy_1", hops.heavy(1)),
    cyborg_ideas.strip("sf_heavy_2", hops.heavy(2)),
    cyborg_ideas.strip("sf_heavy_3", hops.heavy(3)),
    cyborg_ideas.strip("sf_big", hops.against_a_wall),
};
