//! Fallow's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const Clip = @import("Clip.zig");

const draw = "weapon fallow\nstep 2\n";
// the reaps and the hook, the dash out and back
const chain = "tap attack\nstep 16\ntap attack\nstep 16\ntap attack\nstep 60\n" ++
    "tap heavy\nstep 26\ntap heavy\nstep 70\n";
// hits stop the clock a few ticks: tapped as a player does, the buffer chains each in its window
const landed = "tap attack\nstep 5\ntap attack\nstep 5\ntap attack\nstep 5\n" ++
    "tap attack\nstep 5\ntap attack\nstep 5\ntap attack\nstep 5\n" ++
    "tap attack\nstep 5\ntap attack\nstep 5\ntap attack\nstep 50\n" ++
    "tap heavy\nstep 8\ntap heavy\nstep 8\ntap heavy\nstep 8\ntap heavy\nstep 60\n";
const spin = "hold heavy\nstep 50\nrelease\nstep 90\n";
const clips = [_]Clip{
    .{ .name = "swings", .human = true, .script = draw ++ "level fallow 1\n" ++ chain },
    .{ .name = "hits", .human = true, .at = .{ .mob = 20 }, .script = draw ++
        "level fallow 1\n" ++ landed },
    // the charged spin, a turn more a level: its whirl's later turns reap again, each a step higher
    .{ .name = "whirl_1", .human = true, .script = draw ++ "level fallow 1\n" ++ spin },
    .{ .name = "whirl_2", .human = true, .script = draw ++ "level fallow 2\n" ++ spin },
    .{ .name = "whirl_3", .human = true, .script = draw ++ "level fallow 3\n" ++ spin },
    // three stacks, then the mob walks off and the poison drips its hp away
    .{ .name = "poison", .human = true, .at = .{ .mob = 20 }, .script = draw ++
        "level fallow 3\ntap attack\nstep 40\ntap attack\nstep 40\ntap attack\nstep 20\n" ++
        "mob 0 recover 1\nstep 200\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "fallow", &clips);
}
