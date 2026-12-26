//! the skeleton's sounds as code, hollow marrow: the draught over his bones, a trodden one is a gap

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;
const Part = matter.Part;

// _1 whole to _4: how many of his bones are dust
pub const skeleton_notice = Deed.made(notice, 0.55, 0.4, .{ .seed = 3 });
pub const skeleton_step_1 = Deed.made(step, 0.143, 0.24, .{ .seed = 2 });
pub const skeleton_step_1_b = Deed.made(step, 0.143, 0.24, .{ .seed = 80 });
pub const skeleton_step_2 = Deed.made(step, 0.136, 0.24, .{ .seed = 33, .gone = 1 });
pub const skeleton_step_2_b = Deed.made(step, 0.136, 0.24, .{ .seed = 111, .gone = 1 });
pub const skeleton_step_3 = Deed.made(step, 0.129, 0.24, .{ .seed = 64, .gone = 2 });
pub const skeleton_step_3_b = Deed.made(step, 0.129, 0.24, .{ .seed = 142, .gone = 2 });
pub const skeleton_step_4 = Deed.made(step, 0.122, 0.24, .{ .seed = 95, .gone = 3 });
pub const skeleton_step_4_b = Deed.made(step, 0.122, 0.24, .{ .seed = 173, .gone = 3 });
pub const skeleton_winds_1 = Deed.made(winds, 0.145, 0.36, .{ .seed = 10, .lasts = 0.133 });
pub const skeleton_winds_1_quick = Deed.made(winds, 0.072, 0.5, .{ .seed = 53, .lasts = 0.06 });
pub const skeleton_winds_2 = Deed.made(winds, 0.072, 0.5, .{
    .seed = 146,
    .gone = 1,
    .lasts = 0.06,
});
pub const skeleton_winds_3 = Deed.made(winds, 0.072, 0.5, .{
    .seed = 181,
    .gone = 2,
    .lasts = 0.06,
});
pub const skeleton_winds_4 = Deed.made(winds, 0.072, 0.5, .{
    .seed = 239,
    .gone = 3,
    .lasts = 0.06,
});
pub const skeleton_cuts_1 = Deed.made(cuts, 0.242, 0.74, .{ .seed = 22 });
pub const skeleton_cuts_1_b = Deed.made(cuts, 0.242, 0.74, .{ .seed = 65 });
pub const skeleton_cuts_2 = Deed.made(cuts, 0.242, 0.74, .{ .seed = 155, .gone = 1 });
pub const skeleton_cuts_2_b = Deed.made(cuts, 0.242, 0.74, .{ .seed = 165, .gone = 1 });
pub const skeleton_cuts_3 = Deed.made(cuts, 0.242, 0.74, .{ .seed = 190, .gone = 2 });
pub const skeleton_cuts_3_b = Deed.made(cuts, 0.242, 0.74, .{ .seed = 201, .gone = 2 });
pub const skeleton_bites_1 = Deed.made(bites, 0.185, 0.62, .{ .seed = 170, .gone = 1 });
pub const skeleton_bites_2 = Deed.made(bites, 0.185, 0.62, .{ .seed = 190, .gone = 2 });
pub const skeleton_bites_3 = Deed.made(bites, 0.185, 0.62, .{ .seed = 210, .gone = 3 });
pub const skeleton_jolts_1 = Deed.made(jolts, 0.195, 0.5, .{ .seed = 35 });
pub const skeleton_jolts_2 = Deed.made(jolts, 0.188, 0.5, .{ .seed = 164, .gone = 1 });
pub const skeleton_jolts_3 = Deed.made(jolts, 0.181, 0.5, .{ .seed = 200, .gone = 2 });
pub const skeleton_jolts_1_b = Deed.made(jolts, 0.195, 0.5, .{ .seed = 44 });
pub const skeleton_clatters = Deed.made(clatters, 0.2, 0.42, .{ .seed = 1 });
pub const skeleton_falls_1 = Deed.made(falls, 0.42, 0.55, .{ .seed = 79 });
pub const skeleton_falls_2 = Deed.made(falls, 0.36, 0.55, .{ .seed = 199, .gone = 1 });
pub const skeleton_falls_3 = Deed.made(falls, 0.3, 0.55, .{ .seed = 210, .gone = 2 });
pub const skeleton_heaps = Deed.made(heaps, 0.16, 0.55, .{ .seed = 1 });
pub const skeleton_lands_1 = Deed.made(lands, 0.12, 0.3, .{ .seed = 1 });
pub const skeleton_lands_2 = Deed.made(lands, 0.12, 0.3, .{ .seed = 1, .nth = 1 });
pub const skeleton_lands_3 = Deed.made(lands, 0.12, 0.3, .{ .seed = 1, .nth = 2 });
pub const skeleton_creeps_1 = Deed.made(creeps, 0.075, 0.17, .{ .seed = 89 });
pub const skeleton_creeps_1_near = Deed.made(creeps, 0.075, 0.29, .{ .seed = 209 });
pub const skeleton_creeps_2 = Deed.made(creeps, 0.075, 0.17, .{ .seed = 90, .nth = 1 });
pub const skeleton_creeps_2_near = Deed.made(creeps, 0.075, 0.29, .{ .seed = 210, .nth = 1 });
pub const skeleton_creeps_3 = Deed.made(creeps, 0.075, 0.17, .{ .seed = 91, .nth = 2 });
pub const skeleton_creeps_3_near = Deed.made(creeps, 0.075, 0.29, .{ .seed = 211, .nth = 2 });
pub const skeleton_homes_1 = Deed.made(homes, 0.17, 0.24, .{ .seed = 5 });
pub const skeleton_homes_2 = Deed.made(homes, 0.17, 0.24, .{ .seed = 6, .nth = 1 });
pub const skeleton_homes_3 = Deed.made(homes, 0.17, 0.24, .{ .seed = 7, .nth = 2 });
pub const skeleton_trod_1 = Deed.made(trod, 0.35, 0.66, .{ .seed = 107 });
pub const skeleton_trod_2 = Deed.made(trod, 0.35, 0.66, .{ .seed = 129, .gone = 1 });
pub const skeleton_trod_3 = Deed.made(trod, 0.35, 0.66, .{ .seed = 226, .gone = 2 });
pub const skeleton_rises_1 = Deed.made(rises, 0.52, 0.55, .{ .seed = 132 });
pub const skeleton_rises_2 = Deed.made(rises, 0.52, 0.55, .{ .seed = 160, .gone = 1 });
pub const skeleton_rises_3 = Deed.made(rises, 0.52, 0.55, .{ .seed = 190, .gone = 2 });
pub const skeleton_rises_4 = Deed.made(rises, 0.52, 0.55, .{ .seed = 228, .gone = 3 });
pub const skeleton_death = Deed.made(death, 1.17, 1.0, .{ .seed = 243 });

const ribs = 97;
// the ribs, then what can be lost; no two agree, so it is never a chord
const tubes = [_]f32{ ribs, 131, 187, 263 };

const odds = [_]f32{ 1, 3.04, 5.1, 7.2 };
const louds = [_]f32{ 1, 0.85, 0.5, 0.3 };

// a bone open at one end: the odd partials, wide, more air than note; `bend` how hard it is blown
fn blown(gpa: Gpa, seed: u32, long: f32, hz: f32, bend: Curve, vol: Curve) !Samples {
    const out = try signal.silence(gpa, long);
    var rng: Rng = .init(seed *% 48271 +% 11);
    var rings: [4]signal.Mode = @splat(.{});
    var edge: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const blow = Throat.at(vol, now);
        const air = signal.white(&rng) * blow;
        const pipe = hz * Throat.at(bend, now);
        var body: f32 = 0;
        for (&rings, odds, louds) |*ring, times, loud| {
            body += loud * ring.next(air, pipe * times, 0.034);
        }
        // blown harder the edge is heard, not a higher note
        sample.* = body + edge.next(air, 1700, 0.7).band * blow * 1.7;
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.015);
    return out;
}

// every bone he still has, each a little late
fn all_of(gpa: Gpa, seed: u32, gone: usize, long: f32, bend: Curve, vol: Curve) !Samples {
    var parts: [tubes.len]Part = undefined;
    const left = tubes.len - gone;
    for (tubes[0..left], 0..) |hz, k| {
        const late = 0.007 * @as(f32, @floatFromInt(k));
        const take = seed + @as(u32, @intCast(k));
        parts[k] = .{ try blown(gpa, take, long, hz, bend, vol), late, 0.5 };
    }
    return matter.sum(gpa, parts[0..left]);
}

// thick, open, dead: a long bone laid down, not a click
fn bone(gpa: Gpa, hz: f32, dull: f32) !Samples {
    return matter.struck(gpa, 0.12, &.{
        .{ hz, 1, 0.055 },          .{ hz * 2.71, 0.5, 0.025 }, .{ hz * 4.9, 0.4, 0.012 },
        .{ hz * 11.3, 0.2, 0.006 },
    }, dull);
}

fn step(gpa: Gpa, take: Deed) !Samples {
    const puff = try all_of(gpa, take.seed, take.gone, 0.11, &.{.{ 0, 1 }}, &.{
        .{ 0, 0 }, .{ 0.02, 1 }, .{ 0.11, 0 },
    });
    return matter.sum(gpa, &.{ .{ try bone(gpa, 118, 0.006), 0, 0.7 }, .{ puff, 0.012, 0.5 } });
}

// one gust that fills him and is shut off: then he comes
fn winds(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    const out = try all_of(gpa, take.seed, take.gone, long + 0.03, &.{
        .{ 0, 0.9 }, .{ long, 1 },
    }, &.{
        .{ 0, 0.1 }, .{ long, 1 },
    });
    // all.. take.gone within a hand's breadth of the time to roll
    const end = signal.samples_in(long + 0.012);
    signal.ends(out[0..end], 0.004, 0.006);
    return out[0..end];
}

// his whole arm is a pipe swung round, and it is stopped dead
fn cuts(gpa: Gpa, take: Deed) !Samples {
    const swung = try all_of(gpa, take.seed, take.gone, 0.075, &.{
        .{ 0, 0.85 }, .{ 0.07, 1.2 },
    }, &.{
        .{ 0, 0.2 }, .{ 0.07, 1 }, .{ 0.075, 0 },
    });
    const slap = try matter.struck(gpa, 0.16, &.{
        .{ 263, 1, 0.05 }, .{ 713, 0.9, 0.035 }, .{ 1720, 0.6, 0.014 }, .{ 2650, 0.3, 0.008 },
    }, 0.0005);
    const spits = try blown(gpa, take.seed + 4, 0.17, 340, &.{.{ 0, 1 }}, &.{
        .{ 0, 1 }, .{ 0.17, 0 },
    });
    return matter.sum(gpa, &.{ .{ swung, 0, 0.8 }, .{ slap, 0.07, 1.1 }, .{ spits, 0.072, 0.5 } });
}

// all he has left is his jaw: the teeth meet, and the air between them is bitten off
fn bites(gpa: Gpa, take: Deed) !Samples {
    const drawn = try all_of(gpa, take.seed, take.gone, 0.06, &.{
        .{ 0, 0.8 }, .{ 0.06, 1.15 },
    }, &.{
        .{ 0, 0.2 }, .{ 0.05, 1 }, .{ 0.06, 0 },
    });
    const teeth = try matter.struck(gpa, 0.13, &.{
        .{ 431, 1, 0.045 }, .{ 1174, 0.9, 0.026 }, .{ 2310, 0.5, 0.011 },
    }, 0.0005);
    const spits = try blown(gpa, take.seed + 4, 0.1, 470, &.{.{ 0, 1 }}, &.{
        .{ 0, 1 }, .{ 0.1, 0 },
    });
    return matter.sum(gpa, &.{
        .{ drawn, 0, 0.7 },     .{ teeth, 0.055, 1 }, .{ try bone(gpa, 208, 0.001), 0.062, 0.7 },
        .{ spits, 0.066, 0.4 },
    });
}

// the blow drives the air out of him
fn jolts(gpa: Gpa, take: Deed) !Samples {
    const out = try all_of(gpa, take.seed, take.gone, 0.17, &.{.{ 0, 1 }}, &.{
        .{ 0, 1 }, .{ 0.03, 0.8 }, .{ 0.17, 0 },
    });
    return matter.sum(gpa, &.{ .{ try bone(gpa, 162, 0.0012), 0, 0.9 }, .{ out, 0.004, 0.75 } });
}

// a bone thrown spins: it is blown once each turn, slower as it drops
fn whirrs(gpa: Gpa, seed: u32, hz: f32, long: f32) !Samples {
    const out = try blown(gpa, seed, long, hz, &.{.{ 0, 1 }}, &.{
        .{ 0, 1 }, .{ long * 0.7, 0.6 }, .{ long, 0 },
    });
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i) / long;
        const turn = signal.sine(signal.turn(&phase, 17 - 8 * now));
        sample.* *= 0.12 + 0.88 * @max(turn, 0);
    }
    return out;
}

// the ribs lose their wind, what flies off him whirrs
fn falls(gpa: Gpa, take: Deed) !Samples {
    var parts: [tubes.len]Part = undefined;
    parts[0] = .{ try blown(gpa, take.seed, 0.3, ribs, &.{.{ 0, 1 }}, &.{
        .{ 0, 1 }, .{ 0.3, 0 },
    }), 0, 0.7 };
    const left = tubes.len - take.gone;
    for (tubes[1..left], 1..) |hz, k| {
        const seed = take.seed + @as(u32, @intCast(k)) + 4;
        const late = 0.06 * @as(f32, @floatFromInt(k - 1));
        parts[k] = .{ try whirrs(gpa, seed, hz, 0.3), late, 0.5 };
    }
    return matter.sum(gpa, parts[0..left]);
}

// the trunk is down
fn heaps(gpa: Gpa, _: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.weight(gpa, 110, 64, 0.14), 0, 0.3 },
        .{ try bone(gpa, 143, 0.0024), 0, 0.7 },
        .{ try bone(gpa, 236, 0.0018), 0.04, 0.35 },
    });
}

// `nth` 0 to 2: which of those he still has, each its own pitch, so a gap is heard
fn lands(gpa: Gpa, take: Deed) !Samples {
    return bone(gpa, tubes[1 + take.nth] * 0.9, 0.0022);
}

// a bone drags itself and draws a little air
fn creeps(gpa: Gpa, take: Deed) !Samples {
    const sip = try blown(gpa, take.seed, 0.075, tubes[1 + take.nth], &.{
        .{ 0, 0.86 }, .{ 0.075, 1.04 },
    }, &.{ .{ 0, 0 }, .{ 0.055, 1 }, .{ 0.075, 0 } });
    const soil = try matter.rush(gpa, take.seed + 40, 0.06, &.{.{ 0, 480 }}, 1.1, &.{
        .{ 0, 0.4 }, .{ 0.03, 1 }, .{ 0.06, 0 },
    });
    return matter.sum(gpa, &.{ .{ sip, 0, 1 }, .{ soil, 0, 0.35 } });
}

// it slots in, and its draught is stopped by the rest of him
fn homes(gpa: Gpa, take: Deed) !Samples {
    const hz = tubes[1 + take.nth];
    const drawn = try blown(gpa, take.seed, 0.06, hz, &.{ .{ 0, 0.9 }, .{ 0.06, 1.1 } }, &.{
        .{ 0, 0.2 }, .{ 0.05, 1 }, .{ 0.06, 0 },
    });
    return matter.sum(gpa, &.{
        .{ drawn, 0, 0.7 }, .{ try bone(gpa, hz * 1.1, 0.0014), 0.05, 0.9 },
    });
}

// the pipe bursts under the heel, its last air goes; that pitch does not come back
fn trod(gpa: Gpa, take: Deed) !Samples {
    const hz = tubes[tubes.len - 1 - take.gone];
    const walls = try matter.tear(gpa, take.seed, 0.07, 9, &.{
        .{ hz * 1.6, 1, 0.03 }, .{ hz * 3.3, 0.8, 0.018 }, .{ 1450, 0.5, 0.008 },
    });
    const air = try blown(gpa, take.seed + 1, 0.3, hz, &.{.{ 0, 1 }}, &.{
        .{ 0, 1 }, .{ 0.06, 0.7 }, .{ 0.3, 0 },
    });
    const dust = try matter.rush(gpa, take.seed + 2, 0.24, &.{
        .{ 0, 900 }, .{ 0.24, 350 },
    }, 0.8, &.{
        .{ 0, 1 }, .{ 0.24, 0 },
    });
    return matter.sum(gpa, &.{
        .{ walls, 0, 0.9 },  .{ try matter.weight(gpa, 150, 72, 0.12), 0.05, 0.25 },
        .{ air, 0.05, 0.6 }, .{ dust, 0.06, 0.28 },
    });
}

// the wind finds him again, bone after bone from the ground up
fn rises(gpa: Gpa, take: Deed) !Samples {
    var parts: [tubes.len + 1]Part = undefined;
    const left = tubes.len - take.gone;
    for (tubes[0..left], 0..) |hz, k| {
        const late = 0.085 * @as(f32, @floatFromInt(k));
        const long = 0.42 - late;
        parts[k] = .{ try blown(gpa, take.seed + @as(u32, @intCast(k)), long, hz, &.{
            .{ 0, 0.8 }, .{ long, 1 },
        }, &.{ .{ 0, 0 }, .{ long * 0.75, 1 }, .{ long, 0 } }), late, 0.55 };
    }
    parts[left] = .{ try bone(gpa, 128, 0.002), 0.4, 0.6 };
    return matter.sum(gpa, parts[0 .. left + 1]);
}

// all of him bursts; then one long breath goes out of what is left, and no more comes
fn death(gpa: Gpa, take: Deed) !Samples {
    const bursts = try trod(gpa, .{ .seed = take.seed });
    const rest = try blown(gpa, take.seed + 7, 1.05, ribs, &.{.{ 0, 1 }}, &.{
        .{ 0, 0 }, .{ 0.12, 1 }, .{ 0.5, 0.45 }, .{ 1.05, 0 },
    });
    var parts: [6]Part = undefined;
    parts[0] = .{ bursts, 0, 1.6 };
    parts[1] = .{ rest, 0.12, 0.36 };
    for ([_]f32{ 0.27, 0.39, 0.56, 0.8 }, [_]f32{ 176, 121, 208, 98 }, 2..) |at, hz, k| {
        parts[k] = .{ try bone(gpa, hz, 0.003), at, 0.42 - 0.3 * at };
    }
    return matter.sum(gpa, &parts);
}

// a blade in the heap: bone on bone, and not a breath, the draught has stopped
fn clatters(gpa: Gpa, _: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try bone(gpa, 171, 0.0009), 0, 0.9 },
        .{ try bone(gpa, 263, 0.001), 0.032, 0.6 },
        .{ try bone(gpa, 131, 0.0014), 0.08, 0.45 },
    });
}

// the wind turns, and one bone after the other finds it, up to the jaw; then he holds it
fn notice(gpa: Gpa, take: Deed) !Samples {
    var parts: [tubes.len]Part = undefined;
    for (tubes, 0..) |hz, k| {
        const late = 0.09 * @as(f32, @floatFromInt(k));
        const long = 0.55 - late;
        parts[k] = .{ try blown(gpa, take.seed + @as(u32, @intCast(k)), long, hz, &.{
            .{ 0, 0.86 }, .{ long * 0.6, 1.04 }, .{ long, 0.98 },
        }, &.{
            .{ 0, 0 }, .{ long * 0.6, 1 }, .{ long * 0.93, 0.5 }, .{ long, 0 },
        }), late, 0.55 };
    }
    return matter.sum(gpa, &parts);
}
