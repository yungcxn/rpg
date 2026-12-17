//! Dreck's sounds as clips for zig build listen (the review page's sound panes)

const std = @import("std");
const Clip = @import("Clip.zig");

const draw = "weapon dreck\nstep 2\n";
// three shivs, the backhand rip held into the flurry; the twist, then the smear
const chain = "tap attack\nstep 11\ntap attack\nstep 11\ntap attack\nstep 11\nhold attack\n" ++
    "step 60\nrelease\nstep 40\ntap heavy\nstep 26\ntap heavy\nstep 70\n";
// on a mob: it stands back up before each press, or an opened mob turns the next light into the
// riposte and the chain never gets to the rip
const still = "mob 0 recover 60000\n";
const landed = "tap attack\nstep 11\n" ++ still ++ "tap attack\nstep 11\n" ++ still ++
    "tap attack\nstep 11\n" ++ still ++ "hold attack\nstep 60\nrelease\nstep 40\n" ++ still ++
    "tap heavy\nstep 26\ntap heavy\nstep 70\n";
// round 2 on the crab of the review shots (its own poise: the robot's broke on the clinch)
const crab = draw ++ "kind 0 crab 250\nmob 0 recover 60000\n";
const plunge = crab ++ "level dreck 3\nhold heavy\nstep 50\nrelease\nstep 80\n";
pub const clips = [_]Clip{
    .{ .name = "swings", .human = true, .script = draw ++ "level dreck 1\n" ++ chain },
    .{ .name = "hits", .human = true, .at = .{ .mob = 14 }, .script = draw ++
        "level dreck 1\n" ++ landed },
    // the twist and rip fill three stacks, then the mob's three lunges misfire
    .{ .name = "gunk", .human = true, .at = .{ .mob = 14 }, .script = draw ++
        "level dreck 3\ntap heavy\nstep 24\ntap heavy\nstep 50\n" ++
        "mob 0 windup 8\nstep 60\nmob 0 windup 8\nstep 60\nmob 0 windup 8\nstep 70\n" },
    // the plunge charged and let go into the crab: the screech as it lands and stuns
    .{ .name = "plunge", .human = true, .at = .{ .mob = 14 }, .script = plunge },
    // the screech options b and c heard in its place (page dreck-stun-screech)
    .{
        .name = "plunge_b",
        .human = true,
        .at = .{ .mob = 14 },
        .script = plunge,
        .swap = &.{.{ .dreck_screech, .dreck_screech_b }},
    },
    .{
        .name = "plunge_c",
        .human = true,
        .at = .{ .mob = 14 },
        .script = plunge,
        .swap = &.{.{ .dreck_screech, .dreck_screech_c }},
    },
    // a stab, the clinch's grab (the stick held forward), two shivs into the pinned mob
    .{ .name = "clinch", .human = true, .at = .{ .mob = 24 }, .script = crab ++
        "tap attack\nstep 9\nhold right\ntap heavy\nstep 5\nrelease\nstep 30\n" ++
        "tap attack\nstep 11\ntap attack\nstep 40\n" },
    // a stab, the hamstring stepping away, then the mob's wind up at half pace
    .{ .name = "hamstring", .human = true, .at = .{ .mob = 14 }, .script = crab ++
        "tap attack\nstep 9\nhold left\ntap attack\nstep 5\nrelease\nstep 30\n" ++
        "mob 0 windup 30\nstep 90\n" },
    // the out of the roll rise, the sprint's run in, the riposte's shove and stab
    .{ .name = "rise", .human = true, .at = .{ .mob = 70 }, .script = crab ++
        "tap roll\nstep 20\ntap attack\nstep 50\n" },
    .{ .name = "run", .human = true, .at = .{ .mob = 90 }, .script = crab ++
        "hold right run\nstep 26\ntap attack\nstep 1\nrelease\nstep 50\n" },
    .{ .name = "riposte", .human = true, .at = .{ .mob = 14 }, .script = crab ++
        "mob 0 open 60\ntap attack\nstep 60\n" },
};

pub const prefix = "dreck";
