//! the vampire's Veinleash as clips for zig build listen (the review pages' sound panes)

const Clip = @import("../Clip.zig");

const set = "weapon vein\n";
// two pairs of lashes on a still mob; on an empty field, both cracking in the air
const lashes = set ++ Clip.times("tap attack\nstep 22\ntap attack\nstep 60\n", 2);
// a grazer veined, hauled and slammed twice; a banger's vein torn out, rooted again, torn out
const hauls = set ++ "kind 0 grazer 3000\nmob 0 recover 60000\ntap attack\nstep 50\n" ++
    Clip.times("tap heavy\nstep 90\n", 2);
const tears = set ++ "kind 0 banger 3000\nmob 0 recover 60000\n" ++
    Clip.times("tap attack\nstep 40\nstatus 0 wound 3\ntap heavy\nstep 110\n", 2);
const reeled = set ++ "level vein 3\nhold heavy\nstep 94\nrelease\nstep 70\n";
const slack = set ++ "hold heavy\nstep 34\nrelease\nstep 40\n";
const veined = set ++ "tap attack\nstep 40\nstatus 0 wound 3\nstep 260\n";
const snapped = set ++ "tap attack\nstep 40\nstatus 0 wound 1\ntp 510 589\nstep 30\n";

const lash_ids: @FieldType(Clip, "only") = .initMany(&.{
    .vamp_lash, .vamp_lash_crack, .vamp_vein_root,
});
const haul_ids: @FieldType(Clip, "only") = .initMany(&.{ .vamp_haul_yank, .vamp_haul_slam });
const tear_ids: @FieldType(Clip, "only") = .initMany(&.{ .vamp_tear_strain, .vamp_tear_rip });
const at: Clip.Place = .{ .mob = 40 };

pub const clips = [_]Clip{
    .{ .name = "lash", .form = .vampire, .at = at, .only = lash_ids, .script = lashes },
    .{ .name = "slam", .form = .vampire, .at = at, .only = haul_ids, .script = hauls },
    .{ .name = "tear", .form = .vampire, .at = at, .only = tear_ids, .script = tears },
    .{
        .name = "reel",
        .form = .vampire,
        .at = at,
        .only = .initMany(&.{
            .vamp_reel_spin, .vamp_reel_stage, .vamp_reel_full, .vamp_reel_sweep, .vamp_lash_crack,
        }),
        .script = reeled,
    },
    .{
        .name = "slack",
        .form = .vampire,
        .at = at,
        .only = .initMany(&.{ .vamp_reel_spin, .vamp_reel_slack }),
        .script = slack,
    },
    .{
        .name = "pump",
        .form = .vampire,
        .at = at,
        .only = .initMany(&.{ .vamp_vein_root, .vamp_vein_wake, .vamp_vein_pump }),
        .script = veined,
    },
    .{
        .name = "snap",
        .form = .vampire,
        .at = at,
        .only = .initMany(&.{.vamp_vein_snap}),
        .script = snapped,
    },
};

pub const prefix = "vein";
