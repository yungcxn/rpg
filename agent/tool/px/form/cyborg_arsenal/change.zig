//! the cyborg's change page: the change into him and back, one idea a strip

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const cast = @import("change/cast.zig");
const turned = @import("change/turned.zig");
const cyborg_arsenal_change_called = @import("change/called.zig");

pub const poses: []const []const u8 = &.{
    "ch_cast", "bare_ch_cast", "arm_ch_cast",
    "ch_turn", "bare_ch_turn", "arm_ch_turn",
    "ch_call", "bare_ch_call", "arm_ch_call",
    "ch_melt", "bare_ch_melt", "arm_ch_melt",
    "ch_send", "bare_ch_send", "arm_ch_send",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("ch_strip_cast", cast.draw),
    cyborg_ideas.strip("ch_strip_turned", turned.draw),
    cyborg_ideas.strip("ch_strip_called", cyborg_arsenal_change_called.draw),
};
