//! the combo's sounds for zig build listen: chains on a still mob, without and in each timbre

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

const Timbre = struct { name: []const u8, step: sim.recipe.Id, end: sim.recipe.Id };
const timbres = [_]Timbre{
    .{ .name = "bell", .step = .combo_step, .end = .combo_end },
    .{ .name = "blip", .step = .combo_step_blip, .end = .combo_end_blip },
    .{ .name = "ratchet", .step = .combo_step_ratchet, .end = .combo_end_ratchet },
};
const combo_sounds: std.EnumSet(sim.recipe.Id) = .initMany(&.{ .combo_step, .combo_end });

fn clip(comptime name: []const u8, comptime script: []const u8, comptime timbre: ?Timbre) Clip {
    const each = timbre orelse return .{
        .name = name ++ "_none",
        .human = true,
        .at = .{ .mob = 30 },
        .script = draw ++ script,
        .mute = Clip.not_the_weapon.unionWith(combo_sounds),
    };
    return .{
        .name = name ++ "_" ++ each.name,
        .human = true,
        .at = .{ .mob = 30 },
        .script = draw ++ script,
        .mute = Clip.not_the_weapon,
        .swap = &.{ .{ .combo_step, each.step }, .{ .combo_end, each.end } },
    };
}

const all = blk: {
    var out: []const Clip = &.{};
    for (.{ .{ "three", three }, .{ "long", long } }) |moment| {
        out = out ++ [_]Clip{clip(moment[0], moment[1], null)};
        for (timbres) |timbre| out = out ++ [_]Clip{clip(moment[0], moment[1], timbre)};
    }
    break :blk out[0..].*;
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "combo", &all);
    try Clip.write_solos(gpa, io, out, lines, "combo", &.{
        .combo_step,         .combo_end,         .combo_step_blip, .combo_end_blip,
        .combo_step_ratchet, .combo_end_ratchet, .thwack,
    });
}
