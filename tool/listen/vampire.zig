//! the vampire's moves as clips for zig build listen (the review page's sound panes)

const sim = @import("sim");
const Clip = @import("Clip.zig");

// the rake chain twice on a still crab, the weapon alone (Clip.not_the_weapon)
const rakes = Clip.times("tap attack\nstep 10\ntap attack\nstep 10\ntap attack\nstep 50\n", 2);
const crab: Clip.Place = .{ .mob = 12 };

fn idea(comptime name: []const u8, comptime swap: []const [2]sim.recipe.Id) Clip {
    return .{
        .name = name,
        .form = .vampire,
        .at = crab,
        .mute = Clip.not_the_weapon,
        .swap = swap,
        .script = rakes,
    };
}

// the bite twice on a still crab: coil, leap, cling, kick off
const bites = Clip.times("tap heavy\nstep 80\n", 2);

fn crunch(comptime name: []const u8, comptime swap: []const [2]sim.recipe.Id) Clip {
    return .{
        .name = name,
        .form = .vampire,
        .at = crab,
        .mute = Clip.not_the_weapon,
        .swap = swap,
        .script = bites,
    };
}

pub const clips = [_]Clip{
    crunch("bite_a", &.{}),
    crunch("bite_b", &.{.{ .vamp_bite_crunch_a, .vamp_bite_crunch_b }}),
    crunch("bite_c", &.{.{ .vamp_bite_crunch_a, .vamp_bite_crunch_c }}),
    idea("rake_a", &.{}),
    idea("rake_b", &.{ .{ .vamp_rake_a, .vamp_rake_b }, .{ .vamp_rake_hit_a, .vamp_rake_hit_b } }),
    idea("rake_c", &.{ .{ .vamp_rake_a, .vamp_rake_c }, .{ .vamp_rake_hit_a, .vamp_rake_hit_c } }),
    .{
        .name = "wolf_claws",
        .form = .wolf,
        .at = crab,
        .mute = Clip.not_the_weapon,
        .script = rakes,
    },
};

pub const prefix = "vampire";
