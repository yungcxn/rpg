//! the cyborg's weapons page: the punch's heavy, a blow that takes the breath

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const gut_blow = @import("breath/gut_blow.zig");
const lung_draw = @import("breath/lung_draw.zig");
const chest_pump = @import("breath/chest_pump.zig");

pub const poses: []const []const u8 = &.{
    "bare_br_blow", "bare_br_walk", "bare_pl_ram", "bare_pl_walk",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("br_a_1", gut_blow.one),
    cyborg_ideas.strip("br_a_2", gut_blow.two),
    cyborg_ideas.strip("br_a_3", gut_blow.three),
    cyborg_ideas.strip("br_a_timing", gut_blow.timing),
    cyborg_ideas.strip("br_b_1", lung_draw.one),
    cyborg_ideas.strip("br_b_2", lung_draw.two),
    cyborg_ideas.strip("br_b_3", lung_draw.three),
    cyborg_ideas.strip("br_b_timing", lung_draw.timing),
    cyborg_ideas.strip("br_c_1", chest_pump.one),
    cyborg_ideas.strip("br_c_2", chest_pump.two),
    cyborg_ideas.strip("br_c_3", chest_pump.three),
    cyborg_ideas.strip("br_c_timing", chest_pump.timing),
};
