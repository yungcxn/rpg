//! the vampire's Batcall as clips for zig build listen (the review pages' sound panes)

const sim = @import("sim");
const Clip = @import("../Clip.zig");

const Id = sim.recipe.Id;
const away: Clip.Place = .{ .mob = 64 };

const flicks = Clip.times("tap attack\nstep 60\n", 3);
const cloud = "level bats 3\nstatus 0 wound 3\nhold attack\nstep 62\nrelease\nstep 110\n";
const ward = "tap heavy\nstep 200\n";
const rush = "level bats 3\nstatus 0 wound 3\nhold heavy\nstep 100\nrelease\nstep 110\n";

fn clip(name: []const u8, comptime script: []const u8) Clip {
    @setEvalBranchQuota(4000);
    return .{
        .name = name,
        .form = .vampire,
        .at = away,
        .only = .initMany(&own),
        .script = "weapon bats\n" ++ script,
    };
}

const own = [_]Id{
    .vamp_bats_in,   .vamp_bats_off,     .vamp_flick,      .vamp_nip,        .vamp_sip,
    .vamp_gather,    .vamp_gather_ready, .vamp_cloud,      .vamp_cloud_bite, .vamp_cloud_home,
    .vamp_ward_wing, .vamp_ward_dart,    .vamp_ward_fling, .vamp_ward_catch, .vamp_ward_full,
    .vamp_rush,      .vamp_rush_tear,    .vamp_rush_whole,
};

pub const clips = [_]Clip{
    clip("flick", flicks),
    clip("cloud", cloud),
    clip("ward", ward),
    clip("rush", rush),
};

pub const prefix = "bats";
