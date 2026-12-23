//! the cyborg's weapons page: the loose wheel's strips

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const yoyo = @import("spool/yoyo.zig");
const wheel_drive = @import("spool/wheel_drive.zig");

pub const poses: []const []const u8 = &.{ "wh_yo", "wh_push", "wh_walk" };

const strip = cyborg_ideas.strip;

pub const strips: []const FormStrip = &.{
    strip("wh_light_1", yoyo.light(0)),
    strip("wh_light_2", yoyo.light(1)),
    strip("wh_light_3", yoyo.light(2)),
    strip("wh_heavy_1", wheel_drive.heavy(0)),
    strip("wh_heavy_2", wheel_drive.heavy(1)),
    strip("wh_heavy_3", wheel_drive.heavy(2)),
    strip("wh_big", wheel_drive.big),
};
