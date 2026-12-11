//! Shepherd's Reach's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const wolf = @import("wolf.zig");

// the bag holds no Reach yet: the right hand takes it straight
const draw = "weapon reach\nstep 2\n";
// two jabs and the thrust, the heavy with its hop, the rake's round and its hop
const swings = "tap attack\nstep 12\ntap attack\nstep 12\ntap attack\nstep 50\ntap heavy\n" ++
    "step 60\nhold heavy\nstep 70\nrelease\nstep 80\n";
// a crab that stands for each press: two stabs and the thrust's pierce
const still = "robot 0 recover 60000\n";
const hits = "kind 0 crab 250\n" ++ still ++ "tap attack\nstep 12\n" ++ still ++
    "tap attack\nstep 12\n" ++ still ++ "tap attack\nstep 50\n";
// the heavy rings the crook's bell on the crab, one clip a blade level
fn bell(comptime level: u8) []const u8 {
    return std.fmt.comptimePrint("level reach {d}\n", .{level}) ++ "kind 0 crab 250\n" ++ still ++
        "tap heavy\nstep 70\n";
}
const clips = [_]wolf.Clip{
    .{ .name = "swings", .human = true, .script = draw ++ swings },
    .{ .name = "hits", .human = true, .at = .{ .machine = 22 }, .script = draw ++ hits },
    // the run levels, strides into a grazer and shoulders it aside, let go it thrusts
    .{ .name = "run", .human = true, .at = .{ .machine = 22 }, .script = draw ++
        "kind 0 grazer\nhold attack right\nstep 70\nrelease\nstep 40\n" },
    .{ .name = "bell_1", .human = true, .at = .{ .machine = 22 }, .script = draw ++ bell(1) },
    .{ .name = "bell_2", .human = true, .at = .{ .machine = 22 }, .script = draw ++ bell(2) },
    .{ .name = "bell_3", .human = true, .at = .{ .machine = 22 }, .script = draw ++ bell(3) },
    // the rake round a crab: the crook catches, then the hop back
    .{ .name = "rake", .human = true, .at = .{ .machine = 22 }, .script = draw ++
        "kind 0 crab 250\n" ++ still ++ "hold heavy\nstep 70\nrelease\nstep 80\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try wolf.write_clips(gpa, io, out, lines, "reach", &clips);
}
