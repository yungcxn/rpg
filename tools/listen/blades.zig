//! the blades' shared sounds as clips for zig build listen: the charge coming full, the parry

const std = @import("std");
const Clip = @import("Clip.zig");

// the dev start holds Hedgecutter: a hold past the full charge, let go into the charged swing
const charge = Clip.times("hold attack\nstep 70\nrelease\nstep 60\n", 2);
// a crab ahead clamps in, the parry meets it: today's ring (a), the bright strike over a
// thud (b, as the game plays it), the low clang over a heavier thud (c)
const parry = "kind 0 crab 250\nmob 0 windup 20 0\nstep 17\ntap parry\nstep 40\n" ++
    "mob 0 recover 60000\nstep 40\n";
const clips = [_]Clip{
    .{ .name = "charge", .human = true, .script = charge },
    .{
        .name = "parry_a",
        .human = true,
        .at = .{ .mob = 14 },
        .script = parry,
        .mute = .initOne(.parry_body),
        .swap = &.{.{ .parry, .parry_old }},
    },
    .{ .name = "parry_b", .human = true, .at = .{ .mob = 14 }, .script = parry },
    .{
        .name = "parry_c",
        .human = true,
        .at = .{ .mob = 14 },
        .script = parry,
        .swap = &.{ .{ .parry, .parry_clang }, .{ .parry_body, .parry_clang_body } },
    },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "blades", &clips);
}
