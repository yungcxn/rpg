//! the cyborg's weapons page: the saber's heavies

const std = @import("std");
const FormStrip = @import("../Strip.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");
const cleave = @import("strike/cleave.zig");
const rising_cut = @import("strike/rising_cut.zig");
const saw_roll = @import("strike/saw_roll.zig");
const guard_rip = @import("strike/guard_rip.zig");
const hew_and_boot = @import("strike/hew_and_boot.zig");

pub const poses: []const []const u8 = &.{
    "sh_cleave", "sh_rise",          "sh_roll",        "sh_leap", "sh_hew",
    "sh_turn",   "arm_sh_turn_down", "arm_sh_turn_up",
};

// level 2 against a big foe, opening with what calls the move
fn big(comptime letter: []const u8, comptime draw: anytype) [1]FormStrip {
    return .{cyborg_ideas.strip("sh_" ++ letter ++ "_big", draw)};
}

fn take(comptime letter: []const u8, comptime scene: anytype) [3]FormStrip {
    var out: [3]FormStrip = undefined;
    for (&out, 0..) |*strip, level| strip.* = cyborg_ideas.strip(
        std.fmt.comptimePrint("sh_{s}_{d}", .{ letter, level + 1 }),
        scene.draw(level),
    );
    return out;
}

pub const strips: []const FormStrip = &(take("a", cleave) ++
    take("b", rising_cut) ++ take("c", saw_roll) ++ take("d", hew_and_boot) ++
    big("a", cleave.draw(3)) ++ big("b", guard_rip.draw) ++
    big("c", saw_roll.draw(3)) ++ big("d", hew_and_boot.draw(3)));
