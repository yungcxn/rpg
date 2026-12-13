//! Glowy's boomerang throw as clips for zig build listen (the review page's sound panes)
// the _old clips hear the sounds it had before saber-look in their place

const std = @import("std");
const Clip = @import("Clip.zig");
const sim = @import("sim");

const draw = "weapon glowy\nstep 2\n";
// the full charge let go: out, the rest, home and the plain catch
const throw = "hold heavy\nstep 60\nrelease\nstep 70\n";
// a light while it flies out calls it home at once
const recall = "hold heavy\nstep 60\nrelease\nstep 8\ntap attack\nstep 50\n";
// a light 4 ticks before it reaches the hand (it is caught 36 ticks after the release): the cut
const catch_cut = "hold heavy\nstep 60\nrelease\nstep 31\ntap attack\nstep 50\n";

const old_swaps = [_][2]sim.recipes.Id{
    .{ .glowy_throw, .swing_glowy },
    .{ .glowy_stick, .sizzle_hit },
    .{ .glowy_recall, .glowy_flick },
    .{ .glowy_catch, .clink },
    .{ .glowy_catch_cut, .clink },
};
const old_mute: std.EnumSet(sim.recipes.Id) = .initOne(.glowy_spin);

fn pair(comptime name: []const u8, comptime at: Clip.Place, comptime script: []const u8) [2]Clip {
    return .{
        .{ .name = name, .human = true, .at = at, .script = draw ++ script },
        .{
            .name = name ++ "_old",
            .human = true,
            .at = at,
            .script = draw ++ script,
            .swap = &old_swaps,
            .mute = old_mute,
        },
    };
}

const clips = pair("throw", .{ .ground = .sand }, throw) ++
    pair("stick", .{ .mob = 40 }, throw) ++
    pair("recall", .{ .ground = .sand }, recall) ++
    pair("catch_cut", .{ .ground = .sand }, catch_cut);

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "glowy", &clips);
}
