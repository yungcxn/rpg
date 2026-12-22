//! the cyborg's arsenal: punch

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const driver = @import("blows/driver.zig");
const uproot = @import("blows/uproot.zig");
const crowd = @import("blows/crowd.zig");
const palm = @import("blows/palm.zig");
const hand = @import("blows/hand.zig");
const knock = @import("blows/knock.zig");
const throw = @import("blows/throw.zig");

pub const poses: []const []const u8 = &.{
    "pn_driver",       "pn_uproot",    "pn_throw",      "pn_crowd",
    "pn_palm",         "pn_hand",      "pn_knock",      "bare_pn_driver",
    "bare_pn_uproot",  "bare_pn_spin", "bare_pn_throw", "bare_pn_crowd",
    "bare_pn_palm",    "bare_pn_hand", "bare_pn_knock", "bare_pn_spin_down",
    "bare_pn_spin_up",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("pn_driver", driver.draw),
    cyborg_ideas.strip("pn_uproot", uproot.draw),
    cyborg_ideas.strip("pn_throw", throw.draw),
    cyborg_ideas.strip("pn_crowd", crowd.draw),
    cyborg_ideas.strip("pn_palm", palm.draw),
    cyborg_ideas.strip("pn_hand", hand.draw),
    cyborg_ideas.strip("pn_knock", knock.draw),
};
