//! what is pulled out of them: gut, heavy wet skin, and cable, dry and made of strands

// the nearer the tear, the quicker they slip, all of it higher
const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const filth = @import("filth.zig");

const Gpa = Track.Gpa;
const Curve = Throat.Curve;
const Mode = matter.Mode;
const Part = matter.Part;
const Samples = signal.Samples;

pub const Stuff = enum { gut, wire };

// thin skin, a coil with gristle in it, the whole rope: hz, loud, seconds
pub const skins = [3][]const Mode{
    &.{ .{ 410, 1, 0.022 }, .{ 930, 0.8, 0.014 }, .{ 1870, 0.4, 0.007 } },
    &.{ .{ 290, 1, 0.026 }, .{ 655, 0.9, 0.018 }, .{ 1330, 0.6, 0.009 }, .{ 2450, 0.4, 0.004 } },
    &.{ .{ 215, 1, 0.03 }, .{ 505, 1, 0.022 }, .{ 890, 0.7, 0.014 }, .{ 1610, 0.3, 0.007 } },
};

pub const hides = [3][]const Mode{
    &.{ .{ 620, 0.9, 1.4 }, .{ 1500, 0.7, 1.2 } },
    &.{ .{ 400, 1, 1.4 }, .{ 1050, 0.8, 1.2 } },
    &.{ .{ 270, 1, 1.3 }, .{ 700, 0.9, 1.2 } },
};

/// one pull at it: `long` seconds, the strain grows from `from` to `to`
pub fn pull(gpa: Gpa, now: Cue, seed: usize, stuff: Stuff, long: f32, from: f32, to: f32) !Samples {
    return switch (stuff) {
        .gut => stretch(gpa, now, seed, long, from, to),
        .wire => rattle(gpa, now, seed, long, from, to),
    };
}

// wet through: nothing of it is sharp
fn damp(now: Cue) f32 {
    return now.of(.{ 2700, 2250, 1750 });
}

fn stretch(gpa: Gpa, now: Cue, seed: usize, long: f32, from: f32, to: f32) !Samples {
    const l = now.level - 1;
    var modes: [4]Mode = undefined;
    for (skins[l], modes[0..skins[l].len]) |skin, *mode| {
        mode.* = .{ skin[0] * (0.65 + 1.0 * to), skin[1], skin[2] * 0.36 };
    }
    const swell: Curve = &.{
        .{ 0, 0.08 + 0.25 * from },
        .{ long * 0.55, 0.45 + 0.2 * to },
        .{ long * 0.92, 1 },
        .{ long, 0.3 },
    };
    const slips = try grist.grind(
        gpa,
        seed,
        long,
        &.{ .{ 0, 60 + 120 * from }, .{ long, 120 + 330 * to } },
        0.85,
        modes[0..skins[l].len],
        swell,
    );
    const wet = try filth.drag(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, 0.3 + 0.3 * from }, .{ long * 0.9, 0.7 + 0.7 * to }, .{ long, 0.3 } },
        now.of(.{ 1500, 1050, 700 }),
        0.7,
        hides[l],
    );
    // fibres go in it already, more the nearer the end
    const fibres = try filth.rend(
        gpa,
        seed + 2,
        long,
        &.{.{ 0, 640 }},
        &.{
            .{ 0, now.of(.{ 1100, 800, 560 }) * (0.8 + from) },
            .{ long, now.of(.{ 1500, 1150, 820 }) * (0.8 + 1.4 * to) },
        },
        1.3,
        &.{ .{ 0, 0.05 }, .{ long * 0.6, 0.25 * to }, .{ long * 0.95, to }, .{ long, 0.2 } },
    );
    const all = try matter.sum(gpa, &.{
        .{ slips, 0, 0.85 },
        .{ wet, 0, 0.55 },
        .{ fibres, 0, 0.25 + 0.5 * to },
    });
    matter.muffle(all, &.{ .{ 0, damp(now) * 0.8 }, .{ long, damp(now) * (0.8 + 1.1 * to) } });
    return all;
}

/// a strand parts: a dry crack, then its end sings for an instant in lines that fit no chord
pub fn strand(gpa: Gpa, seed: usize, hz: f32, ring: f32) !Samples {
    var rng = filth.rng_of(seed);
    var modes: [6]Mode = undefined;
    for (&modes, [_]f32{ 1, 1.47, 2.09, 2.83, 3.71, 4.9 }, 0..) |*mode, way, k| {
        const own = hz * way * (0.94 + 0.12 * signal.chance(&rng));
        mode.* = .{ own, 1 - 0.08 * filth.num(k), ring / (1 + 0.45 * filth.num(k)) };
    }
    const sung = try grist.struck(gpa, ring * 1.3 + 0.01, &modes, 0.00025);
    const crack = try grist.bite(gpa, seed + 9, hz * 2.6, 0.007);
    return matter.sum(gpa, &.{ .{ sung, 0, 0.75 }, .{ crack, 0, 0.8 } });
}

/// one cable knocks on another or on the ground: rubber over copper
pub fn knock(gpa: Gpa, seed: usize, low: f32, dry: f32) !Samples {
    var rng = filth.rng_of(seed);
    const own = low * (0.8 + 0.5 * signal.chance(&rng));
    const body = try grist.struck(gpa, 0.1, &.{
        .{ own, 1, 0.05 },
        .{ own * 2.37, 0.9, 0.032 },
        .{ own * 4.61, 0.7, 0.018 },
        .{ own * 7.9, 0.4, 0.009 },
    }, 0.0016);
    const edge = try grist.bite(gpa, seed + 5, own * 6, 0.009);
    return matter.sum(gpa, &.{ .{ body, 0, 0.8 }, .{ edge, 0, dry } });
}

const cables = [3]f32{ 420, 330, 235 };

fn rattle(gpa: Gpa, now: Cue, seed: usize, long: f32, from: f32, to: f32) !Samples {
    const l = now.level - 1;
    const low = cables[l];
    const out = try signal.silence(gpa, long + 0.05);
    var rng = filth.rng_of(seed);
    // the strands rub in their sleeve
    const rub = try filth.crumbs(
        gpa,
        seed,
        long,
        &.{ .{ 0, 700 }, .{ long, 900 + 900 * to } },
        now.of(.{ 1500, 1000, 720 }) * (0.8 + 0.4 * to),
        now.of(.{ 4300, 5200, 3300 }),
        now.of(.{ 0.004, 0.003, 0.006 }),
        &.{ .{ 0, 0.15 + 0.2 * from }, .{ long * 0.92, 0.5 + 0.5 * to }, .{ long, 0.1 } },
    );
    signal.add(out, rub, 0, 0.55);
    var when: f32 = 0.004;
    var k: usize = 0;
    while (when < long) : (k += 1) {
        const near = from + (to - from) * when / long;
        const one = try knock(gpa, seed + 20 + k, low * (0.9 + 0.7 * near), 0.7);
        signal.add(out, one, when, (0.3 + 0.5 * near) * (0.5 + 0.5 * signal.chance(&rng)));
        when += 0.034 + 0.085 * signal.chance(&rng) * (1.3 - near);
    }
    // the first strands go before the rest
    if (to > 0.55) {
        const count: usize = if (to > 0.9) 2 else 1;
        for (0..count) |n| {
            const late = long * (0.35 + 0.4 * filth.num(n) + 0.15 * signal.chance(&rng));
            const hz = now.of(.{ 1150, 860, 610 }) * (0.8 + 0.5 * signal.chance(&rng));
            const one = try strand(gpa, seed + 70 + n, hz, 0.06);
            signal.add(out, one, late, 0.45 + 0.3 * filth.num(n));
        }
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.002, 0.008);
    return out;
}

/// how a set tears it: seconds the tear runs before it is off, its weight, what lies on top
pub const Tear = struct { lead: f32, low: f32, bright: f32, flap: f32, more: []const Part = &.{} };

/// it gives: the tear runs up to the cue and is off there, that is the loudest
pub fn gives(track: *Track, now: Cue, stuff: Stuff, how: Tear, share: f32) !void {
    const gpa = track.gpa;
    var parts: std.ArrayList(Part) = .empty;
    switch (stuff) {
        .gut => try torn(gpa, &parts, now, how),
        .wire => try unplugged(gpa, &parts, now, how),
    }
    for (how.more) |part| try parts.append(gpa, .{ part[0], part[1] + how.lead, part[2] });
    const all = try matter.sum(gpa, parts.items);
    const wet = damp(now) * how.bright / 1000;
    if (stuff == .gut) matter.muffle(all, &.{
        .{ 0, wet * 0.8 },
        .{ how.lead, wet * 1.5 },
        .{ how.lead + 0.05, wet },
    });
    const dense = grist.press(all, if (stuff == .gut) 2 else 3);
    try track.play(dense, 0, share, 0);
}

fn torn(gpa: Gpa, parts: *std.ArrayList(Part), now: Cue, how: Tear) !void {
    const l = now.level - 1;
    const seed = filth.take(now);
    const lead = how.lead;
    const low = how.low * now.of(.{ 1.2, 1, 0.8 });
    const bright = how.bright * now.of(.{ 1.3, 1, 0.72 });
    // thick: it gets louder and wider until it is through
    try parts.append(gpa, .{ try filth.rend(
        gpa,
        seed,
        lead + 0.02,
        &.{ .{ 0, 640 }, .{ lead, 1500 } },
        &.{ .{ 0, bright * 0.75 }, .{ lead, bright } },
        0.9,
        &.{ .{ 0, 0.15 }, .{ lead * 0.6, 0.45 }, .{ lead, 1 }, .{ lead + 0.02, 0.2 } },
    ), 0, 0.5 });
    // the pop: what it hung on is hollow now
    try parts.append(gpa, .{ try grist.struck(gpa, 0.26, &.{
        .{ low, 1, 0.17 },
        .{ low * 2.31, 1, 0.12 },
        .{ low * 3.83, 0.8, 0.07 },
        .{ low * 6.1, 0.6, 0.035 },
    }, 0.0024), lead, 1.05 });
    const snaps = try filth.snap(gpa, seed + 1, skins[l], 3 + l, how.flap);
    try parts.append(gpa, .{ snaps, lead, 0.75 });
    try parts.append(gpa, .{
        try filth.slap(gpa, seed + 2, low * 1.7, bright * 2.4, 0.012, 3 + l),
        lead,
        0.75,
    });
    // the wet that comes after it
    const long = now.of(.{ 0.16, 0.2, 0.26 });
    try parts.append(gpa, .{ try filth.drag(
        gpa,
        seed + 3,
        long,
        &.{ .{ 0, 1.5 }, .{ long * 0.4, 0.9 }, .{ long, 0.3 } },
        bright * 0.9,
        0.8,
        hides[l],
    ), lead + 0.015, 0.4 });
}

fn unplugged(gpa: Gpa, parts: *std.ArrayList(Part), now: Cue, how: Tear) !void {
    const l = now.level - 1;
    const seed = filth.take(now);
    const lead = how.lead;
    const low = how.low * now.of(.{ 1.55, 1.25, 1 });
    // one by one, never evenly
    for ([_]f32{ 0, 0.52, 0.81 }, [_]f32{ 1.1, 0.78, 1.32 }, 0..) |share, way, k| {
        const hz = now.of(.{ 1100, 830, 600 }) * way;
        const one = try strand(gpa, seed + k, hz, 0.055);
        try parts.append(gpa, .{ one, lead * share, 0.3 + 0.12 * filth.num(k) });
    }
    // the socket comes out of its plate
    const plate = try grist.struck(gpa, 0.34, &.{
        .{ low, 1, 0.16 },
        .{ low * 2.42, 1, 0.13 },
        .{ low * 4.73, 0.9, 0.1 },
        .{ low * 7.61, 0.7, 0.07 },
        .{ low * 11.3, 0.6, 0.045 },
        .{ low * 17.9, 0.4, 0.025 },
    }, 0.0012);
    try parts.append(gpa, .{ plate, lead, 1.2 });
    try parts.append(gpa, .{ try grist.bite(gpa, seed + 8, how.bright * 2.2, 0.03), lead, 0.8 });
    try parts.append(gpa, .{ try filth.thud(gpa, low * 0.9, 0.2, 0.0024), lead, 0.9 });
    // screws and splinters of plastic
    const long = now.of(.{ 0.16, 0.22, 0.28 });
    try parts.append(gpa, .{ try filth.crumbs(
        gpa,
        seed + 10,
        long,
        &.{ .{ 0, 1400 }, .{ long, 640 } },
        now.of(.{ 1500, 1100, 800 }),
        now.of(.{ 4600, 4800, 3600 }),
        0.006,
        &.{ .{ 0, 0.9 }, .{ long * 0.3, 0.35 }, .{ long, 0.03 } },
    ), lead + 0.004, 0.5 });
    const last = try strand(gpa, seed + 14, now.of(.{ 950, 720, 520 }), 0.06);
    try parts.append(gpa, .{ last, lead + 0.045 + 0.02 * filth.num(l), 0.35 });
}

/// boots or paws in the turf: weight, then earth and roots
pub fn tread(gpa: Gpa, now: Cue, seed: usize, low: f32, grit: f32) !Samples {
    const weight = try filth.thud(gpa, low, 0.13, 0.005);
    const earth = try filth.crumbs(
        gpa,
        seed,
        0.12,
        &.{.{ 0, 900 }},
        now.of(.{ 700, 560, 420 }),
        now.of(.{ 2900, 2500, 1900 }),
        0.004,
        &.{ .{ 0, 1 }, .{ 0.03, 0.5 }, .{ 0.12, 0 } },
    );
    return matter.sum(gpa, &.{ .{ weight, 0, 1 }, .{ earth, 0.003, grit } });
}
