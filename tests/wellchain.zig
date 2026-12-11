//! the Well Chain's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const wolf = @import("wolf.zig");

// the bag holds no chain yet: the right hand takes it straight
const draw = "weapon wellchain\nstep 2\n";
// lash, back lash, lash held into the whirl; a cast at nothing; the charged slam
const swings = "tap attack\nstep 13\ntap attack\nstep 12\nhold attack\nstep 60\nrelease\n" ++
    "step 40\ntap heavy\nstep 50\nhold attack\nstep 70\nrelease\nstep 60\n";
// the chain landing on a crab that stands for each press
const still = "robot 0 recover 60000\n";
const lashes = "tap attack\nstep 13\n" ++ still ++ "tap attack\nstep 12\n" ++ still ++
    "tap attack\nstep 40\n";
const clips = [_]wolf.Clip{
    .{ .name = "swings", .human = true, .script = draw ++ swings },
    .{ .name = "hits", .human = true, .at = .{ .machine = 26 }, .script = draw ++
        "kind 0 crab 250\n" ++ still ++ lashes },
    // a grazer hooked and reeled in, then a crab the cast leaps the player to
    .{ .name = "hook", .human = true, .at = .{ .machine = 40 }, .script = draw ++
        "kind 0 grazer 250\n" ++ still ++ "tap heavy\nstep 60\n" },
    .{ .name = "leap", .human = true, .at = .{ .machine = 40 }, .script = draw ++
        "kind 0 crab 250\n" ++ still ++ "tap heavy\nstep 70\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try wolf.write_clips(gpa, io, out, lines, "wellchain", &clips);
}
