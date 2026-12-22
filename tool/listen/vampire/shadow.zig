//! the vampire's Shadow as clips for zig build listen (the review pages' sound panes)

const sim = @import("sim");
const Clip = @import("../Clip.zig");

const Sounds = @FieldType(Clip, "only");
const ahead: Clip.Place = .{ .mob = 56 };
const far: Clip.Place = .{ .mob = 80 };

// the set in hand at a level; the dev start's mana fills it
fn at_level(comptime level: []const u8, comptime script: []const u8) []const u8 {
    return "weapon shadow\nlevel shadow " ++ level ++ "\nstep 30\n" ++ script;
}

// three jaws in a chain, the palm held two seconds, a tapped and a charged crescent, the abyss
const taps = at_level("1", Clip.times("tap attack\nstep 24\n", 3) ++ "step 40\n");
const palm = at_level("1", "hold attack\nstep 120\nrelease\nstep 40\n");
const wings = at_level("2", "tap heavy\nstep 90\nhold heavy\nstep 60\nrelease\nstep 90\n");
const dived = at_level("3", "hold heavy\nstep 78\nrelease\nstep 110\n");

const jaws: Sounds = .initMany(&.{ .vamp_shadow_run, .vamp_shadow_jaw, .vamp_shadow_bite });
const crescent: Sounds = .initMany(&.{
    .vamp_shadow_unfurl, .vamp_shadow_stage,    .vamp_shadow_murmur, .vamp_shadow_toss,
    .vamp_shadow_cut,    .vamp_shadow_crescent, .vamp_shadow_apart,
});
const abyss: Sounds = .initMany(&.{
    .vamp_shadow_unfurl, .vamp_shadow_stage, .vamp_shadow_full, .vamp_shadow_murmur,
    .vamp_shadow_dive,   .vamp_shadow_leap,  .vamp_shadow_clap, .vamp_shadow_slap,
    .vamp_shadow_rise,
});

fn clip(
    comptime name: []const u8,
    comptime at: Clip.Place,
    comptime script: []const u8,
    comptime only: Sounds,
) Clip {
    return .{
        .name = name,
        .form = .vampire,
        .at = at,
        .only = only,
        .script = script,
    };
}

pub const clips = [_]Clip{
    clip("jaws", ahead, taps, jaws),
    clip("palm", ahead, palm, .initMany(&.{
        .vamp_shadow_sink, .vamp_shadow_bite, .vamp_shadow_free, .vamp_shadow_run,
    })),
    clip("crescent", ahead, wings, crescent),
    clip("abyss", far, dived, abyss),
};

pub const prefix = "vampire_shadow";
