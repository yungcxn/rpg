//! the combo's sounds for zig build listen: chains on a still mob, without and with them

const std = @import("std");
const Clip = @import("Clip.zig");
const sim = @import("sim");

const still = "mob 0 recover 60000\n";
const draw = "weapon hedgecutter\nstep 2\n" ++ still;
const blow = "tap attack\nstep 16\n" ++ still;
// the sword's three, the chain ends short of the cadence
const three = Clip.times(blow, 3) ++ "step 90\n";
// two sword chains back to back inside the window: the climb to the top, the cadence
const long = Clip.times(blow, 3) ++ "step 20\n" ++ Clip.times(blow, 3) ++ "step 120\n";

const combo_sounds = [_]sim.recipe.Id{ .combo_step, .combo_end };
// the plain hit they ride on, to measure them beside
const solos = combo_sounds ++ [_]sim.recipe.Id{.thwack};

fn clip(comptime name: []const u8, comptime script: []const u8, comptime heard: bool) Clip {
    const muted: std.EnumSet(sim.recipe.Id) = if (heard) .empty else .initMany(&combo_sounds);
    return .{
        .name = name ++ if (heard) "" else "_none",
        .human = true,
        .at = .{ .mob = 30 },
        .script = draw ++ script,
        .mute = Clip.not_the_weapon.unionWith(muted),
    };
}

const all = [_]Clip{
    clip("three", three, false), clip("three", three, true),
    clip("long", long, false),   clip("long", long, true),
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "combo", &all);
    try Clip.write_solos(gpa, io, out, lines, "combo", &solos);
}
