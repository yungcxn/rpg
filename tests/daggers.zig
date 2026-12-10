//! Shears' sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const wolf = @import("wolf.zig");

// the bag holds no shears yet: the right hand takes it straight
const draw = "weapon daggers\nstep 2\n";
// the snip chain to its snap, the scissor shear, the charged run through
const swings = "tap attack\nstep 12\ntap attack\nstep 12\ntap attack\nstep 12\ntap attack\n" ++
    "step 50\ntap heavy\nstep 50\nhold attack\nstep 70\nrelease\nstep 60\n";
// a crab that stands for each press, faced away for the back cuts
const still = "robot 0 recover 60000\n";
const snips = "tap attack\nstep 12\n" ++ still ++ "tap attack\nstep 12\n" ++ still ++
    "tap attack\nstep 40\n";
const clips = [_]wolf.Clip{
    .{ .name = "swings", .human = true, .script = draw ++ swings },
    .{ .name = "hits", .human = true, .at = .{ .machine = 22 }, .script = draw ++
        "kind 0 crab 250\n" ++ still ++ snips ++ "tap heavy\nstep 50\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try wolf.write_clips(gpa, io, out, lines, "daggers", &clips);
}
