//! the cyborg's weapons page: the loose wheel's strips

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const yoyo = @import("spool/yoyo.zig");
const wheel_drive = @import("spool/wheel_drive.zig");
const drag_scenes = @import("spool/drag_scenes.zig");

pub const poses: []const []const u8 = &.{ "wh_yo", "wh_push", "wh_walk", "wh_back", "wh_side" };

const strip = cyborg_ideas.strip;

pub const strips: []const FormStrip = &.{
    strip("wh_light_1", yoyo.light(0)),
    strip("wh_light_2", yoyo.light(1)),
    strip("wh_light_3", yoyo.light(2)),
    strip("wh_heavy_1", drag_scenes.heavy(0)),
    strip("wh_heavy_2", drag_scenes.heavy(1)),
    strip("wh_heavy_3", drag_scenes.heavy(2)),
    strip("wh_empty", drag_scenes.spent),
    strip("wh_big", wheel_drive.big),
};
