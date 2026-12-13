//! Boulderhead's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const Clip = @import("Clip.zig");

// the right hand takes Boulderhead straight from the bag
const draw = "weapon boulderhead\nstep 2\n";
// the pendulum and its back swing, the crush and the spin, the charged drop and its crack
const swings = "tap attack\nstep 30\ntap attack\nstep 70\ntap heavy\nstep 40\ntap heavy\n" ++
    "step 70\nhold attack\nstep 70\nrelease\nstep 80\n";
// a crab that stands for each press: the stone's hit, the crush on it, then one thrown into
// the wall behind it
const still = "mob 0 recover 60000\n";
const at_rock = "hold left\nstep 40\nrelease\ntap right\nstep 3\nhold attack\nstep 70\n" ++
    "release\nstep 80\n";
const clips = [_]Clip{
    .{ .name = "swings", .human = true, .script = draw ++ swings },
    .{ .name = "hits", .human = true, .at = .{ .mob = 22 }, .script = draw ++
        "kind 0 crab 250\n" ++ still ++ "tap attack\nstep 50\n" ++ still ++
        "tap heavy\nstep 70\n" },
    // three tiles short of a rock, the charged drop: the crack runs on and meets it (the
    // review's before: the same without the wall's own sound)
    .{ .name = "crack_wall", .human = true, .at = .{ .thing = .rock }, .script = draw ++ at_rock },
    .{
        .name = "crack_wall_mute",
        .human = true,
        .at = .{ .thing = .rock },
        .script = draw ++ at_rock,
        .mute = .initOne(.boulderhead_crack_wall),
    },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "boulderhead", &clips);
}
