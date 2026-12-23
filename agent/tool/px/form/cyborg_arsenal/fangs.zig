//! the cyborg's weapons page: the fangs, one light set and three heavies on two hooked blades

const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const bite_spin = @import("fangs/bite_spin.zig");
const tow_line = @import("fangs/tow_line.zig");
const long_jaws = @import("fangs/long_jaws.zig");
const lit_fang = @import("fangs/lit_fang.zig");
const leg_anchor = @import("fangs/leg_anchor.zig");

pub const poses: []const []const u8 = &.{
    "fg_set",       "fg_turn",      "fg_bite",      "fg_run",
    "fg_reach",     "fg_fly",       "fg_sway",      "fg_hunt",
    "fg_cord",      "arm_fg_view0", "arm_fg_view1", "arm_fg_view2",
    "arm_fg_view3", "arm_fg_view4", "arm_fg_view5", "arm_fg_view6",
    "arm_fg_view7",
};
pub const strips: []const FormStrip = &.{
    cyborg_ideas.strip("fg_light_1", bite_spin.light(1)),
    cyborg_ideas.strip("fg_light_2", bite_spin.light(2)),
    cyborg_ideas.strip("fg_light_3", bite_spin.light(3)),
    cyborg_ideas.strip("fg_a_heavy_1", tow_line.heavy(1)),
    cyborg_ideas.strip("fg_a_heavy_2", tow_line.heavy(2)),
    cyborg_ideas.strip("fg_a_heavy_3", tow_line.heavy(3)),
    cyborg_ideas.strip("fg_b_heavy_1", long_jaws.heavy(1)),
    cyborg_ideas.strip("fg_b_heavy_2", long_jaws.heavy(2)),
    cyborg_ideas.strip("fg_b_heavy_3", long_jaws.heavy(3)),
    cyborg_ideas.strip("fg_c_heavy_1", lit_fang.heavy(1)),
    cyborg_ideas.strip("fg_c_heavy_2", lit_fang.heavy(2)),
    cyborg_ideas.strip("fg_c_heavy_3", lit_fang.heavy(3)),
    cyborg_ideas.strip("fg_big", leg_anchor.big),
};
