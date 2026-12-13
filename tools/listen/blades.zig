//! the blades' shared sounds as clips for zig build listen: the charge coming full, the parry

const std = @import("std");
const Clip = @import("Clip.zig");

// the dev start holds Hedgecutter: a hold past the full charge, let go into the charged swing
const charge = Clip.times("hold heavy\nstep 70\nrelease\nstep 60\n", 2);
// a crab ahead clamps in, the parry meets it: each of the three rings the game picks from
const parry = "kind 0 crab 250\nmob 0 windup 20 0\nstep 17\ntap parry\nstep 40\n" ++
    "mob 0 recover 60000\nstep 40\n";
const crab = Clip.Place{ .mob = 14 };
const clips = [_]Clip{
    .{ .name = "charge", .human = true, .script = charge },
    .{
        .name = "parry_ting",
        .human = true,
        .at = crab,
        .script = parry,
        .swap = &.{
            .{ .parry_blend, .parry_ting },
            .{ .parry_blend_body, .parry_ting_body },
            .{ .parry_shwing, .parry_ting },
            .{ .parry_shwing_body, .parry_ting_body },
        },
    },
    .{
        .name = "parry_blend",
        .human = true,
        .at = crab,
        .script = parry,
        .swap = &.{
            .{ .parry_ting, .parry_blend },
            .{ .parry_ting_body, .parry_blend_body },
            .{ .parry_shwing, .parry_blend },
            .{ .parry_shwing_body, .parry_blend_body },
        },
    },
    .{
        .name = "parry_shwing",
        .human = true,
        .at = crab,
        .script = parry,
        .swap = &.{
            .{ .parry_ting, .parry_shwing },
            .{ .parry_ting_body, .parry_shwing_body },
            .{ .parry_blend, .parry_shwing },
            .{ .parry_blend_body, .parry_shwing_body },
        },
    },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "blades", &clips);
}
