//! Dreck's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const wolf = @import("wolf.zig");

// the dev start holds the rusty sword; Dreck is the sixth in the right hand's cycle
const draw = "tap swap\nstep 2\ntap swap\nstep 2\ntap swap\nstep 2\ntap swap\nstep 2\n" ++
    "tap swap\nstep 2\n";
// three shivs, the backhand rip held into the flurry; the twist, then the smear
const chain = "tap attack\nstep 11\ntap attack\nstep 11\ntap attack\nstep 11\nhold attack\n" ++
    "step 60\nrelease\nstep 40\ntap heavy\nstep 26\ntap heavy\nstep 70\n";
// on a mob: it stands back up before each press, or an opened mob turns the next light into the
// riposte and the chain never gets to the rip
const still = "robot 0 recover 60000\n";
const landed = "tap attack\nstep 11\n" ++ still ++ "tap attack\nstep 11\n" ++ still ++
    "tap attack\nstep 11\n" ++ still ++ "hold attack\nstep 60\nrelease\nstep 40\n" ++ still ++
    "tap heavy\nstep 26\ntap heavy\nstep 70\n";
const clips = [_]wolf.Clip{
    .{ .name = "swings", .human = true, .script = draw ++ "level dreck 1\n" ++ chain },
    .{ .name = "hits", .human = true, .at = .{ .machine = 14 }, .script = draw ++
        "level dreck 1\n" ++ landed },
    // the twist and rip fill three stacks, then the mob's three lunges misfire
    .{ .name = "gunk", .human = true, .at = .{ .machine = 14 }, .script = draw ++
        "level dreck 3\ntap heavy\nstep 24\ntap heavy\nstep 50\n" ++
        "robot 0 windup 8\nstep 60\nrobot 0 windup 8\nstep 60\nrobot 0 windup 8\nstep 70\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try wolf.write_clips(gpa, io, out, lines, "dreck", &clips);
}
