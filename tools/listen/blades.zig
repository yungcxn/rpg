//! the blades' shared sounds as clips for zig build listen: the charge coming full, the parry

const std = @import("std");
const Clip = @import("Clip.zig");

// the dev start holds Hedgecutter: a hold past the full charge, let go into the charged swing
const charge = Clip.times("hold heavy\nstep 70\nrelease\nstep 60\n", 2);
// a crab ahead clamps in, the parry meets it: the bright ching (b, as the game plays it),
// then round 2's ting, shwing and pop
const parry = "kind 0 crab 250\nmob 0 windup 20 0\nstep 17\ntap parry\nstep 40\n" ++
    "mob 0 recover 60000\nstep 40\n";
const crab = Clip.Place{ .mob = 14 };
const clips = [_]Clip{
    .{ .name = "charge", .human = true, .script = charge },
    .{ .name = "parry_b", .human = true, .at = crab, .script = parry },
    .{
        .name = "parry_ting",
        .human = true,
        .at = crab,
        .script = parry,
        .swap = &.{ .{ .parry, .parry_ting }, .{ .parry_body, .parry_ting_body } },
    },
    .{
        .name = "parry_shwing",
        .human = true,
        .at = crab,
        .script = parry,
        .swap = &.{ .{ .parry, .parry_shwing }, .{ .parry_body, .parry_shwing_body } },
    },
    .{
        .name = "parry_pop",
        .human = true,
        .at = crab,
        .script = parry,
        .swap = &.{ .{ .parry, .parry_pop }, .{ .parry_body, .parry_pop_body } },
    },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "blades", &clips);
}
