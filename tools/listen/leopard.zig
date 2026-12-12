//! the leopard's moves as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const Clip = @import("Clip.zig");

const walk_legs = Clip.times("hold right\nstep 60\nrelease\nhold left\nstep 60\nrelease\n", 2);
const clips = [_]Clip{
    .{ .name = "idle", .form = .leopard, .script = "step 240" },
    .{ .name = "walk_grass", .form = .leopard, .script = walk_legs },
    .{ .name = "walk_wood", .form = .leopard, .at = .{ .ground = .wood }, .script = walk_legs },
    .{ .name = "roll", .form = .leopard, .script = "hold right\n" ++
        "tap roll\nstep 13\nhold down\nstep 40\nrelease\nhold left\n" ++
        "tap roll\nstep 50\nrelease\nstep 20" },
    .{
        .name = "jab",
        .form = .leopard,
        .script = Clip.times("tap attack\nstep 30\n", 2) ++ "step 30",
    },
    .{ .name = "kick", .form = .leopard, .script = Clip.times("tap attack\nstep 12\n", 3) ++
        "step 40\ntap heavy\nstep 60" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "leopard", &clips);
}
