//! the cyborg at one still foe for zig build listen: each arm alone, his rockets, his change

const std = @import("std");
const sim = @import("sim");
const Clip = @import("Clip.zig");

const Arm = struct { name: []const u8, light: []const u8 = taps, heavy: []const u8 = held };
const arms = [_]Arm{
    .{ .name = "staff" },
    .{ .name = "pipe" },
    .{ .name = "fangs" },
    .{ .name = "fork" },
    .{ .name = "iron" },
    .{ .name = "wheel", .light = "tap attack\nstep 50\ntap attack\nstep 90\n" },
    .{ .name = "umbrella", .heavy = shield },
    .{ .name = "thrower", .light = "tap attack\nstep 26\n" ++ taps, .heavy = tower },
    .{ .name = "buster", .light = loads, .heavy = beat },
    .{ .name = "drill", .light = thrusts, .heavy = held },
    .{ .name = "saber", .light = cuts, .heavy = heavies },
};
const taps = Clip.times("tap attack\nstep 28\n", 5);
// three shots kept, then let go
const shield = "shoot bullet 60 0\nstep 1\nshoot bullet 60 0\nstep 1\nshoot bullet 60 0\n" ++
    "hold heavy\nstep 40\nrelease heavy\nstep 100\n";
// the one before him on the palm, felled as it leans ahead
const tower = "spawn crab 511 589 1\nmob 1 recover 60000\nstep 2\n" ++
    "hold heavy\nstep 90\nrelease heavy\nstep 90\n";
// two taps, the first stage, then all his level has at a new foe: struck he loses the load
const loads = Clip.times("tap attack\nstep 28\n", 2) ++
    "hold attack\nstep 40\nrelease attack\nstep 50\n" ++ foe ++
    "hold attack\nstep 146\nrelease attack\nstep 80\n";
// both jaws of the second level struck as they touch, the sphere's rings and burst after it
const beat = "tap heavy\nstep 48\ntap heavy\nstep 33\ntap heavy\nstep 130\n";
// the chain, then the bit held in; each time he flew past he turns to the new foe again
const thrusts = turned ++ Clip.times("tap attack\nstep 28\n", 3) ++ "step 40\n" ++ foe ++
    turned ++ "hold attack\nstep 70\nrelease attack\nstep 60\n";
const turned = "tap right\nstep 4\n";
// the chain, then the saw in a new foe, torn free: his blade is short, he goes up to it
const cuts = nearer ++ Clip.times("tap attack\nstep 34\n", 3) ++ "step 40\n" ++ foe ++ nearer ++
    "hold attack\nstep 90\nrelease attack\nstep 60\n";
// the cleave held full, then the rise after the light chain, held full too
const heavies = nearer ++ "hold heavy\nstep 80\nrelease heavy\nstep 90\n" ++ foe ++ nearer ++
    Clip.times("tap attack\nstep 34\n", 3) ++ "hold heavy\nstep 80\nrelease heavy\nstep 160\n";
const nearer = "hold right\nstep 11\nrelease right\nstep 4\n";
const held = "hold heavy\nstep 80\nrelease heavy\nstep 60\n";
// a foe two tiles ahead on open grass, a new one each round
const foe = "tp 510 589\nspawn crab 512 589 0\nmob 0 recover 60000\nstep 2\n";

const clips = blk: {
    @setEvalBranchQuota(10_000);
    var out: [arms.len * 2]Clip = undefined;
    for (arms, 0..) |arm, i| {
        const start = "form cyborg\nweapon " ++ arm.name ++ "\nlevel " ++ arm.name ++ " 2\n" ++
            "tp 510 589\nstep 30\ntap right\nstep 10\n";
        for ([_][2][]const u8{ .{ "light", arm.light }, .{ "heavy", arm.heavy } }, 0..) |key, k| {
            out[2 * i + k] = .{
                .name = arm.name ++ "_" ++ key[0],
                .form = .cyborg,
                .mute = Clip.not_the_weapon.unionWith(rockets),
                .script = start ++ Clip.times(foe ++ key[1], 3),
            };
        }
    }
    break :blk out;
};

// they feed on the blows of any arm: heard alone, the blows alone, both
const rockets = blk: {
    @setEvalBranchQuota(200_000);
    var set: std.EnumSet(sim.recipe.Id) = .empty;
    for (std.enums.values(sim.recipe.Id)) |sound| {
        if (std.mem.startsWith(u8, @tagName(sound), "cyborg_rockets_")) set.insert(sound);
    }
    break :blk set;
};
const crowd = foe ++ "spawn crab 515 591 1\nmob 1 recover 60000\n" ++
    "spawn crab 517 588 2\nmob 2 recover 60000\nstep 2\n";
const volleys = blk: {
    var out: [3 * 3]Clip = undefined;
    for (0..3) |i| {
        const level: [1]u8 = .{'1' + i};
        const start = "form cyborg\nweapon staff\nlevel staff " ++ level ++ "\n" ++
            "tp 510 589\nstep 30\ntap right\nstep 10\n";
        const script = start ++ Clip.times(crowd ++ taps ++ taps, 3);
        const parts = .{ "alone", "blows", "both" };
        for (parts, 0..) |part, k| out[3 * i + k] = .{
            .name = "rockets_" ++ level ++ "_" ++ part,
            .form = .cyborg,
            .mute = if (k == 1) Clip.not_the_weapon.unionWith(rockets) else Clip.not_the_weapon,
            .only = if (k == 0) rockets else null,
            .script = script,
        };
    }
    break :blk out;
};

const changes = [_]Clip{
    .{ .name = "change_in", .human = true, .script = "fresh\ngive plated_ring 1\nstep 30\n" ++
        "tap morph\nstep 110" },
    .{ .name = "change_back", .form = .cyborg, .script = "step 30\ntap morph\nstep 90" },
};

// the wall of light in the wood: a man leans on it, the cyborg goes through
const at_wall = "step 90\nhold up\nstep 128\n";
const wall = [_]Clip{
    .{ .name = "wall_holds", .human = true, .script = "tp 846 645\n" ++ at_wall },
    .{ .name = "wall_lets", .form = .cyborg, .script = "weapon punch\ntp 846 646\n" ++ at_wall },
};

pub fn write(gpa: std.mem.Allocator, io: std.Io, out: std.Io.Dir, lines: *std.Io.Writer) !void {
    try Clip.write_clips(gpa, io, out, lines, "cyborg", &clips ++ volleys ++ changes ++ wall);
}
