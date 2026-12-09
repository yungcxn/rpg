//! the scrolls' sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const wolf = @import("wolf.zig");

// the dev start holds the rusty sword; the thunder scroll comes after the six blades, the fire
// scroll (given) after it
const draw = "give fire_scroll\nstep 1\n" ++ wolf.times("tap swap\nstep 2\n", 7);
const draw_thunder = wolf.times("tap swap\nstep 2\n", 6);
const clips = [_]wolf.Clip{
    // two pairs of fireballs on a grazer: the throws, the hits, the catch, its burning crackle
    .{ .name = "fire_twin", .human = true, .at = .{ .machine = 30 }, .script = draw ++
        "tap attack\nstep 30\ntap attack\nstep 200\n" },
    // the attack held to full: embers gather, the ready snap, the throw, the blast, the burning
    .{ .name = "fire_bomb", .human = true, .at = .{ .machine = 40 }, .script = draw ++
        "hold attack\nstep 60\nrelease\nstep 220\n" },
    // the heavy lights the fire circle beside a grazer, it burns on, the heavy puts it out
    .{ .name = "fire_circle", .human = true, .at = .{ .machine = 14 }, .script = draw ++
        "tap heavy\nstep 200\ntap heavy\nstep 60\n" },
    // three forks on a grazer: the bolts, their hits, the charge it carries crackling
    .{ .name = "thunder_forks", .human = true, .at = .{ .machine = 40 }, .script = draw_thunder ++
        "tap attack\nstep 9\ntap attack\nstep 9\ntap attack\nstep 120\n" },
    // the heavy held to full on the grazer 3 tiles off: the mark crackles, ready, the call,
    // the strike
    .{ .name = "thunder_strike", .human = true, .at = .{ .machine = 48 }, .script = draw_thunder ++
        "hold heavy\nstep 60\nrelease\nstep 120\n" },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try wolf.write_clips(gpa, io, out, lines, "scrolls", &clips);
}
