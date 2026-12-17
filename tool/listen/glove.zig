//! the glove's sounds for zig build listen: each moment beside the stand ins before, each alone

const std = @import("std");
const Clip = @import("Clip.zig");
const sim = @import("sim");

const still = "mob 0 recover 60000\n";
// the crab's guard and gait would hide the glove
const crab: std.EnumSet(sim.recipe.Id) = .initMany(&.{ .crab_clink, .crab_whirr, .wheel_roll });
const draw = "weapon glove\nstep 2\nkind 0 crab 250\n" ++ still;
// slap, slap back, flick: a full clap stack, pinned two seconds, then the double clap
const combo = "tap attack\nstep 22\n" ++ still ++ "tap attack\nstep 22\n" ++ still ++
    "tap attack\nstep 40\n" ++ still ++ "step 150\n";
// a tapped heavy: the hand lifts and stomps
const stomp = "tap heavy\nstep 70\n";
// the count held to two, let go: two fingers pop, the stomp by the count
const count = "hold heavy\nstep 86\nrelease\nstep 70\n";
// the full count: three fingers, the cut in, the forming cloud, the stomp in the world
const full = "hold heavy\nstep 122\nrelease\nstep 170\n";
// a light, then a heavy, with nobody in reach: the glove wags no
const nobody = "tap attack\nstep 30\ntap heavy\nstep 40\n";

const glove_sounds = blk: {
    @setEvalBranchQuota(100_000);
    var out: []const sim.recipe.Id = &.{};
    for (std.enums.values(sim.recipe.Id)) |sound| {
        if (std.mem.startsWith(u8, @tagName(sound), "glove_")) out = out ++ [_]sim.recipe.Id{sound};
    }
    break :blk out[0..].*;
};

// the stand ins heard before: thunder's rake on the blows, the clank on the stomps, the rest none
const old_swaps = [_][2]sim.recipe.Id{
    .{ .glove_slap, .rake },
    .{ .glove_slap_back, .rake },
    .{ .glove_flick, .rake },
    .{ .glove_clap, .rake },
    .{ .glove_stomp_0, .clank },
    .{ .glove_stomp_1, .clank },
    .{ .glove_stomp_2, .clank },
    .{ .glove_stomp_full, .clank },
};
const old_mute = blk: {
    var out: std.EnumSet(sim.recipe.Id) = .initMany(&glove_sounds);
    for (old_swaps) |swap| out.remove(swap[0]);
    break :blk out;
};

fn clip(comptime name: []const u8, comptime at: f32, comptime script: []const u8) Clip {
    return .{
        .name = name,
        .human = true,
        .at = .{ .mob = at },
        .script = draw ++ script,
        .mute = Clip.not_the_weapon.unionWith(crab),
    };
}

fn old(comptime of: Clip) Clip {
    var out = of;
    out.name = of.name ++ "_old";
    out.swap = &old_swaps;
    out.mute = old_mute.unionWith(of.mute);
    return out;
}

const all = blk: {
    var out: []const Clip = &.{};
    for ([_]Clip{
        clip("combo", 40, combo),
        clip("stomp", 40, stomp),
        clip("count", 40, count),
        clip("full", 40, full),
        clip("nobody", 200, nobody),
    }) |each| out = out ++ [_]Clip{ old(each), each };
    break :blk out[0..].*;
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "glove", &all);
    try Clip.write_solos(gpa, io, out, lines, "glove", &glove_sounds);
    // the stand ins and the plain swing and hit, to measure the glove's sounds beside
    try Clip.write_solos(gpa, io, out, lines, "glove", &.{ .rake, .clank, .swing, .thwack, .claw });
}
