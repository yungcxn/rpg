//! the cyborg's arsenal: odd

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const snapshot = @import("odd/snapshot.zig");
const thread = @import("odd/thread.zig");
const fork = @import("odd/fork.zig");
const nailed = @import("odd/nailed.zig");
const sundial = @import("odd/sundial.zig");
const brush = @import("odd/brush.zig");

pub const poses: []const []const u8 = &.{
    "od_look", "od_snip", "od_crush", "od_sew",   "od_haul", "od_tone",
    "od_dial", "od_nail", "od_reap",  "od_brush", "od_seal",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("od_snapshot", snapshot.draw),
    cyborg_ideas.strip("od_thread", thread.draw),
    cyborg_ideas.strip("od_fork", fork.draw),
    cyborg_ideas.strip("od_nailed", nailed.draw),
    cyborg_ideas.strip("od_sundial", sundial.draw),
    cyborg_ideas.strip("od_ink", brush.draw),
};
