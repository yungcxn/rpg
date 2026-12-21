//! the vampire's moves as clips for zig build listen (the review pages' sound panes)

const sim = @import("sim");
const Clip = @import("Clip.zig");

// the rake chain twice on a still crab, only the rake heard
const rakes = Clip.times("tap attack\nstep 10\ntap attack\nstep 10\ntap attack\nstep 50\n", 2);
const crab: Clip.Place = .{ .mob = 12 };

// the bite twice on a still crab: coil, leap, cling, kick off
const bites = Clip.times("tap heavy\nstep 80\n", 2);

// the drain held on a crab with three wounds two tiles off; at level 3 until its threads are
// taut, then let go into the grip
const drained = "status 0 wound 3\nhold heavy\nstep 200\nrelease\nstep 60\n";
const gripped = "node drain_3\nstatus 0 wound 3\nhold heavy\nstep 90\nrelease\nstep 90\n";

fn drain(comptime name: []const u8, comptime swap: []const [2]sim.recipe.Id) Clip {
    return .{
        .name = name,
        .form = .vampire,
        .at = .{ .mob = 32 },
        .only = .initMany(&.{.vamp_pull_a}),
        .swap = swap,
        .script = drained,
    };
}

fn grip(comptime name: []const u8, comptime swap: []const [2]sim.recipe.Id) Clip {
    return .{
        .name = name,
        .form = .vampire,
        .at = .{ .mob = 32 },
        .only = .initMany(&.{ .vamp_grip_taut, .vamp_grip_snap_a, .vamp_grip_burst_a }),
        .swap = swap,
        .script = gripped,
    };
}

pub const clips = [_]Clip{
    drain("drain_a", &.{}),
    drain("drain_b", &.{.{ .vamp_pull_a, .vamp_pull_b }}),
    drain("drain_c", &.{.{ .vamp_pull_a, .vamp_pull_c }}),
    grip("grip_a", &.{}),
    grip("grip_b", &.{
        .{ .vamp_grip_snap_a, .vamp_grip_snap_b }, .{ .vamp_grip_burst_a, .vamp_grip_burst_b },
    }),
    grip("grip_c", &.{
        .{ .vamp_grip_snap_a, .vamp_grip_snap_c }, .{ .vamp_grip_burst_a, .vamp_grip_burst_c },
    }),
    .{
        .name = "bite",
        .form = .vampire,
        .at = crab,
        .only = .initMany(&.{
            .vamp_bite_coil,   .vamp_bite_leap,   .vamp_bite_crunch,
            .vamp_bite_chew_a, .vamp_bite_chew_b, .vamp_bite_chew_c,
            .vamp_bite_gulp,   .vamp_bite_shove,
        }),
        .script = bites,
    },
    .{
        .name = "rake",
        .form = .vampire,
        .at = crab,
        .only = .initMany(&.{ .vamp_rake, .vamp_rake_hit }),
        .script = rakes,
    },
    .{
        .name = "wolf_claws",
        .form = .wolf,
        .at = crab,
        .only = .initMany(&.{ .claw, .rake }),
        .script = rakes,
    },
};

pub const prefix = "vampire";
