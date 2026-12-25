//! the berserker's sounds as code, the torn throat: a man far past pain, an arm less a tear more

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Gorge = @import("engine:audio/made/Gorge.zig");
const Track = @import("../form/wolf/Track.zig");
const grist = @import("../form/wolf/grist.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;

// _1 whole to _4: how many arms he took off himself
pub const berserker_notice = Deed.made(notice, 0.36, 0.225, .{ .seed = 9 });
pub const berserker_raise_1 = Deed.made(raise, 0.343, 0.45, .{ .seed = 13 });
pub const berserker_raise_2 = Deed.made(raise, 0.343, 0.45, .{ .seed = 53, .gone = 1 });
pub const berserker_raise_3 = Deed.made(raise, 0.343, 0.45, .{ .seed = 88, .gone = 2 });
pub const berserker_lifts = Deed.made(raise, 0.68, 0.45, .{ .seed = 304, .gone = 3, .nth = 1 });
pub const berserker_axe = Deed.made(axe, 0.26, 0.27, .{ .seed = 66 });
pub const berserker_axe_b = Deed.made(axe, 0.28191, 0.27, .{ .seed = 101, .nth = 1 });
pub const berserker_axe_c = Deed.made(axe, 0.24684, 0.27, .{ .seed = 135, .nth = 2 });
pub const berserker_roar_1 = Deed.made(roar, 0.43, 0.243, .{ .seed = 66 });
pub const berserker_roar_1_b = Deed.made(roar, 0.43, 0.243, .{ .seed = 101, .nth = 1 });
pub const berserker_roar_1_c = Deed.made(roar, 0.43, 0.243, .{ .seed = 135, .nth = 2 });
pub const berserker_roar_2 = Deed.made(roar, 0.43, 0.243, .{ .seed = 211, .gone = 1, .nth = 3 });
pub const berserker_roar_2_b = Deed.made(roar, 0.43, 0.243, .{ .seed = 246, .gone = 1, .nth = 1 });
pub const berserker_roar_3 = Deed.made(roar, 0.43, 0.243, .{ .seed = 280, .gone = 2 });
pub const berserker_roar_3_b = Deed.made(roar, 0.43, 0.243, .{ .seed = 319, .gone = 2, .nth = 2 });
pub const berserker_drags_1 = Deed.made(drags_in, 0.24, 0.077, .{ .seed = 66 });
pub const berserker_drags_2 = Deed.made(drags_in, 0.24, 0.077, .{ .seed = 211, .gone = 1 });
pub const berserker_drags_3 = Deed.made(drags_in, 0.24, 0.077, .{ .seed = 280, .gone = 2 });
pub const berserker_hacks_1 = Deed.made(hacks, 0.83, 0.45, .{ .seed = 29 });
pub const berserker_hacks_2 = Deed.made(hacks, 0.83, 0.45, .{ .seed = 175, .gone = 1 });
pub const berserker_hacks_3 = Deed.made(hacks, 0.83, 0.45, .{ .seed = 240, .gone = 2 });
pub const berserker_arm = Deed.made(arm, 0.2, 0.162, .{ .seed = 1 });
pub const berserker_step = Deed.made(step, 0.16, 0.09, .{ .seed = 7 });
pub const berserker_step_b = Deed.made(step, 0.16, 0.09, .{ .seed = 87 });
pub const berserker_slips_1 = Deed.made(slips, 0.15, 0.144, .{ .seed = 7 });
pub const berserker_slips_2 = Deed.made(slips, 0.15, 0.144, .{ .seed = 38, .gone = 1 });
pub const berserker_slips_3 = Deed.made(slips, 0.15, 0.144, .{ .seed = 69, .gone = 2 });
pub const berserker_slips_4 = Deed.made(slips, 0.15, 0.144, .{ .seed = 100, .gone = 3 });
pub const berserker_back = Deed.made(back, 0.5, 0.315, .{ .seed = 1 });
pub const berserker_breathes = Deed.made(breathes, 0.27, 0.117, .{ .seed = 102 });
pub const berserker_breathes_b = Deed.made(breathes, 0.27, 0.117, .{ .seed = 136 });
pub const berserker_death = Deed.made(death, 1.56, 0.45, .{ .seed = 319 });

// a big man, never a beast: 0.17 metres is a grown one
const neck = 0.215;

// what an arm leaves of it
const Rag = struct {
    // a second fold that no longer keeps up: octaves, then two notes, then none
    even: f32,
    wild: f32,
    slap: f32,
    wet: f32,
    breath: f32,
    // how far over his own note he is driven
    up: f32,

    // at the top of it no throat holds a line
    fn torn(self: Rag) Rag {
        var more = self;
        more.even = @max(self.even - 0.16, 0.4);
        more.wild = self.wild * 1.3 + 0.2;
        more.slap = 0.9;
        return more;
    }
};
const rags = [_]Rag{
    .{ .even = 0.7, .wild = 0.12, .slap = 0.6, .wet = 0, .breath = 0.06, .up = 1 },
    .{ .even = 0.54, .wild = 0.2, .slap = 0.75, .wet = 0.12, .breath = 0.14, .up = 1.22 },
    .{ .even = 0.45, .wild = 0.3, .slap = 0.85, .wet = 0.3, .breath = 0.3, .up = 1.45 },
    .{ .even = 0.36, .wild = 0.42, .slap = 0.9, .wet = 0.6, .breath = 1.1, .up = 1.2 },
};

// a rag gives less for the same breath
fn louder(gone: usize) f32 {
    return 1 + 0.18 * @as(f32, @floatFromInt(gone));
}

const Cry = struct {
    seconds: f32,
    seed: usize,
    rag: Rag,
    hz: Curve,
    vol: Curve,
    lungs: f32 = 3,
    open: Curve = &.{ .{ 0, 0.25 }, .{ 0.05, 1 } },
    hump: f32 = 0.27,
    tight: f32 = 0.55,
    bright: f32 = 3600,
};

fn cry(gpa: Gpa, what: Cry) !Samples {
    const rag = what.rag;
    const long = what.seconds;
    const throat: Gorge = .{
        .seconds = long,
        .length = neck,
        .seed = what.seed,
        .hz = what.hz,
        .vol = what.vol,
        .lungs = &.{ .{ 0, what.lungs * 0.7 }, .{ 0.05, what.lungs }, .{ long, what.lungs * 0.6 } },
        .even = &.{ .{ 0, rag.even }, .{ long, rag.even * 0.86 } },
        .wild = &.{ .{ 0, rag.wild * 0.6 }, .{ long * 0.4, rag.wild }, .{ long, rag.wild * 1.3 } },
        .open = what.open,
        .hump = &.{.{ 0, what.hump }},
        .tight = &.{.{ 0, what.tight }},
        .slap = &.{.{ 0, rag.slap }},
        .slap_hz = &.{ .{ 0, 88 }, .{ long * 0.5, 71 }, .{ long, 44 } },
        .wet = &.{ .{ 0, rag.wet * 0.4 }, .{ long, rag.wet } },
        .breath = &.{.{ 0, rag.breath }},
        .bright = what.bright,
        .chest = 0.1,
    };
    return throat.render(gpa);
}

// he hawks it up from far back, three times, each higher and further forward; never an open ha,
// that would laugh, then his mouth stands open and nothing comes; `nth` 1: under the axe he cannot
// hold any more, slower
fn raise(gpa: Gpa, take: Deed) !Samples {
    const gone = take.gone;
    const at: [3]f32 = if (take.nth == 1) .{ 0, 0.37, 0.6 } else .{ 0, 0.163, 0.263 };
    const track: Track = try .init(gpa, at[2] + 0.08);
    for (at, [_]f32{ 0, 0.5, 1 }, 0..) |start, up, k| {
        const next = if (k < 2) at[k + 1] - start else 0.085;
        const long = @min(next * 0.92, 0.12);
        const hz = (142 + 74 * up) * rags[gone].up;
        const bark = try cry(gpa, .{
            .seconds = long,
            .seed = take.seed + k,
            .rag = rags[gone].torn(),
            .hz = &.{ .{ 0, hz * 0.8 }, .{ 0.02, hz }, .{ long, hz * 0.86 } },
            .vol = &.{ .{ 0, 0 }, .{ 0.012, 1 }, .{ long * 0.6, 0.7 }, .{ long, 0 } },
            .lungs = 2.6,
            .open = &.{ .{ 0, 0.06 }, .{ long * 0.7, 0.12 + 0.3 * up } },
            .hump = 0.62 - 0.3 * up,
            .tight = 0.86,
            .bright = 1900 + 700 * up,
        });
        try track.speak(bark, start, (0.38 + 0.13 * up) * louder(gone), 0);
    }
    return track.done();
}

fn axe(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    // the air he cut comes down with it
    const air_hz: Curve = &.{ .{ 0, 900 }, .{ 0.03, 420 }, .{ 0.2, 180 } };
    const air = try matter.rush(gpa, seed, 0.2, air_hz, 0.8, &.{
        .{ 0, 1 }, .{ 0.04, 0.6 }, .{ 0.2, 0 },
    });
    const ground = try grist.struck(gpa, 0.26, &.{
        .{ 64, 1, 0.2 }, .{ 101, 0.8, 0.13 }, .{ 187, 0.5, 0.06 },
    }, 0.004);
    const bites = try grist.bite(gpa, seed, 1500, 0.024);
    const all = try matter.sum(gpa, &.{ .{ ground, 0, 1 }, .{ air, 0, 0.6 }, .{ bites, 0, 0.6 } });
    return finished(gpa, grist.press(all, 1.6), semitones[take.nth]);
}

// each time another line: up and held, down from the top, two in one, a wave
fn roar(gpa: Gpa, take: Deed) !Samples {
    const long = 0.43;
    const rag = rags[take.gone];
    const own = 172 * rag.up;
    const lines = [_]Curve{
        &.{
            .{ 0, own * 0.8 },
            .{ 0.07, own * 1.35 },
            .{ long * 0.6, own * 1.25 },
            .{ long, own * 0.7 },
        },
        &.{ .{ 0, own * 1.7 }, .{ 0.1, own * 1.45 }, .{ long * 0.7, own }, .{ long, own * 0.6 } },
        &.{
            .{ 0, own },
            .{ 0.05, own * 1.3 },
            .{ long * 0.45, own * 1.1 },
            .{ long * 0.5, own * 1.8 },
            .{ long, own * 1.2 },
        },
        &.{
            .{ 0, own * 1.2 },
            .{ long * 0.3, own * 0.9 },
            .{ long * 0.65, own * 1.6 },
            .{ long, own * 0.8 },
        },
    };
    const holes = [_]Curve{
        &.{ .{ 0, 0 }, .{ 0.012, 1 }, .{ long * 0.85, 0.95 }, .{ long, 0 } },
        &.{
            .{ 0, 0 },
            .{ 0.012, 1 },
            .{ long * 0.48, 0.8 },
            .{ long * 0.55, 0.1 },
            .{ long * 0.63, 0.7 },
            .{ long, 0 },
        },
        &.{
            .{ 0, 0 },
            .{ 0.012, 1 },
            .{ long * 0.27, 0.9 },
            .{ long * 0.33, 0.04 },
            .{ long * 0.42, 0.8 },
            .{ long * 0.62, 0.6 },
            .{ long * 0.67, 0.03 },
            .{ long * 0.76, 0.5 },
            .{ long, 0 },
        },
    };
    // the more it is torn the more often it fails
    const failing = @as(usize, @intFromBool(rag.wet > 0)) + @intFromBool(rag.wet > 0.2);
    return spoken(gpa, try cry(gpa, .{
        .seconds = long,
        .seed = take.seed,
        .rag = rag,
        .hz = lines[take.nth],
        .vol = holes[failing],
        .lungs = 3.4,
    }), louder(take.gone));
}

// he drags the air back in over the raw place, against folds that will not open
fn drags_in(gpa: Gpa, take: Deed) !Samples {
    const long = 0.24;
    const rag = rags[take.gone];
    const throat: Gorge = .{
        .seconds = long,
        .length = neck * 0.9,
        .seed = take.seed,
        .hz = &.{ .{ 0, 190 * rag.up }, .{ long, 290 * rag.up } },
        .vol = &.{ .{ 0, 0 }, .{ long * 0.7, 1 }, .{ long, 0 } },
        .lungs = &.{.{ 0, 0.8 }},
        .even = &.{.{ 0, 0.42 }},
        .wild = &.{.{ 0, 0.3 }},
        .open = &.{ .{ 0, 0.5 }, .{ long, 0.22 } },
        .hump = &.{.{ 0, 0.62 }},
        .tight = &.{.{ 0, 0.7 }},
        .breath = &.{.{ 0, 1.3 }},
        .slap = &.{.{ 0, 0.6 }},
        .slap_hz = &.{ .{ 0, 36 }, .{ long, 58 } },
        .wet = &.{.{ 0, rag.wet }},
        .bright = 2400,
        .chest = 0,
    };
    return spoken(gpa, try throat.render(gpa), 1);
}

fn hew(gpa: Gpa, seed: usize) !Samples {
    const flesh = try matter.rush(gpa, seed, 0.09, &.{ .{ 0, 1300 }, .{ 0.09, 320 } }, 0.9, &.{
        .{ 0, 1 }, .{ 0.03, 0.5 }, .{ 0.09, 0 },
    });
    const bone = try grist.struck(gpa, 0.12, &.{
        .{ 96, 1, 0.1 }, .{ 341, 0.8, 0.04 }, .{ 798, 0.6, 0.018 }, .{ 1610, 0.4, 0.008 },
    }, 0.0014);
    return grist.press(try matter.sum(gpa, &.{ .{ flesh, 0, 0.8 }, .{ bone, 0, 0.9 } }), 1.5);
}

// it climbs until it breaks; into the hole falls the arm; what goes on after it is another voice
fn hacks(gpa: Gpa, take: Deed) !Samples {
    const before = rags[take.gone];
    const left = rags[take.gone + 1];
    const track: Track = try .init(gpa, 0.83);
    try track.play(try hew(gpa, take.seed), 0, 0.8, 0);
    const top = 330 * before.up;
    const climbs = try cry(gpa, .{
        .seconds = 0.37,
        .seed = take.seed,
        .rag = before.torn(),
        .hz = &.{
            .{ 0, top * 0.7 },
            .{ 0.06, top },
            .{ 0.17, top * 0.94 },
            .{ 0.19, top * 1.22 },
            .{ 0.37, top * 1.12 },
        },
        .vol = &.{ .{ 0, 0 }, .{ 0.015, 0.8 }, .{ 0.2, 1 }, .{ 0.35, 0.9 }, .{ 0.37, 0 } },
        .lungs = 4,
        .bright = 4200,
    });
    try track.speak(climbs, 0.02, 1, 0);
    const rest = 0.36;
    const rags_of_it = try cry(gpa, .{
        .seconds = rest,
        .seed = take.seed + 1,
        .rag = left,
        .hz = &.{ .{ 0, 205 * left.up }, .{ 0.06, 150 * left.up }, .{ rest, 96 * left.up } },
        .vol = &.{ .{ 0, 0 }, .{ 0.03, 1 }, .{ rest * 0.6, 0.6 }, .{ rest, 0 } },
        .lungs = 2.4,
        .open = &.{ .{ 0, 0.7 }, .{ rest, 0.3 } },
        .bright = 2700,
    });
    try track.speak(rags_of_it, 0.47, 0.42, 0);
    return track.done();
}

// what he took off himself comes down in the grass
fn arm(gpa: Gpa, _: Deed) !Samples {
    return finished(gpa, try grist.struck(gpa, 0.2, &.{
        .{ 92, 1, 0.13 }, .{ 171, 0.8, 0.07 }, .{ 396, 0.4, 0.03 }, .{ 1140, 0.2, 0.02 },
    }, 0.004), 0);
}

// all of it at once, and it goes: from a man's voice to a rag to wind; two more go through it and
// find nothing there to sound
fn death(gpa: Gpa, take: Deed) !Samples {
    const track: Track = try .init(gpa, 1.56);
    try track.play(try hew(gpa, take.seed), 0, 0.7, 0);
    const throat: Gorge = .{
        .seconds = 0.9,
        .length = neck,
        .seed = 3,
        .hz = &.{ .{ 0, 230 }, .{ 0.12, 455 }, .{ 0.34, 400 }, .{ 0.5, 250 }, .{ 0.9, 120 } },
        .vol = &.{
            .{ 0, 0 }, .{ 0.015, 0.9 }, .{ 0.3, 1 }, .{ 0.42, 0.75 }, .{ 0.6, 0.4 }, .{ 0.9, 0 },
        },
        .lungs = &.{ .{ 0, 4 }, .{ 0.35, 3.6 }, .{ 0.6, 1.3 }, .{ 0.9, 0.6 } },
        .even = &.{ .{ 0, 0.52 }, .{ 0.25, 0.42 }, .{ 0.6, 0.34 } },
        .wild = &.{ .{ 0, 0.34 }, .{ 0.25, 0.5 }, .{ 0.6, 0.55 } },
        .open = &.{ .{ 0, 0.3 }, .{ 0.05, 1 }, .{ 0.5, 0.9 }, .{ 0.9, 0.4 } },
        .hump = &.{.{ 0, 0.26 }},
        .tight = &.{.{ 0, 0.5 }},
        .slap = &.{ .{ 0, 0.85 }, .{ 0.9, 1 } },
        .slap_hz = &.{ .{ 0, 85 }, .{ 0.4, 56 }, .{ 0.9, 21 } },
        .wet = &.{ .{ 0, 0 }, .{ 0.4, 0.4 }, .{ 0.9, 0.9 } },
        .breath = &.{ .{ 0, 0.1 }, .{ 0.45, 0.8 }, .{ 0.9, 2.5 } },
        .bright = 4200,
        .chest = 0.1,
    };
    try track.speak(try throat.render(gpa), 0.02, 1, 0);
    try track.speak(try wind(gpa, 102, 0.27), 1.02, 0.26, 0);
    try track.speak(try wind(gpa, 136, 0.2), 1.36, 0.17, 0);
    return track.done();
}

fn wind(gpa: Gpa, seed: u32, long: f32) !Samples {
    const throat: Gorge = .{
        .seconds = long,
        .length = neck,
        .seed = seed,
        .hz = &.{.{ 0, 88 }},
        .vol = &.{ .{ 0, 0 }, .{ long * 0.3, 1 }, .{ long, 0 } },
        .lungs = &.{.{ 0, 0.5 }},
        .even = &.{.{ 0, 0.34 }},
        .wild = &.{.{ 0, 0.45 }},
        .open = &.{ .{ 0, 0.6 }, .{ long, 0.35 } },
        .breath = &.{.{ 0, 3 }},
        .slap = &.{.{ 0, 1 }},
        .slap_hz = &.{ .{ 0, 29 }, .{ long, 16 } },
        .wet = &.{.{ 0, 0.8 }},
        .bright = 2000,
        .chest = 0,
    };
    return throat.render(gpa);
}

// on his back, his ribs go once more
fn breathes(gpa: Gpa, take: Deed) !Samples {
    return spoken(gpa, try wind(gpa, take.seed, 0.27), 1);
}

fn back(gpa: Gpa, _: Deed) !Samples {
    const falls = try grist.struck(gpa, 0.5, &.{
        .{ 83, 1, 0.16 }, .{ 137, 0.9, 0.12 }, .{ 229, 0.7, 0.07 }, .{ 412, 0.4, 0.03 },
    }, 0.005);
    return finished(gpa, grist.press(falls, 1.5), 0);
}

fn step(gpa: Gpa, take: Deed) !Samples {
    const heel = try grist.struck(gpa, 0.16, &.{ .{ 86, 1, 0.1 }, .{ 152, 0.6, 0.06 } }, 0.006);
    const grass = try matter.rush(gpa, take.seed, 0.1, &.{ .{ 0, 700 }, .{ 0.1, 380 } }, 0.8, &.{
        .{ 0, 0.2 }, .{ 0.02, 1 }, .{ 0.1, 0 },
    });
    const all = try matter.sum(gpa, &.{ .{ heel, 0, 0.8 }, .{ grass, 0, 0.4 } });
    return finished(gpa, all, 0);
}

// under a weight, under a blow a little of the voice gets out
fn slips(gpa: Gpa, take: Deed) !Samples {
    return spoken(gpa, try cry(gpa, .{
        .seconds = 0.15,
        .seed = take.seed,
        .rag = rags[take.gone],
        .hz = &.{ .{ 0, 118 }, .{ 0.15, 92 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.02, 1 }, .{ 0.15, 0 } },
        .lungs = 1.4,
        .open = &.{.{ 0, 0.14 }},
        .bright = 1500,
    }), 1);
}

// it starts far down in him, his mouth still shut
fn notice(gpa: Gpa, take: Deed) !Samples {
    const long = 0.36;
    return spoken(gpa, try cry(gpa, .{
        .seconds = long,
        .seed = take.seed,
        .rag = rags[0].torn(),
        .hz = &.{ .{ 0, 84 }, .{ 0.2, 128 }, .{ long, 150 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.08, 0.5 }, .{ 0.26, 1 }, .{ long, 0 } },
        .lungs = 1.9,
        .open = &.{ .{ 0, 0.05 }, .{ long, 0.2 } },
        .hump = 0.55,
        .tight = 0.8,
        .bright = 1800,
    }), 1);
}

fn finished(gpa: Gpa, part: Samples, up: f32) !Samples {
    const long = signal.seconds_at(part.len) / std.math.pow(f32, 2, up / 12);
    const track: Track = try .init(gpa, long);
    try track.play(part, 0, 1, up);
    return track.done();
}

fn spoken(gpa: Gpa, part: Samples, share: f32) !Samples {
    const track: Track = try .init(gpa, signal.seconds_at(part.len));
    try track.speak(part, 0, share, 0);
    return track.done();
}

// no two blows on one note
const semitones = [_]f32{ 0, -1.4, 0.9 };
