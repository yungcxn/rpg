//! the cobra's sounds as code, the spine: dry bones under her flesh, more the angrier, no voice

const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const std = @import("std");
const Gpa = std.mem.Allocator;

const Made = layered.Made;
const Samples = signal.Samples;
const Curve = Throat.Curve;

// _1 whole to _4 bare: how many of her skins are gone
pub const cobra_swell_1: Made = .of(0.41667, swell, .{ 1, 0 });
pub const cobra_swell_2: Made = .of(0.41667, swell, .{ 27, 1 });
pub const cobra_swell_3: Made = .of(0.41667, swell, .{ 57, 2 });
pub const cobra_swell_4: Made = .of(0.41667, swell, .{ 57, 3 });
pub const cobra_spit: Made = .of(0.29, spit, .{ 11, 0 });
pub const cobra_spit_b: Made = .of(0.29, spit, .{ 37, 2 });
pub const cobra_splash: Made = .of(0.81, splash, .{ 25, 148 });
pub const cobra_splash_b: Made = .of(0.81, splash, .{ 51, 187 });
pub const cobra_splash_c: Made = .of(0.81, splash, .{ 81, 236 });
pub const cobra_gash: Made = .of(0.2, gash, .{ 90, .{ 0.018, 0.05, 0.095 } });
pub const cobra_gash_b: Made = .of(0.2, gash, .{ 102, .{ 0.012, 0.031, 0.043 } });
pub const cobra_coil_1: Made = .of(0.235, coil, .{ 111, 0 });
pub const cobra_coil_2: Made = .of(0.235, coil, .{ 145, 1 });
pub const cobra_coil_3: Made = .of(0.235, coil, .{ 309, 2 });
pub const cobra_coil_4: Made = .of(0.235, coil, .{ 309, 3 });
pub const cobra_strike: Made = .of(0.26, strike, .{ 124, 0.17, 1 });
pub const cobra_strike_b: Made = .of(0.21, strike, .{ 155, 0.12, 1 });
pub const cobra_strike_bare: Made = .of(0.32, strike, .{ 315, 0.23, 3 });
pub const cobra_strike_bare_b: Made = .of(0.21, strike, .{ 155, 0.12, 3 });
pub const cobra_glide_1: Made = .of(0.36, glide, .{ 171, 0 });
pub const cobra_glide_2: Made = .of(0.36, glide, .{ 232, 1 });
pub const cobra_glide_3: Made = .of(0.36, glide, .{ 331, 2 });
pub const cobra_glide_4: Made = .of(0.36, glide, .{ 355, 3 });
pub const cobra_eaten_1: Made = .of(0.29, eaten, .{ 208, 0 });
pub const cobra_eaten_2: Made = .of(0.29, eaten, .{ 285, 1 });
pub const cobra_eaten_3: Made = .of(0.29, eaten, .{ 372, 2 });
pub const cobra_shed_1: Made = .of(0.406, shed, .{ 217, 1 });
pub const cobra_shed_2: Made = .of(0.556, shed, .{ 294, 2 });
pub const cobra_shed_3: Made = .of(0.956, shed, .{ 381, 3 });
pub const cobra_bare: Made = .of(0.6, bare, .{397});
pub const cobra_bare_b: Made = .of(0.6, bare, .{398});
pub const cobra_death: Made = .of(1.15, death, .{});
pub const cobra_sinks: Made = .of(0.2, sinks, .{449});
pub const cobra_sinks_b: Made = .of(0.2, sinks, .{457});
pub const cobra_bones: Made = .of(0.97, bones, .{});

// hz above which her flesh swallows the bones; it lies thinner with each skin gone
const flesh = [_]f32{ 620, 1150, 2300, 9000 };

// one vertebra on the next: hollow, dry, never the same twice; `size` 0 the tail's tip, 1 the neck
fn knock(out: Samples, rng: *Rng, at: f32, size: f32, loud: f32) void {
    const start = signal.samples_in(at);
    if (start >= out.len) return;
    const hz = (1500 - 1010 * size) * (0.92 + 0.16 * signal.chance(rng));
    var modes: [3]signal.Mode = @splat(.{});
    const end = @min(start + signal.samples_in(0.05), out.len);
    for (out[start..end], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const push = if (i == 0) 1 else signal.white(rng) * 0.5 * signal.decay(now, 0.003);
        const body = modes[0].next(push, hz, 0.034) +
            0.55 * modes[1].next(push, hz * 1.83, 0.02) +
            0.3 * modes[2].next(push, hz * 3.17, 0.01);
        sample.* += loud * body;
    }
}

const Run = struct {
    seed: u32,
    seconds: f32,
    // knocks a second, and which bones of her
    each_second: Curve,
    size: Curve,
    // 0 a machine, 1 dice
    uneven: f32,
    vol: Curve,
};

fn run(gpa: Gpa, what: Run) !Samples {
    const out = try signal.silence(gpa, what.seconds);
    var rng: Rng = .init(what.seed *% 69621 +% 7);
    var now: f32 = 0;
    while (now < what.seconds - 0.012) {
        const loud = Throat.at(what.vol, now) * (0.45 + 0.55 * signal.chance(&rng));
        const size = Throat.at(what.size, now) + 0.2 * (signal.chance(&rng) - 0.5);
        knock(out, &rng, now, std.math.clamp(size, 0, 1), loud);
        const astray = 1 + what.uneven * 1.5 * (signal.chance(&rng) - 0.5);
        now += astray / Throat.at(what.each_second, now);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.008);
    return out;
}

fn under(samples: Samples, skins_gone: usize) Samples {
    if (skins_gone < 3) matter.muffle(samples, &.{.{ 0, flesh[skins_gone] }});
    signal.level(samples, 0.9);
    return samples;
}

// she stands up bone by bone: slow, slow, then the last ones run together and lock
fn swell(gpa: Gpa, seed: u32, skins_gone: usize) !Samples {
    const long = 0.41667;
    const up = try run(gpa, .{
        .seed = seed,
        .seconds = long,
        .each_second = &.{ .{ 0, 15 }, .{ long * 0.5, 24 }, .{ long, 74 } },
        .size = &.{ .{ 0, 0.1 }, .{ long, 1 } },
        .uneven = 0.3,
        .vol = &.{ .{ 0, 1 }, .{ long * 0.5, 0.75 }, .{ long, 1 } },
    });
    return signal.scaled(under(up, skins_gone), 0.44);
}

// the neck whips over: one crack, and what flies is only a dry cough of dust and wet
fn spit(gpa: Gpa, seed: u32, skins_gone: usize) !Samples {
    const crack = try matter.struck(gpa, 0.1, &.{
        .{ 356, 1, 0.05 }, .{ 811, 0.9, 0.03 }, .{ 1930, 0.6, 0.014 },
    }, 0.0006);
    const opens: Curve = &.{ .{ 0, 480 }, .{ 0.03, 1250 }, .{ 0.13, 620 } };
    const cough = try matter.rush(gpa, seed, 0.13, opens, 2, &.{
        .{ 0, 0.3 }, .{ 0.02, 1 }, .{ 0.06, 0.3 }, .{ 0.13, 0 },
    });
    const back = try run(gpa, .{
        .seed = seed + 3,
        .seconds = 0.22,
        .each_second = &.{ .{ 0, 40 }, .{ 0.22, 16 } },
        .size = &.{ .{ 0, 0.9 }, .{ 0.22, 0.4 } },
        .uneven = 0.3,
        .vol = &.{ .{ 0, 0.8 }, .{ 0.22, 0.2 } },
    });
    const all = try matter.sum(gpa, &.{
        .{ crack, 0, 0.9 }, .{ cough, 0.004, 0.5 }, .{ under(back, skins_gone), 0.07, 0.4 },
    });
    return signal.scaled(all, 0.46);
}

// what it eats is the turf's chalk: a plop, then grains that crack, one by one
fn splash(gpa: Gpa, seed: usize, hz: f32) !Samples {
    const plop = try matter.struck(gpa, 0.14, &.{ .{ hz, 1, 0.06 }, .{ 433, 0.8, 0.03 } }, 0.003);
    const thins: Curve = &.{ .{ 0, 40 }, .{ 0.2, 20 }, .{ 0.4, 60 }, .{ 0.8, 8 } };
    const cracks = try matter.pieces(gpa, seed, 0.8, thins, 560, 1900, 0.011, &.{
        .{ 0, 0.8 }, .{ 0.2, 0.3 }, .{ 0.4, 1 }, .{ 0.8, 0.3 },
    });
    const all = try matter.sum(gpa, &.{ .{ plop, 0, 0.7 }, .{ cracks, 0.01, 0.8 } });
    return signal.scaled(all, 0.5);
}

// through the flesh onto bone: the blade slides over three of them
fn gash(gpa: Gpa, seed: u32, places: [3]f32) !Samples {
    const meat = try matter.struck(gpa, 0.13, &.{ .{ 121, 1, 0.09 }, .{ 274, 0.5, 0.04 } }, 0.006);
    const spine = try signal.silence(gpa, 0.2);
    var rng: Rng = .init(seed);
    for (places, 0..) |at, k| {
        knock(spine, &rng, at, 0.75 - 0.2 * @as(f32, @floatFromInt(k)), 0.8);
    }
    matter.muffle(spine, &.{.{ 0, 1500 }});
    signal.level(spine, 0.9);
    const all = try matter.sum(gpa, &.{ .{ meat, 0, 0.85 }, .{ spine, 0, 0.5 } });
    return signal.scaled(all, 0.58);
}

// a spring wound up tooth by tooth: three bones a turn, the last turn locks, 0.3 s before she
// strikes
fn coil(gpa: Gpa, seed: u32, skins_gone: usize) !Samples {
    var teeth: [3]matter.Part = undefined;
    for (&teeth, [_]f32{ 0, 0.1, 0.16 }, 0..) |*tooth, at, k| {
        const last = k + 1 == teeth.len;
        const bones_ = try signal.silence(gpa, 0.075);
        var rng: Rng = .init(seed + @as(u32, @intCast(k)));
        const size = 0.35 + 0.25 * @as(f32, @floatFromInt(k));
        knock(bones_, &rng, 0, size, 1);
        knock(bones_, &rng, 0.012, size + 0.1, 0.6);
        if (last) knock(bones_, &rng, 0.022, 1, 1);
        tooth.* = .{ under(bones_, skins_gone), at, if (last) 0.62 else 0.46 };
    }
    return matter.sum(gpa, &teeth);
}

// jaws of bone shut first, then the whole row behind them runs up, neck last, and stops dead
fn strike(gpa: Gpa, seed: u32, long: f32, skins_gone: usize) !Samples {
    const jaws = try matter.struck(gpa, 0.14, &.{
        .{ 271, 0.8, 0.09 }, .{ 742, 1, 0.05 }, .{ 1390, 0.8, 0.026 }, .{ 2650, 0.4, 0.012 },
    }, 0.0005);
    const row = try run(gpa, .{
        .seed = seed,
        .seconds = long,
        .each_second = &.{ .{ 0, 60 }, .{ long, 230 } },
        .size = &.{ .{ 0, 0.1 }, .{ long, 1 } },
        .uneven = 0.2,
        .vol = &.{ .{ 0, 0.5 }, .{ long, 1 } },
    });
    const stops = try signal.silence(gpa, 0.06);
    var rng: Rng = .init(seed);
    knock(stops, &rng, 0, 1, 1);
    signal.level(stops, 0.9);
    return matter.sum(gpa, &.{
        .{ jaws, 0, 0.95 }, .{ under(row, skins_gone), 0.03, 0.7 }, .{ stops, 0.03 + long, 0.75 },
    });
}

// a wave goes along her once a push: neck, belly, tail
fn glide(gpa: Gpa, seed: u32, skins_gone: usize) !Samples {
    const wave = try run(gpa, .{
        .seed = seed,
        .seconds = 0.36,
        .each_second = &.{ .{ 0, 20 }, .{ 0.16, 38 }, .{ 0.36, 24 } },
        .size = &.{ .{ 0, 0.95 }, .{ 0.36, 0.05 } },
        .uneven = 0.35,
        .vol = &.{ .{ 0, 0.3 }, .{ 0.15, 1 }, .{ 0.36, 0.25 } },
    });
    const bends: Curve = &.{ .{ 0, 500 }, .{ 0.16, 800 }, .{ 0.36, 420 } };
    const grass = try matter.rush(gpa, seed + 5, 0.36, bends, 0.8, &.{
        .{ 0, 0 }, .{ 0.14, 1 }, .{ 0.36, 0 },
    });
    const all = try matter.sum(gpa, &.{
        .{ under(wave, skins_gone), 0, 0.8 }, .{ grass, 0, 0.22 },
    });
    return signal.scaled(all, 0.3);
}

// she shakes in the pool: no wave any more, every bone for itself
fn eaten(gpa: Gpa, seed: u32, skins_gone: usize) !Samples {
    const shakes = try run(gpa, .{
        .seed = seed,
        .seconds = 0.29,
        .each_second = &.{ .{ 0, 50 }, .{ 0.29, 105 } },
        .size = &.{.{ 0, 0.5 }},
        .uneven = 1,
        .vol = &.{ .{ 0, 0.4 }, .{ 0.29, 1 } },
    });
    return signal.scaled(under(shakes, skins_gone), 0.5);
}

// flesh drops off and the bones come up out of it: the same rattle, suddenly near
fn shed(gpa: Gpa, seed: u32, skin: usize) !Samples {
    const long = ([_]f32{ 0.4, 0.55, 0.95 })[skin - 1];
    const low = ([_]f32{ 91, 108, 127 })[skin - 1];
    const meat = try matter.struck(gpa, 0.2, &.{ .{ low, 1, 0.15 }, .{ 214, 0.6, 0.07 } }, 0.008);
    const falls = try matter.weight(gpa, 150, 50, 0.3);
    const rattle = try run(gpa, .{
        .seed = seed,
        .seconds = long,
        .each_second = &.{ .{ 0, 130 }, .{ long * 0.4, 60 }, .{ long, 17 } },
        .size = &.{ .{ 0, 0.5 }, .{ long, 0.8 } },
        .uneven = 0.9,
        .vol = &.{ .{ 0, 1 }, .{ long, 0.35 } },
    });
    matter.muffle(rattle, &.{ .{ 0, flesh[skin - 1] }, .{ 0.06, flesh[skin] } });
    signal.level(rattle, 0.9);
    const all = try matter.sum(gpa, &.{
        .{ meat, 0, 0.8 }, .{ falls, 0, 0.3 }, .{ rattle, 0.006, 0.9 },
    });
    return signal.scaled(all, 0.42 + 0.07 * @as(f32, @floatFromInt(skin)));
}

// bones only: she cannot hold still, a shiver, a gap, a shiver
fn bare(gpa: Gpa, seed: u32) !Samples {
    const shiver = try run(gpa, .{
        .seed = seed,
        .seconds = 0.6,
        .each_second = &.{
            .{ 0, 58 }, .{ 0.16, 24 }, .{ 0.26, 64 }, .{ 0.42, 20 }, .{ 0.5, 70 }, .{ 0.6, 40 },
        },
        .size = &.{.{ 0, 0.45 }},
        .uneven = 0.6,
        .vol = &.{
            .{ 0, 1 },     .{ 0.17, 0.12 }, .{ 0.25, 0.9 },
            .{ 0.4, 0.1 }, .{ 0.5, 1 },     .{ 0.6, 0.4 },
        },
    });
    return signal.scaled(shiver, 0.4);
}

// the neck goes bone by bone under the blade, five of them, the last one hollow; then the row
// comes apart, all at once, then each bone where it falls, the skull last
fn death(gpa: Gpa) !Samples {
    const neck = try signal.silence(gpa, 0.2);
    var rng: Rng = .init(5);
    for ([_]f32{ 0, 0.021, 0.037, 0.05, 0.085 }, 0..) |at, k| {
        const size = 0.55 + 0.1 * @as(f32, @floatFromInt(k));
        knock(neck, &rng, at, size, if (k == 0 or k == 4) 1 else 0.6);
    }
    signal.level(neck, 0.95);
    const apart = try run(gpa, .{
        .seed = 90,
        .seconds = 1,
        .each_second = &.{ .{ 0, 230 }, .{ 0.12, 90 }, .{ 0.5, 26 }, .{ 1, 9 } },
        .size = &.{ .{ 0, 0.4 }, .{ 1, 0.8 } },
        .uneven = 1,
        .vol = &.{ .{ 0, 1 }, .{ 0.15, 0.7 }, .{ 1, 0.35 } },
    });
    const cage = try matter.struck(gpa, 0.3, &.{
        .{ 152, 0.8, 0.16 }, .{ 383, 1, 0.09 }, .{ 871, 0.8, 0.04 }, .{ 1720, 0.5, 0.016 },
    }, 0.0008);
    const skull = try matter.struck(gpa, 0.2, &.{
        .{ 233, 1, 0.1 }, .{ 571, 0.7, 0.05 }, .{ 1290, 0.35, 0.02 },
    }, 0.001);
    const row = try matter.sum(gpa, &.{
        .{ apart, 0, 0.9 },    .{ cage, 0, 0.8 },      .{ skull, 0.6, 0.6 },
        .{ skull, 0.76, 0.3 }, .{ skull, 0.85, 0.15 },
    });
    return matter.sum(gpa, &.{ .{ neck, 0, 0.75 }, .{ row, 0.1, 0.95 } });
}

// the pool takes a bone each time: a knock, and the knock again under it
fn sinks(gpa: Gpa, seed: u32) !Samples {
    const bone = try signal.silence(gpa, 0.2);
    var rng: Rng = .init(seed);
    knock(bone, &rng, 0, 0.9, 1);
    knock(bone, &rng, 0.07, 1, 0.8);
    matter.muffle(bone, &.{ .{ 0, 2600 }, .{ 0.06, 420 } });
    signal.level(bone, 0.9);
    return signal.scaled(bone, 0.45);
}

// in the pool they lie down in their row, tail to neck, and the jaw falls shut
fn bones(gpa: Gpa) !Samples {
    const row = try run(gpa, .{
        .seed = 93,
        .seconds = 0.6,
        .each_second = &.{ .{ 0, 34 }, .{ 0.6, 9 } },
        .size = &.{ .{ 0, 0 }, .{ 0.6, 0.9 } },
        .uneven = 0.4,
        .vol = &.{ .{ 0, 0.7 }, .{ 0.6, 1 } },
    });
    const jaw = try signal.silence(gpa, 0.12);
    var rng: Rng = .init(94);
    knock(jaw, &rng, 0, 1, 1);
    knock(jaw, &rng, 0.05, 0.9, 0.4);
    signal.level(jaw, 0.9);
    const all = try matter.sum(gpa, &.{ .{ row, 0, 0.7 }, .{ jaw, 0.85, 0.9 } });
    return signal.scaled(all, 0.3);
}
