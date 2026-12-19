//! the werewolf's moments as clips for zig build listen

const std = @import("std");
const sim = @import("sim");
const Clip = @import("Clip.zig");

fn walk(comptime leg: u32) []const u8 {
    const way = std.fmt.comptimePrint("step {d}\nrelease\n", .{leg});
    return Clip.times("hold right\n" ++ way ++ "hold left\n" ++ way, 150 / leg);
}
const walk_legs = walk(50);
const clips = [_]Clip{
    .{ .name = "walk_grass", .script = walk_legs },
    .{ .name = "walk_path", .at = .{ .ground = .path }, .script = walk_legs },
    .{ .name = "walk_sand", .at = .{ .ground = .sand }, .script = walk_legs },
    .{ .name = "walk_wood", .at = .{ .ground = .wood }, .script = walk(25) },
    .{ .name = "walk_wet", .at = .{ .ground = .wet }, .script = walk_legs },
    .{ .name = "wade", .at = .{ .ground = .shallow }, .script = walk_legs },
    .{ .name = "turns", .script = Clip.times("hold right\nstep 30\nrelease\nhold up\nstep 30\n" ++
        "release\nhold left\nstep 30\nrelease\nhold down\nstep 30\nrelease\n", 2) ++ "step 60" },
    .{ .name = "run_stop", .script = "hold right run\nstep 200\nrelease\nstep 240" },
    .{ .name = "dash", .at = .{ .ground = .path }, .script = "hold right\n" ++
        Clip.times("tap roll\nstep 45\n", 3) ++ "release\nstep 30" },
    .{ .name = "claws", .script = "tap up\nstep 1\ntap attack\nstep 10\ntap attack\nstep 10\n" ++
        "tap attack\nstep 50\nhold right run\nstep 40\ntap attack\nstep 40\nrelease\n" ++
        "hold left\ntap roll\nstep 24\ntap attack\nstep 40\nrelease\nstep 20" },
    .{ .name = "pounce", .script = "tap heavy\nstep 60\ntap heavy\nstep 70" },
    .{ .name = "charge", .script = "hold attack\nstep 100\nrelease\nstep 70" },
    .{ .name = "hit_rock", .at = .{ .thing = .rock }, .script = three_swipes },
    .{ .name = "hit_dummy", .at = .dummy, .script = three_swipes },
    .{ .name = "hit_bush", .at = .{ .thing = .bush }, .script = "tap attack\nstep 50" },
    .{ .name = "hurt", .at = .hazard, .health = 40, .script = into_thorns },
    .{ .name = "tired", .stamina = 0, .script = three_swipes },
    .{ .name = "idle", .script = "step 600" },
    .{ .name = "howl_night", .hour = 23, .answered = true, .script = "tap heavy\nstep 280" },
    .{ .name = "forced_back", .gauge = sim.health.parts(20), .script = "step 90" },
    .{ .name = "cyborg_dash", .form = .cyborg, .at = .{ .ground = .path }, .script = dashes },
    .{ .name = "human_dash", .human = true, .at = .{ .ground = .path }, .script = dashes },
    .{ .name = "human_walk_grass", .human = true, .script = walk_legs },
    .{ .name = "human_walk_path", .human = true, .at = .{ .ground = .path }, .script = walk_legs },
    .{ .name = "human_swings", .human = true, .script = three_swipes },
    .{ .name = "human_hurt", .human = true, .at = .hazard, .health = 40, .script = into_thorns },
};

const into_thorns = "hold right\nstep 150";
const dashes = "hold right\n" ++ Clip.times("tap roll\nstep 45\n", 3) ++ "release\nstep 30";
const three_swipes = Clip.times("tap attack\nstep 30\n", 3);

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "wolf", &clips);
    try Clip.write_solos(gpa, io, out, lines, "wolf", &solos);
}

const solos = [_]sim.recipe.Id{
    .wolf_roar,       .wolf_growl,      .swing_glowy,     .bolt,            .thwack,
    .cyborg_charge,   .cyborg_cannon_1, .cyborg_cannon_2, .cyborg_cannon_3, .cyborg_cannon_4,
    .cyborg_cannon_5, .cyborg_punch_1,  .cyborg_punch_2,  .cyborg_punch_3,  .cyborg_punch_4,
    .cyborg_punch_5,  .cyborg_saber_1,  .cyborg_saber_2,  .cyborg_saber_3,
};
