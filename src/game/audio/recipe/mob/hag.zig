//! the hag's sounds as code, the gown: stiff silk and long nails, dead the moment you look

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Part = matter.Part;
const Mode = matter.Mode;

// _1 whole to _4: how often she was seen with her claw up
pub const hag_notice = Deed.made(notice, 0.5, 0.36, .{ .seed = 4 });
pub const hag_flicker_1 = Deed.made(flicker, 0.185, 0.3, .{ .seed = 12 });
pub const hag_flicker_1_b = Deed.made(flicker, 0.185, 0.3, .{ .seed = 145 });
pub const hag_flicker_2 = Deed.made(flicker, 0.185, 0.3, .{ .seed = 37, .gone = 1 });
pub const hag_flicker_2_b = Deed.made(flicker, 0.185, 0.3, .{ .seed = 150, .gone = 1 });
pub const hag_flicker_3 = Deed.made(flicker, 0.185, 0.3, .{ .seed = 72, .gone = 2 });
pub const hag_flicker_3_b = Deed.made(flicker, 0.185, 0.3, .{ .seed = 155, .gone = 2 });
pub const hag_flicker_4 = Deed.made(flicker, 0.185, 0.3, .{ .seed = 95, .gone = 3 });
pub const hag_flicker_4_b = Deed.made(flicker, 0.185, 0.3, .{ .seed = 160, .gone = 3 });
pub const hag_breath_1 = Deed.made(breath, 0.24, 0.42, .{ .seed = 17 });
pub const hag_breath_2 = Deed.made(breath, 0.21, 0.42, .{ .seed = 42, .gone = 1 });
pub const hag_breath_3 = Deed.made(breath, 0.18, 0.42, .{ .seed = 77, .gone = 2 });
pub const hag_raise_1 = Deed.made(raises, 0.3, 0.55, .{ .seed = 24, .lasts = 0.3 });
pub const hag_raise_2 = Deed.made(raises, 0.26667, 0.55, .{
    .seed = 50,
    .gone = 1,
    .lasts = 0.26667,
});
pub const hag_raise_3 = Deed.made(raises, 0.215, 0.55, .{
    .seed = 86,
    .gone = 2,
    .lasts = 0.23333,
});
pub const hag_swipe = Deed.made(swipe, 0.22, 0.42, .{ .seed = 31 });
pub const hag_swipe_b = Deed.made(swipe, 0.22, 0.42, .{ .seed = 67 });
pub const hag_stone_1 = Deed.made(stone, 0.084, 0.5, .{ .seed = 25 });
pub const hag_stone_2 = Deed.made(stone, 0.084, 0.5, .{ .seed = 52, .gone = 1 });
pub const hag_stone_3 = Deed.made(stone, 0.084, 0.5, .{ .seed = 88, .gone = 2 });
pub const hag_stone_4 = Deed.made(stone, 0.084, 0.5, .{ .seed = 168, .gone = 3 });
pub const hag_sheds_1 = Deed.made(sheds, 0.26, 0.36, .{ .seed = 29 });
pub const hag_sheds_2 = Deed.made(sheds, 0.26, 0.36, .{ .seed = 56, .gone = 1 });
pub const hag_sheds_3 = Deed.made(sheds, 0.26, 0.36, .{ .seed = 89, .gone = 2 });
pub const hag_sheds_4 = Deed.made(sheds, 0.26, 0.36, .{ .seed = 170, .gone = 3 });
pub const hag_gathers = Deed.made(gathers, 0.245, 0.4, .{ .seed = 100, .lasts = 0.233 });
pub const hag_leap = Deed.made(leap, 0.43333, 0.42, .{ .seed = 115, .lasts = 0.43333 });
pub const hag_lands = Deed.made(lands, 0.3, 0.4, .{ .seed = 9 });
pub const hag_claws = Deed.made(claws, 0.222, 0.42, .{ .seed = 116 });
pub const hag_claws_b = Deed.made(claws, 0.222, 0.42, .{ .seed = 151 });
pub const hag_caught = Deed.made(caught, 0.48, 0.6, .{ .seed = 168 });
pub const hag_rings = Deed.made(rings, 0.12, 0.42, .{ .seed = 1 });
pub const hag_death = Deed.made(death, 1.05, 1.0, .{ .seed = 181 });

const nail = [_]Mode{ .{ 1180, 1, 0.012 }, .{ 2060, 0.7, 0.008 }, .{ 3650, 0.3, 0.005 } };
const seam = [_]Mode{ .{ 830, 1, 0.006 }, .{ 1650, 1, 0.005 }, .{ 2900, 0.7, 0.004 } };

// folds that scrape over each other: noise that catches on the weave
fn silk(gpa: Gpa, seed: u32, long: f32, hz: Throat.Curve, vol: Throat.Curve) !Samples {
    const air = try matter.rush(gpa, seed, long, hz, 0.8, vol);
    const weave = try matter.grind(gpa, seed + 1, long, &.{.{ 0, 210 }}, 1, &seam, vol);
    return matter.sum(gpa, &.{ .{ air, 0, 0.75 }, .{ weave, 0, 0.4 } });
}

// less cloth each time, more nail
fn flicker(gpa: Gpa, take: Deed) !Samples {
    const n: f32 = @floatFromInt(take.gone);
    var parts: [4]Part = undefined;
    parts[0] = .{ try silk(gpa, take.seed, 0.16, &.{
        .{ 0, 900 }, .{ 0.07, 2100 }, .{ 0.16, 1100 },
    }, &.{
        .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.09, 0.35 }, .{ 0.12, 0.6 }, .{ 0.16, 0 },
    }), 0, 1 - 0.28 * n };
    for ([_]f32{ 0.03, 0.075, 0.135 }, 1..) |place, k| {
        const there: f32 = if (k <= take.gone) 0.8 else 0;
        parts[k] = .{ try matter.struck(gpa, 0.05, &nail, 0.0005), place, there };
    }
    return matter.sum(gpa, &parts);
}

// the bodice tightens round what fills it, thread by thread
fn breath(gpa: Gpa, take: Deed) !Samples {
    const long = 0.24 - 0.03 * @as(f32, @floatFromInt(take.gone));
    return matter.grind(gpa, take.seed, long, &.{ .{ 0, 40 }, .{ long, 165 } }, 0.4, &.{
        .{ 410, 1, 0.014 }, .{ 920, 0.9, 0.009 }, .{ 1980, 0.5, 0.005 },
    }, &.{ .{ 0, 0.3 }, .{ long, 1 } });
}

// the sleeve rips up to the shoulder; then five nails open, one by one
fn raises(gpa: Gpa, take: Deed) !Samples {
    var parts: [6]Part = undefined;
    parts[0] = .{ try matter.tear(gpa, take.seed, 0.05, 11, &seam), 0, 1 };
    var n: usize = 1;
    for ([_]f32{ 0.07, 0.115, 0.165, 0.22, 0.28 }) |at| {
        if (at + 0.02 > take.lasts) break;
        parts[n] = .{ try matter.struck(gpa, 0.05, &nail, 0.0004), at, 0.5 + 0.8 * at };
        n += 1;
    }
    const out = try matter.sum(gpa, parts[0..n]);
    const end = @min(out.len, signal.samples_in(take.lasts));
    signal.ends(out[0..end], 0, 0.004);
    return out[0..end];
}

// the sleeve comes down over him, and the nails after it
fn swipe(gpa: Gpa, take: Deed) !Samples {
    var parts: [4]Part = undefined;
    parts[0] = .{ try silk(gpa, take.seed, 0.22, &.{
        .{ 0, 700 }, .{ 0.07, 2300 }, .{ 0.22, 800 },
    }, &.{
        .{ 0, 0.2 }, .{ 0.06, 1 }, .{ 0.12, 0.5 }, .{ 0.22, 0 },
    }), 0, 1 };
    for ([_]f32{ 0.06, 0.074, 0.09 }, 1..) |at, k| {
        parts[k] = .{ try matter.struck(gpa, 0.05, &nail, 0.0005), at, 0.5 };
    }
    return matter.sum(gpa, &parts);
}

// all of it stiff at once: one flat clap, and not a thread moves after it
fn stone(gpa: Gpa, take: Deed) !Samples {
    const clap = try matter.rush(gpa, take.seed, 0.045, &.{
        .{ 0, 1500 }, .{ 0.045, 420 },
    }, 0.7, &.{
        .{ 0, 1 }, .{ 0.012, 0.8 }, .{ 0.045, 0 },
    });
    const board = try matter.struck(gpa, 0.08, &.{
        .{ 236, 1, 0.03 }, .{ 590 + 60 * @as(f32, @floatFromInt(take.gone)), 0.7, 0.014 },
    }, 0.0015);
    return matter.sum(gpa, &.{ .{ clap, 0, 0.9 }, .{ board, 0.004, 0.9 } });
}

// starch breaks at the folds as she moves in it again
fn sheds(gpa: Gpa, take: Deed) !Samples {
    const breaks = try matter.tear(gpa, take.seed, 0.11, 7 + 3 * take.gone, &seam);
    const falls = try silk(gpa, take.seed + 1, 0.22, &.{ .{ 0, 2000 }, .{ 0.22, 900 } }, &.{
        .{ 0, 0.2 }, .{ 0.06, 1 }, .{ 0.22, 0 },
    });
    return matter.sum(gpa, &.{ .{ breaks, 0, 0.7 }, .{ falls, 0.04, 0.6 } });
}

// all ten nails down along the silk, one long pull; they lift off: now
fn gathers(gpa: Gpa, take: Deed) !Samples {
    return matter.grind(gpa, take.seed, take.lasts + 0.012, &.{
        .{ 0, 70 }, .{ take.lasts, 260 },
    }, 0.8, &.{
        .{ 610, 0.7, 0.012 }, .{ 1180, 1, 0.01 }, .{ 2060, 0.8, 0.007 }, .{ 3100, 0.3, 0.004 },
    }, &.{ .{ 0, 0.3 }, .{ take.lasts, 1 } });
}

// a sail that fills: it claps open, then beats
fn leap(gpa: Gpa, take: Deed) !Samples {
    const out = try silk(gpa, take.seed, take.lasts, &.{ .{ 0, 480 }, .{ take.lasts, 1300 } }, &.{
        .{ 0, 1 }, .{ take.lasts, 0.7 },
    });
    var phase: f32 = 0;
    for (out) |*sample| {
        sample.* *= 0.35 + 0.65 * @max(signal.sine(signal.turn(&phase, 21)), 0);
    }
    return matter.sum(gpa, &.{
        .{ try matter.weight(gpa, 170, 70, 0.11), 0, 0.6 }, .{ out, 0, 1 },
    });
}

// five nails, not one blow
fn claws(gpa: Gpa, take: Deed) !Samples {
    var parts: [6]Part = undefined;
    for (parts[0..5], 0..) |*part, k| {
        const at = 0.013 * @as(f32, @floatFromInt(k));
        const seed = take.seed + @as(u32, @intCast(k));
        part.* = .{ try matter.tear(gpa, seed, 0.05, 4, &nail), at, 0.6 };
    }
    parts[5] = .{ try matter.rush(gpa, take.seed + 9, 0.16, &.{
        .{ 0, 760 }, .{ 0.16, 300 },
    }, 1.2, &.{
        .{ 0, 0.5 }, .{ 0.04, 1 }, .{ 0.16, 0 },
    }), 0.01, 0.9 };
    return matter.sum(gpa, &parts);
}

// the sail goes stiff in the air and scrapes along the ground like a board
fn caught(gpa: Gpa, take: Deed) !Samples {
    const drags = try matter.grind(gpa, take.seed, 0.15, &.{ .{ 0, 240 }, .{ 0.15, 70 } }, 0.7, &.{
        .{ 310, 1, 0.02 }, .{ 745, 0.9, 0.012 }, .{ 1590, 0.6, 0.007 },
    }, &.{ .{ 0, 1 }, .{ 0.15, 0 } });
    return matter.sum(gpa, &.{
        .{ try stone(gpa, .{ .seed = take.seed, .gone = 3 }), 0, 1 },       .{ drags, 0.03, 0.7 },
        .{ try matter.tear(gpa, take.seed + 1, 0.2, 5, &seam), 0.16, 0.4 },
    });
}

// the stiff cloth breaks like a plate, then an empty dress comes down for a long time
fn death(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.tear(gpa, take.seed, 0.3, 40, &seam), 0, 1.7 },
        .{ try matter.struck(gpa, 0.12, &.{
            .{ 205, 1, 0.05 }, .{ 560, 0.9, 0.03 },
        }, 0.001), 0.3, 1.3 },
        .{ try silk(gpa, take.seed + 2, 0.85, &.{ .{ 0, 1900 }, .{ 0.85, 650 } }, &.{
            .{ 0, 0.3 }, .{ 0.12, 1 }, .{ 0.3, 0.45 }, .{ 0.42, 0.7 }, .{ 0.6, 0.25 }, .{ 0.85, 0 },
        }), 0.2, 0.9 },
        .{ try matter.pieces(gpa, take.seed + 3, 0.4, &.{
            .{ 0, 26 }, .{ 0.4, 9 },
        }, 1100, 2300, 0.01, &.{
            .{ 0, 1 }, .{ 0.4, 0.4 },
        }), 0.32, 0.3 },
    });
}

// she found nothing under her: the whole gown comes down on itself
fn lands(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.weight(gpa, 150, 74, 0.12), 0, 0.5 },
        .{ try silk(gpa, take.seed, 0.3, &.{ .{ 0, 1700 }, .{ 0.3, 600 } }, &.{
            .{ 0, 0.7 }, .{ 0.03, 1 }, .{ 0.1, 0.4 }, .{ 0.16, 0.6 }, .{ 0.3, 0 },
        }), 0, 0.9 },
    });
}

// steel on cloth gone stiff as a board
fn rings(gpa: Gpa, _: Deed) !Samples {
    return matter.struck(gpa, 0.12, &.{
        .{ 236, 1, 0.05 }, .{ 617, 0.9, 0.03 }, .{ 1390, 0.6, 0.014 }, .{ 2480, 0.4, 0.007 },
    }, 0.0006);
}

// a hundred years of dust in the folds: they part, slowly, and one nail taps the candle
fn notice(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try silk(gpa, take.seed, 0.4, &.{ .{ 0, 600 }, .{ 0.25, 1700 }, .{ 0.4, 900 } }, &.{
            .{ 0, 0 }, .{ 0.2, 1 }, .{ 0.27, 0.4 }, .{ 0.33, 0.6 }, .{ 0.4, 0 },
        }), 0, 0.9 },
        .{ try matter.struck(gpa, 0.05, &nail, 0.0005), 0.45, 0.9 },
    });
}
