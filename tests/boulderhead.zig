//! Boulderhead's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const wolf = @import("wolf.zig");

// the bag holds no Boulderhead yet: the right hand takes it straight
const draw = "weapon boulderhead\nstep 2\n";
// the pendulum and its back swing, the crush and the spin, the charged drop and its crack
const swings = "tap attack\nstep 30\ntap attack\nstep 70\ntap heavy\nstep 40\ntap heavy\n" ++
    "step 70\nhold attack\nstep 70\nrelease\nstep 80\n";
// a crab that stands for each press: the stone's hit, the crush on it, then one thrown into
// the wall behind it
const still = "robot 0 recover 60000\n";
const clips = [_]wolf.Clip{
    .{ .name = "swings", .human = true, .script = draw ++ swings },
    .{ .name = "hits", .human = true, .at = .{ .machine = 22 }, .script = draw ++
        "kind 0 crab 250\n" ++ still ++ "tap attack\nstep 50\n" ++ still ++
        "tap heavy\nstep 70\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try wolf.write_clips(gpa, io, out, lines, "boulderhead", &clips);
}
