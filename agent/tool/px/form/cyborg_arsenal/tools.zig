//! the cyborg's arsenal: the machines his arm turns into

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const spool = @import("tools/spool.zig");
const umbrella = @import("tools/umbrella.zig");
const drill = @import("tools/drill.zig");
const poles = @import("tools/poles.zig");
const nailer = @import("tools/nailer.zig");
const glass = @import("tools/glass.zig");

pub const poses: []const []const u8 = &.{
    "tl_wheel", "tl_umbrella", "tl_drill", "tl_poles", "tl_nailer", "tl_glass",
};

pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("tl_wheel", spool.draw),
    cyborg_ideas.strip("tl_umbrella", umbrella.draw),
    cyborg_ideas.strip("tl_drill", drill.draw),
    cyborg_ideas.strip("tl_poles", poles.draw),
    cyborg_ideas.strip("tl_nailer", nailer.draw),
    cyborg_ideas.strip("tl_glass", glass.draw),
};
