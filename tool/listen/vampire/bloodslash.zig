//! the vampire's Bloodslash as clips for zig build listen (the review pages' sound panes)

const std = @import("std");
const sim = @import("sim");
const Clip = @import("../Clip.zig");

const set = "form vampire\nweapon bloodslash\nlevel bloodslash 3\nblood 5\n";
const crab: Clip.Place = .{ .mob = 36 };

fn repeated(comptime line: []const u8, comptime count: usize) []const u8 {
    var out: []const u8 = "";
    for (0..count) |_| out = out ++ line;
    return out;
}

const string = repeated("tap attack\nstep 18\n", 3);
const taps = set ++ string ++ "step 40\n";
const storm = set ++ string ++ repeated("tap attack\nstep 8\n", 22) ++ "step 60\n";
const forged = set ++ "hold attack\nstep 90\nrelease\nstep 90\n";
const pressed = set ++ "tap heavy\nstep 110\n";
const held = set ++ "hold heavy\nstep 130\nrelease\nstep 70\n";

const sword: std.EnumSet(sim.recipe.Id) = .initMany(&.{
    .vamp_blade_over, .vamp_blade_thrust, .vamp_blade_cut,
});
const forge: std.EnumSet(sim.recipe.Id) = .initMany(&.{
    .vamp_forge_open, .vamp_forge_grow,  .vamp_forge_full, .vamp_forge_shot,
    .vamp_forge_hit,  .vamp_forge_apart,
});
const whirl: std.EnumSet(sim.recipe.Id) = .initMany(&.{
    .vamp_whirl_open, .vamp_whirl_turn, .vamp_whirl_cut,   .vamp_whirl_gone,
    .vamp_whirl_full, .vamp_whirl_shot, .vamp_whirl_stick,
});

fn clip(
    comptime name: []const u8,
    only: std.EnumSet(sim.recipe.Id),
    script: []const u8,
) Clip {
    return .{
        .name = name,
        .form = .vampire,
        .at = crab,
        .only = only,
        .script = script,
    };
}

pub const clips = [_]Clip{
    clip("sword", sword, taps),
    clip("storm", sword, storm),
    clip("forge", forge, forged),
    clip("whirl", whirl, pressed),
    clip("hold", whirl, held),
};

pub const prefix = "bloodslash";
