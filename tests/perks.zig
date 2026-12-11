//! the class perks' sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const wolf = @import("wolf.zig");

// the Hedgecutter chain lands whole on a crab (its bar outlasts three lights): the hedge wall
// rises, the machine snags on it, it withers
const tap = "tap attack\nstep 6\n";
const taps = tap ++ tap ++ tap ++ tap ++ tap ++ tap;
const hedge = "kind 0 crab 250\nrobot 0 recover 40\nlevel hedgecutter 3\n" ++ taps ++ "step 330\n";
// Bridgebreaker (second in the right hand) breaks a braced banger: the long collapse
const collapse = "tap swap\nstep 2\nkind 0 banger\nrobot 0 brace 600\nlevel bridgebreaker 3\n" ++
    "tap heavy\nstep 150\n";
const clips = [_]wolf.Clip{
    .{ .name = "hedge", .human = true, .at = .{ .machine = 16 }, .script = hedge },
    .{ .name = "collapse", .human = true, .at = .{ .machine = 26 }, .script = collapse },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try wolf.write_clips(gpa, io, out, lines, "perks", &clips);
}
