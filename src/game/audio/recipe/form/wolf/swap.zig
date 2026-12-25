//! the change of weapon: each leaves him and comes to him in its own matter, lower than any blow

const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");
const grist = @import("grist.zig");
const words = @import("words.zig");
const recipe_form_wolf_claws = @import("claws.zig");
const recipe_form_wolf_night = @import("night.zig");
const recipe_form_wolf_jaw = @import("jaw.zig");
const recipe_form_wolf_tree = @import("tree.zig");
const recipe_form_wolf_bone = @import("bone.zig");
const recipe_form_wolf_howl = @import("howl.zig");
const recipe_form_wolf_ring = @import("ring.zig");

const Gpa = Track.Gpa;
const Samples = Track.Samples;

const rows = [_]words.Row{
    .{ .label = "claws_drop1", .say = claws_drop, .seconds = &.{ 0.28, 0.28, 0.28 } },
    .{ .label = "claws_drop2", .say = claws_drop, .number = 2, .seconds = &.{ 0.27, 0.27, 0.27 } },
    .{ .label = "claws_drop3", .say = claws_drop, .number = 3, .seconds = &.{ 0.25, 0.26, 0.25 } },
    .{ .label = "night_spread", .say = night_spread, .seconds = &.{ 0.32, 0.32, 0.31 } },
    .{ .label = "night_coat", .say = night_coat, .seconds = &.{ 0.38, 0.40, 0.50 } },
    .{ .label = "night_run", .say = night_run, .seconds = &.{ 0.35, 0.35, 0.35 } },
    .{ .label = "jaw_yawn", .say = jaw_yawn, .seconds = &.{ 0.13, 0.13, 0.13 } },
    .{ .label = "jaw_shut", .say = jaw_shut, .seconds = &.{ 0.37, 0.37, 0.37 } },
    .{ .label = "jaw_tear", .say = jaw_tear, .seconds = &.{ 0.30, 0.32, 0.38 } },
    .{ .label = "jaw_open", .say = jaw_open, .seconds = &.{ 0.21, 0.21, 0.21 } },
    .{ .label = "jaw_fall", .say = jaw_fall, .seconds = &.{ 0.27, 0.27, 0.31 } },
    .{ .label = "tree_pull1", .say = tree_pull, .seconds = &.{ 0.29, 0.29, 0.31 } },
    .{ .label = "tree_pull2", .say = tree_pull, .number = 2, .seconds = &.{ 0.37, 0.38, 0.36 } },
    .{ .label = "tree_pull3", .say = tree_pull, .number = 3, .seconds = &.{ 0.86, 0.86, 0.89 } },
    .{ .label = "tree_drop", .say = tree_drop, .seconds = &.{ 0.74, 0.74, 0.74 } },
    .{ .label = "bone_dig1", .say = bone_dig, .seconds = &.{ 0.14, 0.14, 0.14 } },
    .{ .label = "bone_dig2", .say = bone_dig, .number = 2, .seconds = &.{ 0.14, 0.14, 0.14 } },
    .{ .label = "bone_dig3", .say = bone_dig, .number = 3, .seconds = &.{ 0.14, 0.14, 0.14 } },
    .{ .label = "bone_dig4", .say = bone_dig, .number = 4, .seconds = &.{ 0.14, 0.14, 0.14 } },
    .{ .label = "bone_out", .say = bone_out, .seconds = &.{ 0.26, 0.35, 0.91 } },
    .{ .label = "bone_let", .say = bone_let, .seconds = &.{ 0.07, 0.07, 0.07 } },
    .{ .label = "bone_lie", .say = bone_lie, .seconds = &.{ 0.23, 0.25, 0.30 } },
    .{ .label = "howl_fill", .say = howl_fill, .seconds = &.{ 0.23, 0.23, 0.23 } },
    .{ .label = "howl_break", .say = howl_break, .seconds = &.{ 0.43, 0.43, 0.43 } },
    .{ .label = "howl_call", .say = howl_call, .seconds = &.{ 0.84, 0.87, 0.93 } },
    .{ .label = "howl_drop", .say = howl_drop, .seconds = &.{ 0.51, 0.51, 0.51 } },
    .{ .label = "ring_call", .say = ring_call, .seconds = &.{ 0.29, 0.29, 0.30 } },
    .{ .label = "ring_eyes", .say = ring_eyes, .seconds = &.{ 0.44, 0.56, 0.67 } },
    .{ .label = "ring_there", .say = ring_there, .seconds = &.{ 0.41, 0.66, 0.73 } },
    .{ .label = "ring_leave", .say = ring_leave, .seconds = &.{ 0.47, 0.53, 0.74 } },
    .{ .label = "claws_drive1", .say = claws_drive, .seconds = &.{ 0.11, 0.11, 0.11 } },
    .{
        .label = "claws_drive2",
        .say = claws_drive,
        .number = 2,
        .seconds = &.{ 0.15, 0.14, 0.15 },
    },
    .{
        .label = "claws_drive3",
        .say = claws_drive,
        .number = 3,
        .seconds = &.{ 0.18, 0.18, 0.18 },
    },
    .{ .label = "claws_spark", .say = claws_spark, .seconds = &.{ 0.24, 0.27, 0.30 } },
};
pub const sounds = words.sounds("swap", &rows);

fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

// turf that is thrown out: a scoop, then crumbs that fall back
fn earth(gpa: Gpa, now: Cue, seed: usize, long: f32, deep: f32) !Samples {
    const low = now.of(.{ 460, 300, 185 }) / deep;
    const scoop = try matter.rush(
        gpa,
        seed,
        long * 0.5,
        &.{ .{ 0, low * 2 }, .{ long * 0.5, low * 4.4 } },
        0.8,
        &.{ .{ 0, 0.3 }, .{ long * 0.2, 1 }, .{ long * 0.5, 0 } },
    );
    const crumbs = try matter.pieces(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, now.of(.{ 260, 170, 105 }) }, .{ long, 18 } },
        low * 1.4,
        low * 6,
        now.of(.{ 0.005, 0.009, 0.016 }),
        &.{ .{ 0, 1 }, .{ long, 0.1 } },
    );
    return matter.sum(gpa, &.{ .{ scoop, 0, 0.8 }, .{ crumbs, 0.02, 0.6 } });
}

// a cord goes slack, the claw drops into the grass
fn claws_drop(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const n = now.nth();
    const lets_go = try recipe_form_wolf_claws.snaps(
        gpa,
        now.number,
        now.of(.{ 236, 178, 128 }) * (1.12 - 0.12 * n),
        0.1,
    );
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ lets_go, 0, 0.8 },
                .{ try recipe_form_wolf_claws.hide(gpa, now.number, now.level, 0.05), 0, 0.4 },
            },
        ),
        0,
        0.5,
        0,
    );
    const lands = try matter.sum(
        gpa,
        &.{
            .{ try recipe_form_wolf_claws.flank(gpa, now.level, 0.1), 0, 0.9 },
            .{ try grist.bite(gpa, now.number, 1900, 0.014), 0, 0.5 },
        },
    );
    try track.play(lands, 0.2 + 0.02 * num(now.number * 2 % 3), 0.4, 3 - 1.4 * n);
}

// driven out from inside: the skin over it stands, then it parts; each goes deeper, the last
// one stays in his ear
fn claws_drive(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const n = now.nth();
    const long = 0.07 + 0.035 * n;
    const bone_in_it = try grist.struck(
        gpa,
        0.08 + 0.02 * n,
        &.{
            .{ now.of(.{ 560, 340, 205 }) * (0.9 + 0.13 * n), 1, 0.04 },
            .{ now.of(.{ 1500, 980, 640 }), 0.6, 0.016 },
        },
        0.0016,
    );
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ try recipe_form_wolf_claws.flank(gpa, now.level, 0.4 * n), 0, 0.8 },
                .{ bone_in_it, 0, 0.6 },
                .{ try recipe_form_wolf_claws.hide(gpa, now.seed, now.level, long), 0.006, 0.8 },
            },
        ),
        0,
        0.36 + 0.06 * n,
        0,
    );
    if (now.number == 3) try track.play(
        try recipe_form_wolf_claws.snaps(gpa, 9, now.of(.{ 214, 160, 116 }), 0.24),
        0.05,
        0.3,
        0,
    );
}

// he tries them on the ground: roots part
fn claws_spark(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const roots = try grist.tear(
        gpa,
        now.seed,
        0.12,
        8,
        &.{
            .{ now.of(.{ 520, 330, 170 }), 1, 0.03 },
            .{ now.of(.{ 1450, 920, 480 }), 0.8, 0.014 },
        },
    );
    try track.play(
        try matter.sum(
            gpa,
            &.{ .{ roots, 0, 0.8 }, .{ try earth(gpa, now, now.seed, 0.26, 0.9), 0.02, 0.6 } },
        ),
        0,
        0.34,
        0,
    );
}

// it thaws: runs off his arms, one crack, then nothing
fn night_run(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const low = now.of(.{ 1400, 800, 420 });
    const runs = try matter.pieces(
        gpa,
        now.seed,
        0.34,
        &.{ .{ 0, 150 }, .{ 0.12, 90 }, .{ 0.34, 8 } },
        low,
        low * 2.8,
        0.016,
        &.{ .{ 0, 1 }, .{ 0.34, 0.1 } },
    );
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ try recipe_form_wolf_night.cracks(gpa, now.seed, now.level, 0.05, 4), 0, 0.8 },
                .{ runs, 0.03, 0.7 },
            },
        ),
        0,
        0.3,
        -1,
    );
}

// the grass round his feet freezes, outward
fn night_spread(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const low = now.of(.{ 1500, 700, 330 });
    const grows = try matter.pieces(
        gpa,
        now.seed,
        0.32,
        &.{ .{ 0, 20 }, .{ 0.32, 150 } },
        low,
        low * 3,
        0.012,
        &.{ .{ 0, 0.3 }, .{ 0.28, 1 }, .{ 0.32, 0.4 } },
    );
    try track.play(grows, 0, 0.36, 0);
}

// it climbs his arms, layer on layer, and sets
fn night_coat(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const low = now.of(.{ 1300, 860, 610 });
    const climbs = try grist.grind(
        gpa,
        now.seed,
        0.33,
        &.{ .{ 0, 340 }, .{ 0.33, 150 } },
        0.7,
        &.{ .{ low, 1, 0.03 }, .{ low * 2.2, 0.8, 0.014 } },
        &.{ .{ 0, 0.4 }, .{ 0.29, 1 }, .{ 0.33, 0 } },
    );
    const sets = try grist.struck(
        gpa,
        now.of(.{ 0.16, 0.26, 0.42 }),
        recipe_form_wolf_night.ice[now.level - 1],
        0.0006,
    );
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ try recipe_form_wolf_night.cracks(gpa, now.seed, now.level, 0.06, 7), 0, 0.8 },
                .{ climbs, 0.03, 0.34 },
                .{ try recipe_form_wolf_night.cracks(gpa, now.seed + 1, 1, 0.3, 11), 0.03, 0.6 },
                .{ sets, 0.34, 1 },
            },
        ),
        0,
        0.46,
        -1,
    );
}

// the spring gives up
fn jaw_open(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const gives = try grist.tear(gpa, now.seed, 0.03, 3, recipe_form_wolf_jaw.plate[now.level - 1]);
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ gives, 0, 0.8 },
                .{ try recipe_form_wolf_jaw.groan(gpa, now, now.seed, 0.19, 1), 0.02, 0.7 },
            },
        ),
        0,
        0.27,
        0,
    );
}

// iron on turf: no ring, a rattle, rust
fn jaw_fall(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const drops = try recipe_form_wolf_jaw.door(gpa, now, 0.5);
    matter.muffle(
        drops,
        &.{ .{ 0, now.of(.{ 6500, 4600, 3000 }) }, .{ 0.06, now.of(.{ 3200, 1700, 900 }) } },
    );
    const ground = try grist.struck(
        gpa,
        0.16,
        &.{ .{ now.of(.{ 168, 131, 98 }), 1, 0.08 }, .{ 330, 0.5, 0.03 } },
        0.004,
    );
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ drops, 0, 0.9 },
                .{ ground, 0, 0.7 },
                .{
                    try recipe_form_wolf_jaw.flakes(gpa, now.seed, 0.26),
                    0.03,
                    now.of(.{ 0.6, 0.45, 0.35 }),
                },
            },
        ),
        0,
        0.42,
        0,
    );
    const again = try grist.struck(gpa, 0.12, recipe_form_wolf_jaw.plate[now.level - 1], 0.0016);
    try track.play(again, now.of(.{ 0.1, 0.13, 0.2 }), 0.2, now.of(.{ 2, 1, -2 }));
}

// his snout goes in, the plate under it takes the load
fn jaw_yawn(track: *Track, now: Cue) Track.Error!void {
    try track.play(try recipe_form_wolf_jaw.groan(track.gpa, now, now.seed, 0.14, 3), 0, 0.2, 2);
}

// it falls shut on him, and shakes
fn jaw_shut(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const l = now.more();
    const shut = try matter.hollow(
        gpa,
        try recipe_form_wolf_jaw.door(gpa, now, 1.3),
        1 + 1.4 * l,
        0.45,
        0.06 + 0.06 * l,
    );
    const face = try grist.struck(
        gpa,
        0.14,
        &.{ .{ now.of(.{ 205, 158, 116 }), 1, 0.07 }, .{ 470, 0.6, 0.025 } },
        0.0024,
    );
    try track.play(
        grist.press(
            try matter.sum(
                gpa,
                &.{
                    .{ shut, 0, 1 },
                    .{ face, 0, 0.7 },
                    .{ try grist.bite(gpa, 7, 2500, 0.02), 0, 0.5 },
                },
            ),
            1.7,
        ),
        0,
        0.8,
        0,
    );
    try track.play(try recipe_form_wolf_jaw.flakes(gpa, now.seed + 2, 0.3), 0.09, 0.2, -2);
}

// up out of the ground with it, then it finds its place on his head
fn jaw_tear(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    try track.play(try earth(gpa, now, now.seed, 0.3, 1), 0, 0.3, 0);
    try track.play(try recipe_form_wolf_jaw.groan(gpa, now, now.seed + 3, 0.24, 2), 0.03, 0.22, 0);
    try track.play(
        try grist.struck(gpa, 0.16, recipe_form_wolf_jaw.plate[now.level - 1], 0.0014),
        0.27,
        0.26,
        -1,
    );
}

// rotten through: it booms once and is in pieces, they lie down one after the other
fn tree_drop(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const parts = try grist.tear(
        gpa,
        now.seed,
        0.08,
        6 + 2 * now.level,
        &.{
            .{ now.of(.{ 480, 350, 250 }), 1, 0.03 },
            .{ 1250, 0.9, 0.016 },
            .{ 2900, 0.5, 0.006 },
        },
    );
    try track.play(
        try matter.sum(gpa, &.{
            .{ try recipe_form_wolf_tree.boom(gpa, now, 0.4), 0, 0.8 },
            .{ parts, 0, 0.8 },
        }),
        0,
        0.42,
        0,
    );
    for ([_]f32{ 0.21, 0.3, 0.46 }, 0..) |at, k| try track.play(
        try recipe_form_wolf_tree.boom(gpa, now, 0.05),
        at,
        0.3 - 0.06 * num(k),
        4 - 3 * num(k * 2 % 3),
    );
    try track.play(try recipe_form_wolf_tree.leaves(gpa, now.seed, 0.6, 260), 0.12, 0.24, -1);
    if (now.level == 3) try recipe_form_wolf_tree.crow(track, now, 0.16, 0.2);
}

// three pulls: roots go, thin ones first; each time more of the hollow stands free, lower
fn tree_pull(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const n = now.nth();
    const low = now.of(.{ 760, 390, 190 }) * (1.25 - 0.16 * n);
    const roots = try grist.tear(
        gpa,
        now.seed,
        now.of(.{ 0.05, 0.075, 0.12 }) + 0.035 * n,
        4 * now.number + ([3]usize{ 8, 4, 1 })[now.level - 1],
        &.{ .{ low, 1, 0.022 + 0.008 * n }, .{ low * 2.7, 0.9, 0.014 }, .{ 2700, 0.4, 0.006 } },
    );
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ roots, 0, 0.9 },
                .{ try earth(gpa, now, now.seed + 1, 0.22 + 0.06 * n, 1.1), 0.03, 0.55 },
                .{ try matter.weight(gpa, 150 - 14 * n, 58, 0.12 + 0.04 * n), 0, 0.15 * n },
            },
        ),
        0,
        0.3 + 0.09 * n,
        0,
    );
    if (now.number < 3) return track.play(
        try recipe_form_wolf_tree.boom(gpa, now, 0.15 * n),
        0.05,
        0.12 + 0.07 * n,
        5 - 2 * n,
    );
    // free: the trunk booms, the crown comes up through the air
    try track.play(try recipe_form_wolf_tree.boom(gpa, now, 1.6), 0.05, 0.7, -1);
    try track.play(try recipe_form_wolf_tree.leaves(gpa, now.seed, 0.75, 380), 0.1, 0.34, -1.5);
    if (now.level == 3) {
        try recipe_form_wolf_tree.crow(track, now, 0.22, 0.26);
        try track.play(try recipe_form_wolf_tree.rope(gpa, now.seed, 0.4), 0.5, 0.15, 0);
    }
}

// his teeth part
fn bone_let(track: *Track, now: Cue) Track.Error!void {
    const slips = try grist.grind(
        track.gpa,
        now.seed,
        0.07,
        &.{ .{ 0, 210 }, .{ 0.07, 300 } },
        0.7,
        &.{ .{ now.of(.{ 1450, 930, 560 }), 1, 0.012 }, .{ 2600, 0.7, 0.006 } },
        &.{ .{ 0, 1 }, .{ 0.07, 0.2 } },
    );
    try track.play(slips, 0, 0.3, 0);
}

// old and light: it knocks on the ground, once more, and lies
fn bone_lie(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const knock = try grist.struck(gpa, 0.2, recipe_form_wolf_bone.bones[now.level - 1], 0.0011);
    const turf = try grist.struck(
        gpa,
        0.1,
        &.{ .{ 170, 1, 0.05 }, .{ 390, 0.5, 0.02 } },
        0.003,
    );
    try track.play(try matter.sum(gpa, &.{ .{ knock, 0, 1 }, .{ turf, 0, 0.6 } }), 0, 0.36, 0);
    try track.play(try recipe_form_wolf_bone.rattle(gpa, now, 1, 0.22), 0.08, 0.24, -1);
}

// four strokes; from the second on there is something hard under his claws, each time more of it
fn bone_dig(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const n = now.nth();
    const digs = try earth(gpa, now, now.seed, 0.13, 0.9 + 0.12 * num(now.number % 2));
    try track.play(digs, 0, 0.3, 0);
    if (now.number == 1) return;
    const long = 0.03 + 0.014 * n;
    const low = now.of(.{ 1300, 800, 470 }) * (1.12 - 0.05 * n);
    const scrapes = try grist.grind(
        gpa,
        now.seed + 5,
        long,
        &.{ .{ 0, 240 }, .{ long, 170 } },
        0.8,
        &.{ .{ low, 1, 0.014 }, .{ low * 2.3, 0.8, 0.007 } },
        &.{ .{ 0, 1 }, .{ long, 0.2 } },
    );
    try track.play(scrapes, 0.03 + 0.008 * num(now.number % 3), 0.05 + 0.055 * n, 0);
}

// jerked out: the ground lets go, he has it between his teeth. 3: the spine follows, joint by joint
fn bone_out(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const goes = try grist.tear(
        gpa,
        now.seed,
        now.of(.{ 0.06, 0.08, 0.1 }),
        5 + 2 * now.level,
        recipe_form_wolf_bone.bones[now.level - 1],
    );
    try track.play(
        grist.press(
            try matter.sum(
                gpa,
                &.{
                    .{ goes, 0, 1 },
                    .{ try recipe_form_wolf_bone.meat(gpa, now, 0.8), 0, 0.6 },
                    .{ try earth(gpa, now, now.seed + 1, 0.26, 1.1), 0, 0.5 },
                },
            ),
            1.5,
        ),
        0,
        0.6,
        0,
    );
    const bites = try grist.struck(gpa, 0.16, recipe_form_wolf_bone.bones[now.level - 1], 0.0008);
    try track.play(bites, 0.15, 0.42, 1);
    if (now.level == 1) return;
    const joints = [_]f32{ 0.24, 0.31, 0.44, 0.49, 0.62, 0.79, 0.86 };
    for (joints[0..if (now.level == 2) 2 else joints.len], 0..) |at, k| {
        const bone = recipe_form_wolf_bone.bones[(k * 2 + 1) % 3];
        const joint = try grist.struck(gpa, 0.11, bone, 0.0009);
        try track.play(joint, at, 0.3 - 0.022 * num(k), num(k * 3 % 5) - 3);
    }
}

// the collar breaks off, and the ears come back: the ring sinks, the dull world opens, one
// last beat
fn howl_drop(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    try track.play(try recipe_form_wolf_howl.skull(gpa, now, 0.4), 0, 0.38, 2);
    const opens = try matter.rush(
        gpa,
        now.seed,
        0.5,
        &.{ .{ 0, 240 }, .{ 0.3, 900 }, .{ 0.5, 1900 } },
        0.8,
        &.{ .{ 0, 0.3 }, .{ 0.25, 1 }, .{ 0.5, 0 } },
    );
    try track.speak(opens, 0.03, 0.11, 0);
    try track.speak(try recipe_form_wolf_howl.rings(gpa, now, 0.55), 0.04, 0.06, 0);
    try track.play(try recipe_form_wolf_howl.heart(gpa, now, 0.6), 0.24, 0.24, 0);
    for ([_]f32{ 0.27, 0.36 }, 0..) |at, k| try track.play(
        try grist.struck(
            gpa,
            0.08,
            &.{ .{ now.of(.{ 900, 640, 430 }), 1, 0.02 }, .{ 2300, 0.4, 0.006 } },
            0.0012,
        ),
        at,
        0.17,
        -3 * num(k),
    );
}

// the world is drawn off into him
fn howl_fill(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const long = 0.23;
    const in = grist.backwards(
        try matter.sum(
            gpa,
            &.{
                .{ try matter.weight(gpa, now.of(.{ 330, 240, 170 }), 80, long), 0, 0.6 },
                .{
                    try matter.rush(
                        gpa,
                        now.seed,
                        long,
                        &.{
                            .{ 0, now.of(.{ 2300, 1500, 900 }) },
                            .{ long, now.of(.{ 600, 380, 240 }) },
                        },
                        2,
                        &.{ .{ 0, 1 }, .{ long, 0 } },
                    ),
                    0,
                    0.7,
                },
            },
        ),
    );
    try track.speak(in, 0, 0.42, 0);
}

// his chest breaks it out of him: ribs, and the heart under them hurries
fn howl_break(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    for ([_]f32{ 0, 0.08, 0.19 }, 0..) |at, k| try track.play(
        try recipe_form_wolf_howl.skull(gpa, now, 0.3 + 0.3 * num(k)),
        at,
        0.34 + 0.06 * num(k),
        1 - num(k),
    );
    for ([_]f32{ 0.04, 0.26 }) |at| {
        const beat = try recipe_form_wolf_howl.heart(gpa, now, 1);
        try track.play(beat, at, 0.26, 0);
    }
}

// one howl: the slam, the ring, his heart
fn howl_call(track: *Track, now: Cue) Track.Error!void {
    const long = 0.62;
    try recipe_form_wolf_howl.slams(track, now, long, 0.5);
    try track.speak(try recipe_form_wolf_howl.rings(track.gpa, now, 0.8), 0.1, 0.07, 0);
    try recipe_form_wolf_howl.beats(track, now, 0.4, 0.95, 0.36);
}

// they go, one after the other says so, further off each time
fn ring_leave(track: *Track, now: Cue) Track.Error!void {
    const count = ([3]usize{ 1, 3, 5 })[now.level - 1];
    for (0..count) |k| {
        const far = num(k) / 5;
        const long = 0.36 - 0.03 * num(k % 3);
        const says = try recipe_form_wolf_ring.voice(track.gpa, now, k * 2 + 1, .mutter, long);
        matter.muffle(says, &.{ .{ 0, 1900 - 1100 * far }, .{ 0.36, 700 } });
        try track.speak(
            says,
            0.03 + 0.085 * num(k) + 0.03 * num(k * k % 3),
            0.42 - 0.24 * far,
            -1.5 * far,
        );
    }
    const grass = try matter.pieces(
        track.gpa,
        now.seed,
        0.5,
        &.{ .{ 0, 160 }, .{ 0.5, 15 } },
        1500,
        4000,
        0.004,
        &.{ .{ 0, 1 }, .{ 0.5, 0.05 } },
    );
    try track.play(grass, 0.03, 0.035, 0);
}

// his one short order
fn ring_call(track: *Track, now: Cue) Track.Error!void {
    try track.speak(try recipe_form_wolf_ring.voice(track.gpa, now, 2, .snap, 0.24), 0, 0.5, -4);
}

// eyes: something is there already
fn ring_eyes(track: *Track, now: Cue) Track.Error!void {
    for (0..([3]usize{ 1, 2, 3 })[now.level - 1]) |k| {
        const says = try recipe_form_wolf_ring.voice(track.gpa, now, k + 1, .mutter, 0.34);
        try track.speak(says, 0.12 + 0.11 * num(k), 0.2 + 0.03 * num(k), 0);
    }
}

// they stand round him, and each says so
fn ring_there(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    for (0..([3]usize{ 1, 3, 4 })[now.level - 1]) |k| {
        const last = k + 1 == ([3]usize{ 1, 3, 4 })[now.level - 1];
        try track.speak(
            try recipe_form_wolf_ring.voice(gpa, now, k + 3, .snarl, if (last) 0.42 else 0.2),
            0.1 * num(k) + 0.025 * num(k * 3 % 2),
            if (last) 0.42 else 0.28,
            -num(k % 3),
        );
    }
    try track.play(try recipe_form_wolf_ring.body(gpa, now, 0.1), 0, 0.12, -2);
}
