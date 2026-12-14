//! Shepherd's Reach's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const Clip = @import("Clip.zig");
const sim = @import("sim");

// the bag holds no Reach yet: the right hand takes it straight
const draw = "weapon reach\nstep 2\n";
// two jabs and the thrust, the heavy with its hop, the rake's round and its hop
const swings = "tap attack\nstep 12\ntap attack\nstep 12\ntap attack\nstep 50\ntap heavy\n" ++
    "step 60\nhold heavy\nstep 70\nrelease\nstep 150\n";
// a crab that stands for each press: two stabs and the thrust's pierce
const still = "mob 0 recover 60000\n";
const hits = "kind 0 crab 250\n" ++ still ++ "tap attack\nstep 12\n" ++ still ++
    "tap attack\nstep 12\n" ++ still ++ "tap attack\nstep 50\n";
// the heavy rings the crook's bell on the crab, one clip a blade level
fn bell(comptime level: u8) []const u8 {
    return std.fmt.comptimePrint("level reach {d}\n", .{level}) ++ "kind 0 crab 250\n" ++ still ++
        "tap heavy\nstep 70\n";
}
// two jabs, the thrust and the heavy on the crab at a blade level: the smaller bells under the
// jabs and the thrust, the heavies' own after; _old mutes the smaller bells (as before
// 2026-12-14)
fn fight(comptime level: u8) []const u8 {
    return std.fmt.comptimePrint("level reach {d}\n", .{level}) ++ hits ++ still ++
        "tap heavy\nstep 70\n";
}
const small_bells: std.EnumSet(sim.recipes.Id) = .initMany(&.{
    .reach_tap_1, .reach_tap_2, .reach_tap_3, .reach_ring_1, .reach_ring_2, .reach_ring_3,
});
fn fights(comptime level: u8) [2]Clip {
    const name = std.fmt.comptimePrint("fight_{d}", .{level});
    const at: Clip.Place = .{ .mob = 22 };
    return .{
        .{ .name = name, .human = true, .at = at, .script = draw ++ fight(level) },
        .{
            .name = name ++ "_old",
            .human = true,
            .at = at,
            .script = draw ++ fight(level),
            .mute = small_bells,
        },
    };
}
const clips = fights(1) ++ fights(2) ++ fights(3) ++ [_]Clip{
    .{ .name = "swings", .human = true, .script = draw ++ swings },
    .{ .name = "hits", .human = true, .at = .{ .mob = 22 }, .script = draw ++ hits },
    // the run levels, strides into a grazer and shoulders it aside, let go it thrusts
    .{ .name = "run", .human = true, .at = .{ .mob = 22 }, .script = draw ++
        "kind 0 grazer\nhold attack right\nstep 70\nrelease\nstep 40\n" },
    .{ .name = "bell_1", .human = true, .at = .{ .mob = 22 }, .script = draw ++ bell(1) },
    .{ .name = "bell_2", .human = true, .at = .{ .mob = 22 }, .script = draw ++ bell(2) },
    .{ .name = "bell_3", .human = true, .at = .{ .mob = 22 }, .script = draw ++ bell(3) },
    // the rake round a crab: the crook catches, then the hop back
    .{ .name = "rake", .human = true, .at = .{ .mob = 22 }, .script = draw ++
        "kind 0 crab 250\n" ++ still ++ "hold heavy\nstep 70\nrelease\nstep 150\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "reach", &clips);
}
