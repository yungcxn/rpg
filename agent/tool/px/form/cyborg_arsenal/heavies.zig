//! the cyborg's arsenal: the red saber's heavies

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const saw = @import("heavies/saw.zig");
const breath = @import("heavies/breath.zig");
const planted = @import("heavies/planted.zig");
const hoop = @import("heavies/hoop.zig");
const behind = @import("heavies/behind.zig");
const left = @import("heavies/left.zig");
const match = @import("heavies/match.zig");
const stored = @import("heavies/stored.zig");

pub const poses: []const []const u8 = &.{
    "hv_saw",  "hv_breath", "hv_planted", "hv_stored", "hv_smear", "hv_behind",
    "hv_left", "hv_match",  "hv_turn",    "hv_front",  "hv_back",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("hv_saw", saw.draw),
    cyborg_ideas.strip("hv_breath", breath.draw),
    cyborg_ideas.strip("hv_planted", planted.draw),
    cyborg_ideas.strip("hv_stored", stored.draw),
    cyborg_ideas.strip("hv_match", match.draw),
    cyborg_ideas.strip("hv_left", left.draw),
    cyborg_ideas.strip("hv_behind", behind.draw),
    cyborg_ideas.strip("hv_smear", hoop.draw),
};
