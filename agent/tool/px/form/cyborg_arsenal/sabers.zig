//! the cyborg's arsenal: sets, six weapons in place of the saber

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");

pub const poses: []const []const u8 = &.{
    "st_twin",     "st_top",    "st_top_d",  "st_top_u",  "st_staff",
    "st_hammer",   "st_hurl",   "st_hurl_d", "st_hurl_u", "st_fan",
    "st_reversed", "st_recoil",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("st_twin", @import("sabers/twin.zig").draw),
    cyborg_ideas.strip("st_staff", @import("sabers/staff.zig").draw),
    cyborg_ideas.strip("st_hammer", @import("sabers/hammer.zig").draw),
    cyborg_ideas.strip("st_fan", @import("sabers/fan.zig").draw),
    cyborg_ideas.strip("st_reversed", @import("sabers/reversed.zig").draw),
    cyborg_ideas.strip("st_recoil", @import("sabers/recoil.zig").draw),
};
