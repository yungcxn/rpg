//! the mecha's sounds as code, the stage: clappers for the quick blade, a hand drum for the late

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;

pub const mecha_notice = Deed.made(notice, 0.6, 0.50, .{ .seed = 861 });
pub const mecha_step_1 = Deed.made(slides, 0.2, 0.20, .{ .seed = 48 });
pub const mecha_step_2 = Deed.made(slides, 0.2, 0.20, .{ .seed = 56 });
pub const mecha_braces = Deed.made(braces, 0.295, 0.51, .{ .seed = 12 });
pub const mecha_dashes = Deed.made(dashes, 0.25, 0.26, .{ .seed = 24, .lasts = 0.25 });
pub const mecha_stops = Deed.made(stamps, 0.24, 0.48, .{ .seed = 30 });
// the play bends it a tone a blade
pub const mecha_quick = Deed.made(quick, 0.19, 0.44, .{ .seed = 59 });
// _1 to _3: how hot he is, the skin dries over it
pub const mecha_late_1 = Deed.made(late, 0.3, 0.42, .{ .seed = 119 });
pub const mecha_late_2 = Deed.made(late, 0.3, 0.42, .{ .seed = 120, .gone = 1 });
pub const mecha_late_3 = Deed.made(late, 0.3, 0.42, .{ .seed = 177, .gone = 2 });
pub const mecha_cuts = Deed.made(cuts, 0.16, 0.29, .{ .seed = 862 });
pub const mecha_cuts_b = Deed.made(cuts, 0.16, 0.29, .{ .seed = 863 });
pub const mecha_turf = Deed.made(turf, 0.24, 0.31, .{ .seed = 864 });
pub const mecha_turf_b = Deed.made(turf, 0.24, 0.31, .{ .seed = 865 });
// the reward: met, hotter; plain, b, c: its rim, its shell, the frame
pub const mecha_met_1 = Deed.made(met, 0.34, 0.66, .{ .seed = 71, .gone = 1 });
pub const mecha_met_1_b = Deed.made(met, 0.34, 0.66, .{ .seed = 141, .gone = 1, .nth = 1 });
pub const mecha_met_1_c = Deed.made(met, 0.34, 0.66, .{ .seed = 197, .gone = 1, .nth = 2 });
pub const mecha_met_2 = Deed.made(met, 0.27, 0.75, .{ .seed = 216, .gone = 2 });
pub const mecha_met_2_b = Deed.made(met, 0.27, 0.75, .{ .seed = 866, .gone = 2, .nth = 1 });
pub const mecha_met_2_c = Deed.made(met, 0.27, 0.75, .{ .seed = 867, .gone = 2, .nth = 2 });
pub const mecha_met_3 = Deed.made(met, 0.24, 0.83, .{ .seed = 228, .gone = 3, .nth = 1 });
pub const mecha_met_3_b = Deed.made(met, 0.2, 0.83, .{ .seed = 868, .gone = 3, .nth = 2 });
pub const mecha_hits = Deed.made(hits, 0.24, 0.44, .{ .seed = 153 });
pub const mecha_hits_b = Deed.made(hits, 0.24, 0.44, .{ .seed = 869 });
pub const mecha_cools = Deed.made(rubs, 0.36, 0.26, .{ .seed = 154 });
pub const mecha_cools_b = Deed.made(rubs, 0.36, 0.26, .{ .seed = 870 });
pub const mecha_crosses = Deed.made(crosses, 0.355, 0.42, .{ .seed = 92 });
pub const mecha_clinks = Deed.made(clinks, 0.13, 0.36, .{ .seed = 871 });
pub const mecha_opens = Deed.made(opens, 0.73, 0.48, .{ .seed = 228 });
pub const mecha_shuts = Deed.made(shuts, 0.4, 0.36, .{ .seed = 872 });
pub const mecha_death = Deed.made(death, 0.38, 0.70, .{ .seed = 263 });
pub const mecha_bursts = Deed.made(bursts, 0.56, 0.53, .{ .seed = 270 });
// _1 to _4: his blades come down round him, a clap each, the last is the last
pub const mecha_stab_1 = Deed.made(stabs, 0.24, 0.49, .{ .seed = 281, .nth = 1 });
pub const mecha_stab_2 = Deed.made(stabs, 0.24, 0.56, .{ .seed = 285, .nth = 2 });
pub const mecha_stab_3 = Deed.made(stabs, 0.24, 0.63, .{ .seed = 288, .nth = 3 });
pub const mecha_stab_4 = Deed.made(stabs, 0.24, 0.70, .{ .seed = 293, .nth = 4 });
pub const mecha_lump = Deed.made(lump, 0.1, 0.20, .{ .seed = 873 });

// two squared sticks of old hard wood
fn clap(gpa: Gpa, seed: u32, hz: f32) !Samples {
    const sticks = try matter.struck(gpa, 0.19, &.{
        .{ hz, 1, 0.09 },          .{ hz * 1.83, 0.9, 0.04 }, .{ hz * 2.9, 0.5, 0.014 },
        .{ hz * 0.43, 0.8, 0.17 }, .{ hz * 0.61, 0.6, 0.14 },
    }, 0.0005);
    const hall = try matter.rush(gpa, seed + 1, 0.16, &.{
        .{ 0, 1300 }, .{ 0.16, 700 },
    }, 0.8, &.{ .{ 0, 0.6 }, .{ 0.07, 0.6 }, .{ 0.16, 0 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ sticks, 0, 1 },
        .{ try matter.blast(gpa, seed, 0.014, 9000, 2400, 0.1), 0, 0.55 },
        .{ hall, 0, 0.3 },
    }), 1.7);
}

// seconds a hand pushes the skin
const push_long = 0.0016;

// the round skin's own row, the shell takes the third away: hz, loud, ring as shares
const skin_row = [_][3]f32{
    .{ 1, 1, 0.9 },        .{ 1.59, 0.8, 0.55 }, .{ 2.14, 0.35, 0.4 },
    .{ 2.65, 0.45, 0.28 }, .{ 3.6, 0.3, 0.16 },
};

// a skin over a waisted shell: `hz` its note as the cords bend it, `dry` how it cracks
fn drum(gpa: Gpa, seed: u32, long: f32, hz: Curve, dry: f32) !Samples {
    const out = try signal.silence(gpa, long);
    var rng: Rng = .init(seed *% 389 +% 17);
    var modes: [skin_row.len]signal.Mode = @splat(.{});
    var hand: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const palm = hand.next(signal.white(&rng), 900 + 2400 * dry, 0.7).band;
        const slap = palm * signal.decay(now, 0.012);
        const leans = if (now < push_long) @sin(std.math.pi * now / push_long) * 0.12 else 0;
        const push = slap * 0.8 + leans;
        // the bend is stepped every millisecond: a mode is tuned dear
        const note = Throat.at(hz, @floor(now * 1000) / 1000);
        for (skin_row, &modes) |of, *mode| {
            const share, const loud, const rings = of;
            sample.* += loud * mode.next(push, note * share, long * rings * (1 - 0.35 * dry));
        }
        sample.* += slap * (0.4 + 0.8 * dry);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.0005, 0.02);
    return out;
}

// the foot comes down flat; jars stand under these boards and answer
fn stamp(gpa: Gpa, seed: u32, hard: f32) !Samples {
    const boards = try matter.struck(gpa, 0.24, &.{
        .{ 104, 1, 0.17 }, .{ 171, 0.9, 0.12 }, .{ 338, 0.8, 0.05 }, .{ 720, 0.5, 0.02 },
    }, 0.0026 - 0.0012 * hard);
    const sock = try matter.rush(gpa, seed, 0.05, &.{ .{ 0, 1300 }, .{ 0.05, 500 } }, 0.8, &.{
        .{ 0, 1 }, .{ 0.05, 0 },
    });
    return matter.sum(gpa, &.{ .{ boards, 0, 1 }, .{ sock, 0, 0.35 } });
}

fn stamps(gpa: Gpa, take: Deed) !Samples {
    return stamp(gpa, take.seed, 1);
}

// one clap: the play begins, and the hall is empty
fn notice(gpa: Gpa, take: Deed) !Samples {
    const far = try clap(gpa, take.seed + 1, 900);
    matter.muffle(far, &.{.{ 0, 1500 }});
    return matter.sum(gpa, &.{
        .{ try clap(gpa, take.seed, 900), 0, 1 },
        .{ far, 0.17, 0.35 },
        .{ try drum(gpa, take.seed + 2, 0.24, &.{ .{ 0, 138 }, .{ 0.16, 156 } }, 0.1), 0.36, 0.7 },
    });
}

// white socks over the boards
fn slides(gpa: Gpa, take: Deed) !Samples {
    const sock = try matter.rush(gpa, take.seed, 0.15, &.{
        .{ 0, 700 }, .{ 0.15, 1150 },
    }, 0.8, &.{ .{ 0, 0 }, .{ 0.09, 1 }, .{ 0.15, 0 } });
    const heel = try matter.struck(gpa, 0.1, &.{
        .{ 121, 1, 0.07 }, .{ 268, 0.8, 0.04 },
    }, 0.004);
    return matter.sum(gpa, &.{ .{ sock, 0, 0.6 }, .{ heel, 0.1, 0.8 } });
}

// the sticks run together, out of step with every pair he raises
fn braces(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try clap(gpa, take.seed, 760), 0, 0.7 },
        .{ try clap(gpa, take.seed + 1, 780), 0.062, 0.8 },
        .{ try clap(gpa, take.seed + 2, 770), 0.105, 1 },
    });
}

fn dashes(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    const silk = try matter.rush(gpa, take.seed, long, &.{
        .{ 0, 480 }, .{ long * 0.5, 1300 }, .{ long, 560 },
    }, 0.7, &.{ .{ 0, 0.3 }, .{ long * 0.45, 1 }, .{ long, 0 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ silk, 0, 1 }, .{ try stamp(gpa, take.seed + 1, 0.5), 0, 0.8 },
    }), 1.7);
}

fn quick(gpa: Gpa, take: Deed) !Samples {
    return clap(gpa, take.seed, 1010);
}

// one stroke, the cords pulled after it: a question, the hotter he is the higher
fn late(gpa: Gpa, take: Deed) !Samples {
    const note = 176 * std.math.pow(f32, 1.19, @floatFromInt(take.gone));
    return signal.bent(try drum(gpa, take.seed, 0.3, &.{
        .{ 0, note * 0.86 }, .{ 0.05, note * 0.9 }, .{ 0.17, note * 1.12 },
    }, 0.25), 2);
}

// a long sleeve and a longer blade
fn cuts(gpa: Gpa, take: Deed) !Samples {
    return matter.rush(gpa, take.seed, 0.16, &.{
        .{ 0, 640 }, .{ 0.06, 2100 }, .{ 0.16, 900 },
    }, 1, &.{ .{ 0, 0.2 }, .{ 0.06, 1 }, .{ 0.16, 0 } });
}

// into the boards: nobody stood there
fn turf(gpa: Gpa, take: Deed) !Samples {
    const chips = try matter.pieces(gpa, take.seed + 1, 0.14, &.{
        .{ 0, 230 }, .{ 0.14, 30 },
    }, 450, 1700, 0.007, &.{ .{ 0, 1 }, .{ 0.14, 0.1 } });
    return matter.sum(gpa, &.{
        .{ try stamp(gpa, take.seed, 0.6), 0, 1 }, .{ chips, 0.004, 0.6 },
    });
}

// wood on wood, and the skin over the coals: loose, then tight, then it cracks like a board
fn met(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const hotter: f32 = @floatFromInt(take.gone - 1);
    const off = 1 + 0.05 * @as(f32, @floatFromInt(take.nth));
    const note = 158 * std.math.pow(f32, 1.42, hotter) * off;
    const skin = try drum(gpa, seed, 0.34 - 0.07 * hotter, &.{.{ 0, note }}, 0.2 + 0.35 * hotter);
    // another place on the drum each time: its rim, its middle, the shell under it
    const place = switch (take.nth) {
        0 => try matter.rush(gpa, seed + 5, 0.16, &.{
            .{ 0, 760 }, .{ 0.16, 420 },
        }, 0.8, &.{ .{ 0, 1 }, .{ 0.06, 0.6 }, .{ 0.16, 0 } }),
        1 => try clap(gpa, seed + 5, 610),
        else => try matter.tear(gpa, seed + 5, 0.06, 8, &.{
            .{ 730, 1, 0.022 }, .{ 1540, 0.8, 0.012 },
        }),
    };
    const shell = try matter.struck(gpa, 0.16, &.{
        .{ 108, 1, 0.1 }, .{ 243, 0.9, 0.06 },
    }, 0.0016);
    const wide = 0.04 + 0.05 * hotter;
    return signal.bent(try matter.sum(gpa, &.{
        .{ skin, 0, 1.2 },
        .{ try clap(gpa, seed + 1, 1210 + 260 * hotter), 0, 0.7 },
        .{ place, if (take.nth == 1) 0.05 else 0.006, 0.7 },
        .{ shell, 0, 0.7 + 0.2 * hotter },
        .{ try matter.blast(gpa, seed + 2, wide, 9500, 1200, 0.3), 0, 0.4 + 0.4 * hotter },
    }), 1.7 + 0.4 * hotter);
}

// the sticks laid over each other and drawn, then held
fn crosses(gpa: Gpa, take: Deed) !Samples {
    const drawn = try matter.grind(gpa, take.seed, 0.16, &.{
        .{ 0, 170 }, .{ 0.16, 330 },
    }, 0.5, &.{
        .{ 520, 1, 0.02 }, .{ 1040, 1, 0.014 }, .{ 1910, 0.6, 0.008 },
    }, &.{ .{ 0, 0.4 }, .{ 0.13, 1 }, .{ 0.16, 0.2 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ drawn, 0, 0.8 }, .{ try clap(gpa, take.seed + 1, 690), 0.165, 1 },
    }), 1.5);
}

fn hits(gpa: Gpa, take: Deed) !Samples {
    const cloth = try matter.rush(gpa, take.seed + 1, 0.12, &.{
        .{ 0, 1600 }, .{ 0.12, 400 },
    }, 0.7, &.{ .{ 0, 1 }, .{ 0.12, 0 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try stamp(gpa, take.seed, 1), 0, 1.3 },
        .{ cloth, 0, 0.9 },
        .{ try clap(gpa, take.seed + 2, 640), 0, 0.5 },
    }), 2);
}

// a wet thumb over the skin: it gives again
fn rubs(gpa: Gpa, take: Deed) !Samples {
    return matter.grind(gpa, take.seed, 0.36, &.{ .{ 0, 240 }, .{ 0.36, 255 } }, 1, &.{
        .{ 196, 1, 0.05 }, .{ 311, 0.8, 0.035 }, .{ 640, 0.5, 0.015 },
    }, &.{ .{ 0, 0 }, .{ 0.15, 1 }, .{ 0.36, 0 } });
}

// lacquered boards on him: a blade knocks and slides off
fn clinks(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.13, &.{
            .{ 472, 1, 0.07 }, .{ 1130, 1, 0.045 }, .{ 2480, 0.6, 0.022 }, .{ 3650, 0.3, 0.012 },
        }, 0.0005), 0, 1 },
        .{ try matter.blast(gpa, take.seed, 0.02, 8000, 2000, 0.1), 0, 0.4 },
    }), 1.5);
}

// the cords let go one side at a time, and the skin hangs and flaps
fn opens(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const cords = try matter.tear(gpa, seed, 0.3, 31, &.{
        .{ 610, 1, 0.02 }, .{ 1420, 0.9, 0.011 }, .{ 2500, 0.4, 0.006 },
    });
    const once = try matter.rush(gpa, seed + 3, 0.12, &.{
        .{ 0, 520 }, .{ 0.12, 330 },
    }, 1, &.{ .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.12, 0 } });
    const again = try matter.rush(gpa, seed + 4, 0.14, &.{
        .{ 0, 440 }, .{ 0.14, 280 },
    }, 1, &.{ .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.14, 0 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ cords, 0, 1.1 },
        .{ try drum(gpa, seed + 1, 0.36, &.{.{ 0, 178 }}, 0.1), 0.1, 1 },
        .{ try drum(gpa, seed + 2, 0.24, &.{.{ 0, 151 }}, 0.05), 0.31, 0.7 },
        .{ once, 0.42, 0.5 },
        .{ again, 0.59, 0.35 },
    }), 1.7);
}

// drawn tight again, tried with one finger
fn shuts(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const cords = try matter.grind(gpa, seed, 0.24, &.{ .{ 0, 90 }, .{ 0.24, 260 } }, 0.6, &.{
        .{ 420, 1, 0.022 }, .{ 890, 0.8, 0.013 }, .{ 1720, 0.4, 0.007 },
    }, &.{ .{ 0, 0.3 }, .{ 0.2, 1 }, .{ 0.24, 0 } });
    return matter.sum(gpa, &.{
        .{ cords, 0, 0.8 },
        .{ try drum(gpa, seed + 1, 0.18, &.{ .{ 0, 168 }, .{ 0.1, 190 } }, 0.15), 0.22, 0.8 },
    });
}

// through the skin; and the sticks start, slow, as they do when the play is over
fn death(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const trunk = try matter.struck(gpa, 0.3, &.{
        .{ 91, 1, 0.2 }, .{ 199, 1, 0.12 }, .{ 447, 0.9, 0.055 }, .{ 1010, 0.6, 0.024 },
    }, 0.0018);
    const skin = try matter.tear(gpa, seed + 1, 0.12, 15, &.{
        .{ 420, 1, 0.022 }, .{ 1090, 1, 0.012 }, .{ 2280, 0.6, 0.007 },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ trunk, 0.07, 1.5 },
        .{ try matter.blast(gpa, seed, 0.13, 6000, 800, 0.35), 0.07, 0.9 },
        .{ skin, 0.004, 1 },
        .{ try clap(gpa, seed + 2, 930), 0, 1.5 },
        .{ try clap(gpa, seed + 3, 940), 0.19, 0.75 },
    }), 2.8);
}

// the shell and the stage under him
fn bursts(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const shell = try matter.tear(gpa, seed + 1, 0.22, 24, &.{
        .{ 330, 1, 0.03 }, .{ 790, 1, 0.017 }, .{ 1720, 0.7, 0.009 },
    });
    const boards = try matter.pieces(gpa, seed + 3, 0.5, &.{
        .{ 0, 170 }, .{ 0.5, 16 },
    }, 480, 1900, 0.016, &.{ .{ 0, 1 }, .{ 0.5, 0.1 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try stamp(gpa, seed, 1), 0, 1.4 },
        .{ shell, 0, 1 },
        .{ try matter.blast(gpa, seed + 2, 0.12, 7000, 700, 0.35), 0, 0.8 },
        .{ boards, 0.06, 0.7 },
        .{ try clap(gpa, seed + 4, 950), 0.13, 0.6 },
        .{ try clap(gpa, seed + 5, 960), 0.235, 0.6 },
    }), 2);
}

const last_blade = 4;

// a blade in the boards, a clap with it; the last one is the last
fn stabs(gpa: Gpa, take: Deed) !Samples {
    const last = take.nth == last_blade;
    const hz = if (last) 890 else 960 + 20 * @as(f32, @floatFromInt(take.nth));
    const chips = try matter.pieces(gpa, take.seed + 2, 0.1, &.{
        .{ 0, 200 },
    }, 450, 1700, 0.007, &.{ .{ 0, 1 }, .{ 0.1, 0 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try clap(gpa, take.seed, hz), 0, 1 },
        .{ try stamp(gpa, take.seed + 1, 1), 0, if (last) 1.2 else 0.7 },
        .{ chips, 0.004, 0.4 },
    }), 1.6);
}

// a splinter of him on the ground
fn lump(gpa: Gpa, take: Deed) !Samples {
    const off = 1 + 0.03 * @as(f32, @floatFromInt(take.seed % 7));
    return matter.struck(gpa, 0.1, &.{
        .{ 412 * off, 1, 0.05 }, .{ 933 * off, 0.8, 0.026 }, .{ 1870 * off, 0.4, 0.012 },
    }, 0.0014);
}
