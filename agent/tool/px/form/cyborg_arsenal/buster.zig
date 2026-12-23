//! the cyborg's weapons page: the buster's light and its hung sphere

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");

const hung_sphere = @import("buster/hung_sphere.zig");
const round = @import("buster/round.zig");
const range = @import("buster/range.zig");

const strip = cyborg_ideas.strip;

pub const poses: []const []const u8 = &.{
    "bu_aim1", "bu_aim2", "bu_aim3",   "bu_tap", "bu_fire",     "bu_full",
    "bu_push", "bu_snap", "bu_clench", "bu_jab", "bu_backfist", "bu_deep",
};
pub const strips: []const FormStrip = &.{
    strip("bu_light_1", round.shown(range.take, 1)),
    strip("bu_light_2", round.shown(range.take, 2)),
    strip("bu_light_3", round.shown(range.take, 3)),
    strip("bu_heavy_1", hung_sphere.shown(0)),
    strip("bu_heavy_2", hung_sphere.shown(1)),
    strip("bu_heavy_3", hung_sphere.shown(2)),
    strip("bu_miss_3", hung_sphere.shown(4)),
    strip("bu_big", hung_sphere.shown(3)),
};
