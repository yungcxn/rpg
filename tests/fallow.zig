//! Fallow's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const wolf = @import("wolf.zig");

// the dev start holds the rusty sword; Fallow is the fifth in the right hand's cycle
const draw = "tap swap\nstep 2\ntap swap\nstep 2\ntap swap\nstep 2\ntap swap\nstep 2\n";
// the reaps and the hook, the dash out and back
const chain = "tap attack\nstep 16\ntap attack\nstep 16\ntap attack\nstep 60\n" ++
    "tap heavy\nstep 26\ntap heavy\nstep 70\n";
// hits stop the clock a few ticks: tapped as a player does, the buffer chains each in its window
const landed = "tap attack\nstep 5\ntap attack\nstep 5\ntap attack\nstep 5\n" ++
    "tap attack\nstep 5\ntap attack\nstep 5\ntap attack\nstep 5\n" ++
    "tap attack\nstep 5\ntap attack\nstep 5\ntap attack\nstep 50\n" ++
    "tap heavy\nstep 8\ntap heavy\nstep 8\ntap heavy\nstep 8\ntap heavy\nstep 60\n";
const clips = [_]wolf.Clip{
    .{ .name = "swings", .human = true, .script = draw ++ "level fallow 1\n" ++ chain },
    .{ .name = "hits", .human = true, .at = .{ .machine = 20 }, .script = draw ++
        "level fallow 1\n" ++ landed },
    // three stacks, then the machine walks off and the sap drips its hp away
    .{ .name = "sap", .human = true, .at = .{ .machine = 20 }, .script = draw ++
        "level fallow 3\ntap attack\nstep 40\ntap attack\nstep 40\ntap attack\nstep 20\n" ++
        "robot 0 recover 1\nstep 200\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try wolf.write_clips(gpa, io, out, lines, "fallow", &clips);
}
