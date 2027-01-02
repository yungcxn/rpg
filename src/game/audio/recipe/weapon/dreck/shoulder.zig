//! Over The Shoulder: his back to it, boots in the ground, and he hauls like a man with a boat

// few long pulls, each deeper than a step could be; the third knife swings the torn end on
const std = @import("std");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const words = @import("../../form/wolf/words.zig");
const filth = @import("filth.zig");
const cables = @import("cables.zig");

const Part = matter.Part;

const said = [_]words.Row{
    .{ .label = "hooks", .say = hooks, .number = 1, .seconds = &.{ 0.18, 0.18, 0.18 } },
    .{
        .label = "boots",
        .say = boots,
        .number = 1,
        .seconds = &.{ 0.22, 0.22, 0.22, 0.22, 0.22, 0.22 },
    },
    .{ .label = "gut_slips", .say = of(.gut, slips), .number = 1, .seconds = &.{ 0.2, 0.2, 0.2 } },
    .{
        .label = "wire_slips",
        .say = of(.wire, slips),
        .number = 1,
        .seconds = &.{ 0.2, 0.2, 0.2 },
    },
    .{
        .label = "gut_turns",
        .say = of(.gut, turns),
        .number = 1,
        .seconds = &.{ 0.24, 0.24, 0.24 },
    },
    .{
        .label = "wire_turns",
        .say = of(.wire, turns),
        .number = 1,
        .seconds = &.{ 0.24, 0.24, 0.24 },
    },
    .{
        .label = "gut_heaves1",
        .say = of(.gut, heaves),
        .number = 1,
        .seconds = &.{ 0, 0.36, 0.26 },
    },
    .{
        .label = "gut_heaves2",
        .say = of(.gut, heaves),
        .number = 2,
        .seconds = &.{ 0.22, 0.22, 0.22 },
    },
    .{
        .label = "gut_heaves3",
        .say = of(.gut, heaves),
        .number = 3,
        .seconds = &.{ 0.24, 0.24, 0.26 },
    },
    .{
        .label = "gut_heaves4",
        .say = of(.gut, heaves),
        .number = 4,
        .seconds = &.{ 0.22, 0.22, 0 },
    },
    .{
        .label = "wire_heaves1",
        .say = of(.wire, heaves),
        .number = 1,
        .seconds = &.{ 0, 0.36, 0.26 },
    },
    .{
        .label = "wire_heaves2",
        .say = of(.wire, heaves),
        .number = 2,
        .seconds = &.{ 0.22, 0.22, 0.22 },
    },
    .{
        .label = "wire_heaves3",
        .say = of(.wire, heaves),
        .number = 3,
        .seconds = &.{ 0.24, 0.24, 0.26 },
    },
    .{
        .label = "wire_heaves4",
        .say = of(.wire, heaves),
        .number = 4,
        .seconds = &.{ 0.22, 0.22, 0 },
    },
    .{
        .label = "gut_pulled1",
        .say = of(.gut, pulled),
        .number = 1,
        .seconds = &.{ 0.2, 0.2, 0.2 },
    },
    .{ .label = "gut_pulled2", .say = of(.gut, pulled), .number = 2, .seconds = &.{ 0.2, 0.2, 0 } },
    .{
        .label = "wire_pulled1",
        .say = of(.wire, pulled),
        .number = 1,
        .seconds = &.{ 0.2, 0.2, 0.2 },
    },
    .{
        .label = "wire_pulled2",
        .say = of(.wire, pulled),
        .number = 2,
        .seconds = &.{ 0.2, 0.2, 0 },
    },
    .{
        .label = "gut_gives",
        .say = of(.gut, gives),
        .number = 1,
        .seconds = &.{ 0.36, 0.4, 0.46 },
    },
    .{
        .label = "wire_gives",
        .say = of(.wire, gives),
        .number = 1,
        .seconds = &.{ 0.36, 0.4, 0.46 },
    },
    .{ .label = "gut_swings", .say = of(.gut, swings), .number = 1, .seconds = &.{ 0, 0, 0.27 } },
    .{ .label = "wire_swings", .say = of(.wire, swings), .number = 1, .seconds = &.{ 0, 0, 0.27 } },
    .{ .label = "gut_cracks", .say = of(.gut, cracks), .number = 1, .seconds = &.{ 0, 0, 0.3 } },
    .{ .label = "wire_cracks", .say = of(.wire, cracks), .number = 1, .seconds = &.{ 0, 0, 0.3 } },
};
pub const sounds = words.named("dreck_", &said);

// a word of both matters, said of one
fn of(
    comptime stuff: cables.Stuff,
    comptime word: fn (*Track, Cue, cables.Stuff) Track.Error!void,
) *const fn (*Track, Cue) Track.Error!void {
    return struct {
        fn say(track: *Track, now: Cue) Track.Error!void {
            return word(track, now, stuff);
        }
    }.say;
}

/// seconds a pull is heard before he moves
const early = 0.05;
/// seconds the tear runs before it is off
const lead = 0.07;
// over his head from the tear to the next one
const swung_for = 0.233;
// seconds by level, as his film goes (art/weapon/dreck/haul.zig): the first pull at a small one,
// the one it gives in, the first and second at a big one; how long each, how far off the tear is
const pulls_for = [4][3]f32{
    .{ 0, 0.33, 0.23 }, .{ 0.08, 0.06, 0.06 }, .{ 0.2, 0.2, 0.23 }, .{ 0.17, 0.17, 0 },
};
const tears_in = [4][3]f32{
    .{ 0, 0.517, 0.417 }, .{ 0.15, 0.117, 0.117 }, .{ 0.95, 0.917, 0.65 }, .{ 0.55, 0.517, 0 },
};
// a big one heaves back, the first time and the second
const pulled_tears_in = [2][3]f32{
    .{ 0.733, 0.7, 0.4 }, .{ 0.367, 0.333, 0 },
};

// how near the tear is: 0 slack to 1 the moment it gives
fn tension(left: f32) f32 {
    return std.math.clamp(1 - left / 0.95, 0.05, 1);
}

// the held one goes deeper: the same turn of the grip, through gristle
fn hooks(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const l = now.level - 1;
    const long = 0.17;
    const turn = try filth.drag(
        gpa,
        250 + l,
        long,
        &.{ .{ 0, 0.25 }, .{ long * 0.5, 0.75 }, .{ long * 0.7, 0.3 }, .{ long, 1 } },
        now.of(.{ 1300, 900, 600 }),
        0.9,
        cables.hides[l],
    );
    const gristle = try filth.crackle(gpa, 251 + l, long * 0.8, 700, cables.skins[l]);
    const all = try matter.sum(gpa, &.{ .{ turn, 0, 0.8 }, .{ gristle, 0.03, 0.6 } });
    try track.play(all, 0, 0.36, 0);
}

/// the first of it is out: a wet slip, or a plug that lets go
fn slips(track: *Track, now: Cue, stuff: cables.Stuff) !void {
    const gpa = track.gpa;
    const l = now.level - 1;
    const seed = filth.take(now);
    const all = switch (stuff) {
        .gut => try matter.sum(gpa, &.{
            .{ try filth.drag(
                gpa,
                seed,
                0.11,
                &.{ .{ 0, 0.5 }, .{ 0.075, 1.8 }, .{ 0.11, 0.4 } },
                now.of(.{ 1700, 1200, 800 }),
                0.6,
                cables.hides[l],
            ), 0, 0.8 },
            .{ try filth.snap(gpa, seed + 1, cables.skins[l], 2, 0.05), 0.07, 0.6 },
            .{
                try filth.slap(gpa, seed + 2, now.of(.{ 290, 230, 175 }), 1500, 0.01, 2),
                0.075,
                0.6,
            },
        }),
        .wire => try matter.sum(gpa, &.{
            .{ try cables.knock(gpa, seed, now.of(.{ 640, 480, 340 }), 1), 0, 0.7 },
            .{ try cables.knock(gpa, seed + 3, now.of(.{ 880, 700, 470 }), 1), 0.038, 1 },
            .{ try cables.strand(gpa, seed + 4, now.of(.{ 1500, 1100, 800 }), 0.04), 0.038, 0.5 },
        }),
    };
    try track.play(all, 0, if (stuff == .gut) 0.32 else 0.55, 0);
}

// round on his heel, the weight comes down on his shoulder
fn turns(track: *Track, now: Cue, stuff: cables.Stuff) !void {
    const gpa = track.gpa;
    const cloth = try filth.drag(
        gpa,
        600,
        0.13,
        &.{ .{ 0, 0.5 }, .{ 0.07, 1.6 }, .{ 0.13, 0.5 } },
        1000,
        0.4,
        &.{.{ 640, 0.7, 1.2 }},
    );
    const load = switch (stuff) {
        .gut => try filth.slap(gpa, 601, now.of(.{ 240, 195, 150 }), 1200, 0.014, 3),
        .wire => try cables.knock(gpa, 601, now.of(.{ 330, 260, 185 }), 0.6),
    };
    const all = try matter.sum(gpa, &.{ .{ cloth, 0, 0.3 }, .{ load, 0.075, 1 } });
    try track.play(all, 0, 0.32, 0);
}

// one heel, then the other, a hand deep
fn boots(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = filth.take(now);
    const low = now.of(.{ 118, 102, 86 });
    const all = try matter.sum(gpa, &.{
        .{ try cables.tread(gpa, now, seed, low, 1), 0, 0.8 },
        .{ try cables.tread(gpa, now, seed + 1, low * 1.16, 1), 0.071, 1 },
    });
    try track.play(all, 0, 0.28, 0);
}

// he leans in with all he has, his breath held behind his teeth
fn heaves(track: *Track, now: Cue, stuff: cables.Stuff) !void {
    const gpa = track.gpa;
    const seed = filth.take(now);
    const long = pulls_for[now.number - 1][now.level - 1];
    const left = tears_in[now.number - 1][now.level - 1];
    const last = now.number == 2;
    const to = if (last) 1 else tension(left - long);
    const one = try cables.pull(gpa, now, seed, stuff, long, tension(left) * 0.7, to);
    try track.play(one, 0, 0.13 + 0.33 * to * to, 0);
    const breath = try filth.teeth(
        gpa,
        seed + 5,
        0.17,
        &.{ .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.1, 0.35 }, .{ 0.17, 0 } },
    );
    try track.speak(breath, early, 0.12, 0);
}

// the big one takes it back, his heels plough
fn pulled(track: *Track, now: Cue, stuff: cables.Stuff) !void {
    const gpa = track.gpa;
    const seed = filth.take(now);
    const long = 0.17;
    const plough = try filth.drag(
        gpa,
        seed,
        long,
        &.{ .{ 0, 0.4 }, .{ long * 0.25, 1.7 }, .{ long * 0.7, 1 }, .{ long, 0.25 } },
        620,
        0.9,
        &.{ .{ 260, 0.7, 1.2 }, .{ 760, 0.9, 1.2 }, .{ 1900, 0.5, 1 } },
    );
    const clods = try filth.crumbs(
        gpa,
        seed + 1,
        long,
        &.{.{ 0, 760 }},
        420,
        2300,
        0.005,
        &.{ .{ 0, 0.2 }, .{ long * 0.3, 1 }, .{ long, 0.1 } },
    );
    const near = tension(pulled_tears_in[now.number - 1][now.level - 1]);
    const held = try cables.pull(gpa, now, seed + 2, stuff, long * 0.6, near, near);
    const all = try matter.sum(gpa, &.{
        .{ plough, 0, 0.9 },
        .{ clods, 0, 0.6 },
        .{ held, 0, 0.75 },
    });
    try track.play(all, 0, 0.3, 0);
}

// all at once, and he falls forward into his own boot
fn gives(track: *Track, now: Cue, stuff: cables.Stuff) !void {
    const gpa = track.gpa;
    const boot = try cables.tread(gpa, now, filth.take(now) + 5, now.of(.{ 128, 108, 88 }), 1);
    try cables.gives(track, now, stuff, .{
        .lead = lead,
        .low = 92,
        .bright = 820,
        .flap = 0.14,
        .more = &.{.{ boot, 0.082, 0.6 }},
    }, 0.65);
}

// round over his head: heavy and slow, then the end of it is quick
fn swings(track: *Track, now: Cue, stuff: cables.Stuff) !void {
    const gpa = track.gpa;
    const seed = filth.take(now);
    const long = swung_for;
    const peak = long - 0.025;
    const air = try matter.rush(
        gpa,
        seed,
        long,
        &.{ .{ 0, 210 }, .{ peak * 0.6, 330 }, .{ peak, 1250 }, .{ long, 500 } },
        0.8,
        &.{
            .{ 0, 0 },
            .{ peak * 0.3, 0.38 },
            .{ peak * 0.5, 0.2 },
            .{ peak * 0.75, 0.5 },
            .{ peak, 1 },
            .{ long, 0.15 },
        },
    );
    try track.speak(air, 0, 0.4, 0);
    const loose = try cables.pull(gpa, now, seed + 1, stuff, long * 0.8, 0.1, 0.4);
    try track.play(loose, 0.01, 0.14, 0);
}

// its ends wrap round the next one, one after the other, the last is the whip's
fn cracks(track: *Track, now: Cue, stuff: cables.Stuff) !void {
    const gpa = track.gpa;
    const seed = filth.take(now);
    const wrap = [_]f32{ 0, 0.027, 0.046 };
    var tails: [3]Part = undefined;
    for (&tails, wrap, 0..) |*tail, second, k| tail.* = .{ switch (stuff) {
        .gut => try filth.slap(gpa, seed + k, 190 + 45 * filth.num(k), 2600, 0.008, 3),
        .wire => try cables.knock(gpa, seed + k, 210 + 90 * filth.num(k), 1),
    }, second, 0.8 - 0.18 * filth.num(k) };
    const all = try matter.sum(gpa, &.{
        .{ try filth.thud(gpa, 92, 0.2, 0.0024), 0, 1.1 },
        .{ try grist.bite(gpa, seed + 8, 2400, 0.022), 0, 0.9 },
        tails[0],
        tails[1],
        tails[2],
    });
    try track.play(grist.press(all, 2.1), 0, 0.84, 0);
}
