//! the moon sword's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const wolf = @import("wolf.zig");

// the dev start holds the rusty sword; the moon sword is the fourth in the right hand's cycle
const draw = "tap swap\nstep 2\ntap swap\nstep 2\ntap swap\nstep 2\n";
const chain = "tap attack\nstep 30\ntap attack\nstep 40\ntap heavy\nstep 50\ntap heavy\nstep 80\n";
const clips = [_]wolf.Clip{
    .{ .name = "swings", .human = true, .script = draw ++ "level moon 2\n" ++ chain },
    .{ .name = "hits", .human = true, .at = .{ .machine = 24 }, .script = draw ++
        "level moon 2\ntap attack\nstep 80\ntap attack\nstep 80\ntap heavy\nstep 100\n" },
    .{ .name = "crescent", .human = true, .at = .{ .machine = 90 }, .script = draw ++
        "level moon 3\ntap heavy\nstep 140\ntap heavy\nstep 140\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try wolf.write_clips(gpa, io, out, lines, "moon", &clips);
}
