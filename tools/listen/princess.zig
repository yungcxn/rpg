//! the princess's startle and step back as clips for zig build listen (the review page's panes)

const std = @import("std");
const sim = @import("sim");
const Clip = @import("Clip.zig");

const visit = "hold left\nstep 24\nrelease\nstep 60\nhold right\nstep 30\nrelease\nstep 50";
const hers: std.EnumSet(sim.recipes.Id) = .initMany(&.{
    .princess_gasp, .princess_swish, .princess_step,
});
const clips = [_]Clip{
    .{ .name = "leopard", .form = .leopard, .at = .princess, .script = visit },
    .{ .name = "wolf_silent", .at = .princess, .script = visit, .mute = hers },
    .{ .name = "wolf", .at = .princess, .script = visit },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "princess", &clips);
}
