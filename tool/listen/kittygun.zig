//! Kittygun's sounds for zig build listen: shots, pounce, purr a level, the old ones, each alone

const std = @import("std");
const Clip = @import("Clip.zig");
const sim = @import("sim");

const still = "mob 0 recover 60000\n";
// the crab's guard and gait: its clinks hid the rounds
const crab: std.EnumSet(sim.recipe.Id) = .initMany(&.{ .crab_clink, .crab_whirr, .wheel_roll });
const target = "kind 0 crab 250\n" ++ still;
// the combo of bursts, full auto, the blast and the recoil hop
const shots = "tap attack\nstep 24\n" ++ still ++ "tap attack\nstep 24\n" ++ still ++
    "tap attack\nstep 60\n" ++ still ++ "hold attack\nstep 90\nrelease\nstep 40\n" ++ still ++
    "tap heavy\nstep 28\ntap heavy\nstep 60\n";
// the charge held, the cat let go: the leap, three rakes and home in the arms
const pounce = "hold heavy\nstep 100\nrelease\nstep 140\n";
// idle with the cat in the arms long enough for a few purrs
const purr = "step 420\n";

// what was heard before: the cannon's swing, the clank, no reports and no cat
const old_swaps = [_][2]sim.recipe.Id{
    .{ .kitty_raise, .cyborg_cannon_1 },
    .{ .kitty_rake, .clank },
    .{ .kitty_round_hit, .clank },
    .{ .kitty_pellet_hit, .clank },
    .{ .kitty_slug_hit, .clank },
};
const old_mute: std.EnumSet(sim.recipe.Id) = .initMany(&(.{
    .kitty_bullet, .kitty_blast, .kitty_slug,
} ++ calls));

const calls = blk: {
    var out: [15]sim.recipe.Id = undefined;
    for (sim.fight_class.files.get(.kittygun).calls, 0..) |cat, level| {
        for (std.meta.fieldNames(@TypeOf(cat)), 0..) |name, i| {
            out[i * 3 + level] = @field(cat, name);
        }
    }
    break :blk out;
};

fn clip(comptime name: []const u8, comptime level: u8, comptime script: []const u8) Clip {
    const draw = std.fmt.comptimePrint("weapon kittygun\nstep 2\nlevel kittygun {d}\n", .{level});
    return .{
        .name = std.fmt.comptimePrint("{s}_{d}", .{ name, level }),
        .human = true,
        .at = .{ .mob = 40 },
        .script = draw ++ target ++ script,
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
    var out: []const Clip = &.{ old(clip("shots", 1, shots)), old(clip("pounce", 1, pounce)) };
    for (1..4) |level| out = out ++ [_]Clip{
        clip("shots", level, shots),
        clip("pounce", level, pounce),
        clip("purr", level, purr),
    };
    break :blk out[0..].*;
};

const solos = [_]sim.recipe.Id{
    .kitty_raise,      .kitty_bullet,   .kitty_blast, .kitty_slug, .kitty_round_hit,
    .kitty_pellet_hit, .kitty_slug_hit, .kitty_rake,
} ++ calls;

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "kittygun", &all);
    try Clip.write_solos(gpa, io, out, lines, "kittygun", &solos);
}
