//! the moon sword's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const Clip = @import("Clip.zig");

const draw = "weapon moon\nstep 2\n";
const chain = "tap attack\nstep 30\ntap attack\nstep 40\ntap heavy\nstep 50\ntap heavy\nstep 80\n";
pub const clips = [_]Clip{
    .{ .name = "swings", .human = true, .script = draw ++ "level moon 2\n" ++ chain },
    .{ .name = "hits", .human = true, .at = .{ .mob = 24 }, .script = draw ++
        "level moon 2\ntap attack\nstep 80\ntap attack\nstep 80\ntap heavy\nstep 100\n" },
    .{ .name = "crescent", .human = true, .at = .{ .mob = 90 }, .script = draw ++
        "level moon 3\ntap heavy\nstep 140\ntap heavy\nstep 140\n" },
};

pub const prefix = "moon";
