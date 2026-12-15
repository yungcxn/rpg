//! the blade levels' layers for zig build listen: each class's fight at levels 1 2 3, and alone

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
    return with(class, level, if (before) "_before" else "", if (before) layers else .empty, &.{});
}

fn with(
    comptime class: Class,
    comptime level: u8,
    comptime tag: []const u8,
    comptime mute: std.EnumSet(sim.recipe.Id),
    comptime swap: []const [2]sim.recipe.Id,
) Clip {
    const script = "weapon " ++ class.weapon ++ "\nstep 2\n" ++
        std.fmt.comptimePrint("level {s} {d}\n", .{ class.weapon, level }) ++ fight;
    const name = std.fmt.comptimePrint("{s}_{d}{s}", .{ class.weapon, level, tag });
    return .{
        .name = name,
        .human = true,
        .at = .{ .mob = class.mob },
        .script = script,
        .mute = mute.unionWith(Clip.not_the_weapon),
        .swap = swap,
    };
}

const all = blk: {
    @setEvalBranchQuota(100_000);
    var out: [classes.len * 4]Clip = undefined;
    for (classes, 0..) |class, i| {
        out[i * 4] = of(class, 1, true);
        for (1..4) |level| out[i * 4 + level] = of(class, level, false);
    }
    break :blk out;
};

// round 3 options (2026-12-15): Glowy's level layers a b c, Reach's level 3 bell a b c
const glowy = classes[8];
const reach = classes[9];
fn glowy_option(comptime option: []const u8, comptime level: u8) Clip {
    const level_name = std.fmt.comptimePrint("{d}", .{level});
    const named = "glowy_" ++ option ++ "_";
    const Id = sim.recipe.Id;
    const swing = @field(Id, named ++ "swing_" ++ level_name);
    const hit = @field(Id, named ++ "hit_" ++ level_name);
    const swaps = [_][2]Id{
        .{ @field(Id, "glowy_fire_swing_" ++ level_name), swing },
        .{ @field(Id, "glowy_gleam_" ++ level_name), hit },
    };
    return with(glowy, level, "_" ++ option, .empty, &swaps);
}
fn reach_option(comptime option: []const u8) Clip {
    const swaps = [_][2]sim.recipe.Id{
        .{ .reach_dong, @field(sim.recipe.Id, "reach_dong_" ++ option) },
    };
    return with(reach, 3, "_" ++ option, .empty, &swaps);
}
const options = blk: {
    @setEvalBranchQuota(100_000);
    var out: []const Clip = &.{};
    for ([_][]const u8{ "a", "b", "c" }) |option| {
        out = out ++
            [_]Clip{ glowy_option(option, 2), glowy_option(option, 3), reach_option(option) };
    }
    break :blk out[0..].*;
};

const solos = [_]sim.recipe.Id{
    .swing_glowy,     .sizzle_hit,         .reach_jab,       .reach_ding,      .reach_dang,
    .reach_dong,      .reach_dong_a,       .reach_dong_b,    .reach_dong_c,    .glowy_a_swing_2,
    .glowy_a_swing_3, .glowy_a_hit_2,      .glowy_a_hit_3,   .glowy_b_swing_2, .glowy_b_swing_3,
    .glowy_b_hit_2,   .glowy_b_hit_3,      .glowy_c_swing_2, .glowy_c_swing_3, .glowy_c_hit_2,
    .glowy_c_hit_3,   .glowy_fire_swing_3,
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "level", &(all ++ options));
    try Clip.write_solos(gpa, io, out, lines, "level", &solos);
}
