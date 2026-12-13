//! the blades' shared sounds as clips for zig build listen: the charge coming full

const std = @import("std");
const Clip = @import("Clip.zig");

// the dev start holds Hedgecutter: a hold past the full charge, let go into the charged swing
const charge = Clip.times("hold attack\nstep 70\nrelease\nstep 60\n", 2);
const clips = [_]Clip{.{ .name = "charge", .human = true, .script = charge }};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "blades", &clips);
}
