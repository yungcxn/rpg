//! the demon's sounds as code, the burnt beast: leather, hoof and a big cat's torn throat

const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Gpa = @import("std").mem.Allocator;

const Made = layered.Made;
const Samples = signal.Samples;
const Curve = Throat.Curve;

pub const demon_wing: Made = .of(0.4, slumps, .{ 1, 0.4, 0.3 });
pub const demon_wing_b: Made = .of(0.45, slumps, .{ 454, 0.45, 0.2 });
// by the flames on him: shorter and harder with each
pub const demon_breath_0: Made = .of(0.42, pants, .{ 9, 0 });
pub const demon_breath_1: Made = .of(0.376, pants, .{ 36, 1 });
pub const demon_breath_2: Made = .of(0.332, pants, .{ 63, 2 });
pub const demon_breath_3: Made = .of(0.288, pants, .{ 83, 3 });
pub const demon_breath_4: Made = .of(0.244, pants, .{ 97, 4 });
pub const demon_step: Made = .of(0.164, step, .{ 340, 0.021 });
pub const demon_step_b: Made = .of(0.164, step, .{ 306, 0.028 });
pub const demon_lit_1: Made = .of(0.25, lit, .{ 30, 1 });
pub const demon_lit_2: Made = .of(0.29, lit, .{ 43, 2 });
pub const demon_lit_3: Made = .of(0.33, lit, .{ 56, 3 });
pub const demon_lit_4: Made = .of(0.37, lit, .{ 69, 4 });
pub const demon_lit_5: Made = .of(0.41, lit, .{ 82, 5 });
pub const demon_claw: Made = .of(0.354, claps, .{ &[_]f32{ 0, 0.23 }, 0.36 });
pub const demon_gather: Made = .of(0.52067, claps, .{ &[_]f32{ 0, 0.238, 0.39667 }, 0.42 });
pub const demon_bursts: Made = .of(0.89, bursts, .{});
pub const demon_rips: Made = .of(0.35667, rips, .{273});
pub const demon_rips_b: Made = .of(0.35667, rips, .{344});
pub const demon_hurl: Made = .of(0.25, hurl, .{ 235, 122 });
pub const demon_hurl_b: Made = .of(0.25, hurl, .{ 286, 108 });
pub const demon_hurl_c: Made = .of(0.25, hurl, .{ 357, 134 });
pub const demon_fire: Made = .of(0.42, fire, .{ 248, 0.68 });
pub const demon_fire_b: Made = .of(0.42, fire, .{ 296, 0.68 });
pub const demon_fire_c: Made = .of(0.42, fire, .{ 368, 0.68 });
pub const demon_fires: Made = .of(0.64416, fires, .{});
pub const demon_cold: Made = .of(1.1, cold, .{});
pub const demon_kneel: Made = .of(0.23, kneel, .{});
pub const demon_death: Made = .of(0.5, death, .{});
pub const demon_crumble: Made = .of(1.0, crumble, .{});
pub const demon_skull: Made = .of(0.21, skull, .{});

const Snarl = struct {
    seconds: f32,
    seed: u32,
    hz: Curve,
    vol: Curve,
    // 0 behind the teeth, 1 the whole mouth
    torn: f32,
    fierce: f32 = 0.7,
};

fn snarl(gpa: Gpa, what: Snarl) !Samples {
    const long = what.seconds;
    const torn = what.torn;
    const throat: Throat = .{
        .seconds = long,
        .length = 0.37,
        .seed = what.seed,
        .hz = what.hz,
        .vol = what.vol,
        .press = &.{.{ 0, 0.95 }},
        .open = &.{ .{ 0, 0.12 }, .{ 0.05, 0.16 + 0.8 * torn }, .{ long, 0.12 + 0.2 * torn } },
        .hump = &.{ .{ 0, 0.6 }, .{ 0.06, 0.6 - 0.28 * torn } },
        .tight = &.{.{ 0, 0.72 - 0.2 * torn }},
        .wild = &.{.{ 0, what.fierce }},
        .sub = &.{.{ 0, 0.4 }},
        .breath = &.{.{ 0, 1.1 }},
        .flutter_hz = &.{ .{ 0, 44 }, .{ long, 26 } },
        .flutter = &.{.{ 0, 0.55 }},
        .chest = 0.25,
        .drive = 1.2 + 1.6 * torn,
        .bright = 1500 + 1900 * torn,
    };
    return throat.render(gpa);
}

// burnt leather on long bones: it opens with a crackle of folds and catches air
fn wing(gpa: Gpa, seed: u32, seconds: f32, hard: f32) !Samples {
    const opened = seconds * 0.6;
    const hide = [_]matter.Mode{ .{ 235, 1, 0.02 }, .{ 560, 0.8, 0.012 }, .{ 1270, 0.4, 0.006 } };
    const quickens: Curve = &.{ .{ 0, 40 }, .{ opened, 130 } };
    const folds = try matter.grind(gpa, seed, opened, quickens, 0.9, &hide, &.{
        .{ 0, 0.4 }, .{ seconds * 0.5, 1 },
    });
    const catches: Curve = &.{ .{ 0, 160 }, .{ opened, 420 + 260 * hard }, .{ seconds, 150 } };
    const air = try matter.rush(gpa, seed + 1, seconds, catches, 0.9, &.{
        .{ 0, 0 }, .{ opened, 1 }, .{ seconds, 0 },
    });
    const snaps = try matter.struck(gpa, 0.09, &.{
        .{ 148, 1, 0.05 }, .{ 379, 0.7, 0.025 }, .{ 910, 0.4, 0.01 },
    }, 0.0018);
    return matter.sum(gpa, &.{
        .{ folds, 0, 0.4 }, .{ air, 0, 0.6 }, .{ snaps, opened, 0.35 + 0.6 * hard },
    });
}

fn slumps(gpa: Gpa, seed: u32, seconds: f32, share: f32) !Samples {
    return signal.scaled(try wing(gpa, seed, seconds, 0), share);
}

// one breath through his teeth, out only; `hard` 0 at ease, 1 in pain
fn breath(gpa: Gpa, seed: u32, seconds: f32, hard: f32) !Samples {
    const swells: Curve = &.{ .{ 0, 0 }, .{ seconds * 0.2, 1 }, .{ seconds, 0 } };
    const teeth = try matter.rush(gpa, seed, seconds, &.{
        .{ 0, 520 + 380 * hard }, .{ seconds * 0.3, 760 + 520 * hard }, .{ seconds, 430 },
    }, 1.5, swells);
    const throat = try snarl(gpa, .{
        .seconds = seconds,
        .seed = seed,
        .hz = &.{.{ 0, 122 }},
        .vol = swells,
        .torn = 0.25 + 0.4 * hard,
        .fierce = 0.8,
    });
    return matter.sum(gpa, &.{ .{ teeth, 0, 0.8 }, .{ throat, 0, 0.25 + 0.4 * hard } });
}

fn pants(gpa: Gpa, seed: u32, flames: usize) !Samples {
    const hard = @as(f32, @floatFromInt(flames)) / 5;
    return signal.scaled(try breath(gpa, seed, 0.42 - 0.22 * hard, hard), 0.15 + 0.13 * hard);
}

// a split hoof: two halves, never quite together
fn step(gpa: Gpa, hz: f32, apart: f32) !Samples {
    const hoof = [_]matter.Mode{ .{ hz, 1, 0.026 }, .{ 830, 0.6, 0.013 } };
    const half = try matter.struck(gpa, 0.07, &hoof, 0.0011);
    const down = try matter.weight(gpa, 118, 54, 0.16);
    const all = try matter.sum(gpa, &.{
        .{ half, 0, 0.6 }, .{ half, apart, 0.45 }, .{ down, 0.004, 0.8 },
    });
    return signal.scaled(all, 0.36);
}

// each cut answered: a grunt, a grunt, a snarl, then teeth, then more than he can hold
fn lit(gpa: Gpa, seed: u32, flames: usize) !Samples {
    const anger = @as(f32, @floatFromInt(flames - 1)) / 4;
    const hide = try matter.struck(gpa, 0.14, &.{
        .{ 132, 1, 0.08 }, .{ 311, 0.8, 0.04 }, .{ 870, 0.5, 0.014 },
    }, 0.0025);
    const thins: Curve = &.{ .{ 0, 130 }, .{ 0.16, 30 } };
    const chars = try matter.pieces(gpa, seed, 0.16, thins, 500, 1900, 0.008, &.{
        .{ 0, 1 }, .{ 0.16, 0.2 },
    });
    const long = 0.2 + 0.16 * anger;
    const answers = try snarl(gpa, .{
        .seconds = long,
        .seed = seed,
        .hz = if (flames % 2 == 0)
            &.{ .{ 0, 118 }, .{ 0.05, 158 }, .{ long, 128 } }
        else
            &.{ .{ 0, 146 }, .{ long, 116 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.015, 1 }, .{ long * 0.5, 0.7 }, .{ long, 0 } },
        .torn = 0.25 + anger * 0.5,
    });
    const all = try matter.sum(gpa, &.{
        .{ hide, 0, 0.9 }, .{ chars, 0.004, 0.3 }, .{ answers, 0.05, 0.4 + 0.35 * anger },
    });
    return signal.scaled(all, 0.56);
}

// his wings beat him down into the crouch, each clap bigger, the last is the word to go; then
// he is mute
fn claps(gpa: Gpa, places: []const f32, quietest: f32) !Samples {
    const parts = try gpa.alloc(matter.Part, places.len);
    for (parts, places, 0..) |*part, at, k| {
        const big = @as(f32, @floatFromInt(k)) / 2;
        const clap = try matter.struck(gpa, 0.1, &.{
            .{ 226 + 60 * big, 0.8, 0.05 }, .{ 538 + 120 * big, 1, 0.028 }, .{ 1210, 0.7, 0.012 },
        }, 0.0013);
        const seethes = try snarl(gpa, .{
            .seconds = 0.12,
            .seed = 92 + @as(u32, @intCast(k)),
            .hz = &.{.{ 0, 132 + 24 * big }},
            .vol = &.{ .{ 0, 1 }, .{ 0.07, 0.7 }, .{ 0.12, 0 } },
            .torn = 0.3 + 0.3 * big,
            .fierce = 0.9,
        });
        const both = try matter.sum(gpa, &.{ .{ clap, 0, 0.9 }, .{ seethes, 0.004, 0.6 } });
        part.* = .{ both, at, quietest + 0.24 * big };
    }
    return matter.sum(gpa, parts);
}

// wings torn open, the roar over it; the fire is only the push behind
fn bursts(gpa: Gpa) !Samples {
    const opens = try wing(gpa, 7, 0.16, 1);
    const down = try matter.weight(gpa, 175, 42, 0.5);
    const push = try matter.rush(gpa, 9, 0.5, &.{ .{ 0, 1700 }, .{ 0.5, 260 } }, 0.7, &.{
        .{ 0, 1 }, .{ 0.09, 0.5 }, .{ 0.5, 0 },
    });
    const blast = try matter.sum(gpa, &.{
        .{ opens, 0, 0.7 }, .{ down, 0, 0.9 }, .{ push, 0, 0.6 },
    });
    const roar = try snarl(gpa, .{
        .seconds = 0.8,
        .seed = 12,
        .hz = &.{ .{ 0, 84 }, .{ 0.07, 138 }, .{ 0.3, 112 }, .{ 0.8, 66 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.3, 0.7 }, .{ 0.8, 0 } },
        .torn = 1,
        .fierce = 0.9,
    });
    return matter.sum(gpa, &.{ .{ blast, 0, 0.7 }, .{ roar, 0.09, 0.46 } });
}

fn fire(gpa: Gpa, seed: usize, share: f32) !Samples {
    const thud = try matter.struck(gpa, 0.12, &.{
        .{ 121, 1, 0.08 }, .{ 283, 0.9, 0.04 }, .{ 640, 0.5, 0.016 },
    }, 0.003);
    const sinks: Curve = &.{ .{ 0, 1500 }, .{ 0.08, 620 }, .{ 0.42, 230 } };
    const gulp = try matter.rush(gpa, seed, 0.42, sinks, 0.8, &.{
        .{ 0, 1 }, .{ 0.05, 0.5 }, .{ 0.12, 0.8 }, .{ 0.42, 0 },
    });
    const thins: Curve = &.{ .{ 0, 110 }, .{ 0.3, 12 } };
    const turf = try matter.pieces(gpa, seed + 1, 0.3, thins, 260, 1100, 0.016, &.{
        .{ 0, 1 }, .{ 0.3, 0.2 },
    });
    const all = try matter.sum(gpa, &.{
        .{ thud, 0, 0.8 }, .{ gulp, 0, 0.7 }, .{ turf, 0.01, 0.35 },
    });
    return signal.scaled(all, share);
}

// they burn where they fall, and each fire takes the next: a run, not a clap
fn fires(gpa: Gpa) !Samples {
    var parts: [4]matter.Part = undefined;
    for (&parts, [_]f32{ 0, 0.1, 0.19, 0.27 }, 0..) |*part, at, k| {
        const nth = @as(f32, @floatFromInt(k));
        const one = try fire(gpa, 134 + k * 2, 1);
        part.* = .{ try signal.pitched(gpa, one, nth - 1), at, 0.32 + 0.05 * nth };
    }
    return matter.sum(gpa, &parts);
}

// he tears it out of his own wing: it holds, it gives; the second rip is the word to go
fn rips(gpa: Gpa, seed: u32) !Samples {
    const hide = [_]matter.Mode{ .{ 385, 1, 0.024 }, .{ 840, 0.9, 0.014 }, .{ 1690, 0.6, 0.006 } };
    const holds = try matter.sum(gpa, &.{
        .{ try matter.tear(gpa, seed, 0.03, 4, &hide), 0, 0.9 },
        .{ try pain(gpa, seed, 138), 0.005, 0.35 },
    });
    const gives = try matter.sum(gpa, &.{
        .{ try matter.tear(gpa, seed + 1, 0.05, 9, &hide), 0, 0.9 },
        .{ try pain(gpa, seed + 1, 168), 0.005, 0.7 },
    });
    return matter.sum(gpa, &.{ .{ holds, 0, 0.45 }, .{ gives, 0.18667, 0.6 } });
}

fn pain(gpa: Gpa, seed: u32, hz: f32) !Samples {
    return snarl(gpa, .{
        .seconds = 0.09,
        .seed = seed,
        .hz = &.{.{ 0, hz }},
        .vol = &.{ .{ 0, 1 }, .{ 0.05, 0.7 }, .{ 0.09, 0 } },
        .torn = 0.4,
        .fierce = 0.8,
    });
}

// shoulder and wing go with the arm, and what he kept in comes out with it
fn hurl(gpa: Gpa, seed: u32, hz: f32) !Samples {
    const barks = try snarl(gpa, .{
        .seconds = 0.24,
        .seed = seed + 1,
        .hz = &.{ .{ 0, hz }, .{ 0.24, 76 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.012, 1 }, .{ 0.1, 0.6 }, .{ 0.24, 0 } },
        .torn = 0.6,
    });
    const all = try matter.sum(gpa, &.{
        .{ try wing(gpa, seed, 0.17, 0.7), 0, 0.7 }, .{ barks, 0.01, 0.7 },
    });
    return signal.scaled(all, 0.64);
}

// the anger goes out of him with the heat: three breaths, longer and emptier, and coal that
// settles on his bones
fn cold(gpa: Gpa) !Samples {
    const thins: Curve = &.{ .{ 0, 8 }, .{ 0.5, 26 }, .{ 0.9, 6 } };
    const coal = try matter.pieces(gpa, 374, 0.9, thins, 700, 2300, 0.012, &.{
        .{ 0, 0.5 }, .{ 0.9, 1 },
    });
    return matter.sum(gpa, &.{
        .{ try breath(gpa, 374, 0.22, 0.3), 0, 0.42 },
        .{ try breath(gpa, 375, 0.3, 0.15), 0.3, 0.32 },
        .{ try breath(gpa, 376, 0.38, 0), 0.72, 0.22 },
        .{ coal, 0.1, 0.13 },
    });
}

fn kneel(gpa: Gpa) !Samples {
    const hoof = try matter.struck(gpa, 0.08, &.{
        .{ 230, 1, 0.04 }, .{ 610, 0.7, 0.018 },
    }, 0.002);
    const all = try matter.sum(gpa, &.{
        .{ hoof, 0, 0.7 }, .{ hoof, 0.05, 0.5 }, .{ try wing(gpa, 389, 0.2, 0.3), 0.02, 0.9 },
    });
    return signal.scaled(all, 0.48);
}

// charred to the bone: the blow goes through him like through a burnt beam
fn death(gpa: Gpa) !Samples {
    const beam = try matter.struck(gpa, 0.3, &.{
        .{ 158, 1, 0.13 }, .{ 402, 0.9, 0.07 }, .{ 860, 0.8, 0.04 }, .{ 1890, 0.5, 0.016 },
    }, 0.0007);
    const chars = try matter.tear(gpa, 6, 0.24, 30, &.{
        .{ 450, 1, 0.02 }, .{ 1060, 0.9, 0.012 }, .{ 2300, 0.6, 0.006 },
    });
    const breaks = try matter.sum(gpa, &.{ .{ beam, 0, 1 }, .{ chars, 0.004, 0.8 } });
    const last = try snarl(gpa, .{
        .seconds = 0.4,
        .seed = 3,
        .hz = &.{ .{ 0, 166 }, .{ 0.4, 118 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.012, 1 }, .{ 0.18, 0.5 }, .{ 0.4, 0 } },
        .torn = 0.5,
        .fierce = 1,
    });
    return matter.sum(gpa, &.{ .{ breaks, 0, 0.75 }, .{ last, 0.1, 0.4 } });
}

// charcoal: he settles in three slides, each smaller, as long as he runs out as ash
fn crumble(gpa: Gpa) !Samples {
    const thins: Curve = &.{
        .{ 0, 130 }, .{ 0.2, 26 }, .{ 0.33, 110 }, .{ 0.53, 20 }, .{ 0.67, 70 }, .{ 1, 6 },
    };
    const coal = try matter.pieces(gpa, 41, 1, thins, 480, 2300, 0.014, &.{
        .{ 0, 1 },       .{ 0.2, 0.3 },  .{ 0.33, 0.8 },
        .{ 0.53, 0.25 }, .{ 0.67, 0.6 }, .{ 1, 0.1 },
    });
    const slides = try matter.rush(gpa, 42, 1, &.{ .{ 0, 620 }, .{ 1, 300 } }, 0.8, &.{
        .{ 0, 1 },      .{ 0.22, 0.15 }, .{ 0.36, 0.8 },
        .{ 0.56, 0.1 }, .{ 0.7, 0.5 },   .{ 0.95, 0 },
    });
    const all = try matter.sum(gpa, &.{ .{ coal, 0, 0.6 }, .{ slides, 0, 0.6 } });
    return signal.scaled(all, 0.27);
}

fn skull(gpa: Gpa) !Samples {
    const horn = try matter.struck(gpa, 0.12, &.{
        .{ 251, 1, 0.06 }, .{ 708, 0.8, 0.03 }, .{ 1630, 0.4, 0.012 },
    }, 0.001);
    const coal = try matter.pieces(gpa, 484, 0.2, &.{.{ 0, 60 }}, 600, 1800, 0.012, &.{
        .{ 0, 1 }, .{ 0.2, 0 },
    });
    const all = try matter.sum(gpa, &.{
        .{ horn, 0, 0.8 }, .{ horn, 0.09, 0.4 }, .{ coal, 0, 0.35 },
    });
    return signal.scaled(all, 0.42);
}
