//! the blade levels' layers as clips for zig build listen: each class's fight at levels 1 2 3

const std = @import("std");
const Clip = @import("Clip.zig");
const sim = @import("sim");

const still = "mob 0 recover 60000\n";
// three lights and a heavy on a crab that stands back up before each press
const fight = "kind 0 crab 250\n" ++ still ++ "tap attack\nstep 14\n" ++ still ++
    "tap attack\nstep 14\n" ++ still ++ "tap attack\nstep 40\n" ++ still ++ "tap heavy\nstep 70\n";

const Class = struct { weapon: []const u8, mob: f32 };
const classes = [_]Class{
    .{ .weapon = "hedgecutter", .mob = 14 },
    .{ .weapon = "bridgebreaker", .mob = 18 },
    .{ .weapon = "moon", .mob = 24 },
    .{ .weapon = "fallow", .mob = 20 },
    .{ .weapon = "dreck", .mob = 14 },
    .{ .weapon = "shears", .mob = 22 },
    .{ .weapon = "boulderhead", .mob = 22 },
    .{ .weapon = "wellchain", .mob = 26 },
    .{ .weapon = "glowy", .mob = 16 },
    .{ .weapon = "reach", .mob = 22 },
};

// every level layer, muted for the clips of the class before its layers
const layers: std.EnumSet(sim.recipe.Id) = blk: {
    var set: std.EnumSet(sim.recipe.Id) = .empty;
    for (std.enums.values(sim.fight_combat.Weapon)) |weapon| {
        for (sim.fight_class.files.get(weapon).sounds.levels) |layer| {
            if (layer.swing) |id| set.insert(id);
            if (layer.hit) |id| set.insert(id);
        }
    }
    break :blk set;
};

fn of(comptime class: Class, comptime level: u8, comptime before: bool) Clip {
    const script = "weapon " ++ class.weapon ++ "\nstep 2\n" ++
        std.fmt.comptimePrint("level {s} {d}\n", .{ class.weapon, level }) ++ fight;
    const name = std.fmt.comptimePrint("{s}_{d}{s}", .{
        class.weapon,
        level,
        if (before) "_before" else "",
    });
    return .{
        .name = name,
        .human = true,
        .at = .{ .mob = class.mob },
        .script = script,
        .mute = if (before) layers else .empty,
    };
}

pub const clips = blk: {
    @setEvalBranchQuota(100_000);
    var out: [classes.len * 4]Clip = undefined;
    for (classes, 0..) |class, i| {
        out[i * 4] = of(class, 1, true);
        for (1..4) |level| out[i * 4 + level] = of(class, level, false);
    }
    break :blk out;
};

pub const prefix = "level";
