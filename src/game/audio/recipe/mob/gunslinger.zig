//! the gunslinger's sounds as code, the boiler: steam and water in six pipes, one less each shot

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;
const Part = matter.Part;

pub const gunslinger_notice = Deed.made(notice, 0.62, 0.4, .{ .seed = 4 });
pub const gunslinger_step_1 = Deed.made(step, 0.135, 0.26, .{ .seed = 144 });
pub const gunslinger_step_2 = Deed.made(step, 0.135, 0.26, .{ .seed = 56, .nth = 1 });
pub const gunslinger_paces = Deed.made(paces, 0.18, 0.26, .{ .seed = 49 });
pub const gunslinger_paces_b = Deed.made(paces, 0.18, 0.26, .{ .seed = 141 });
// nth: the pipes still lit
pub const gunslinger_winds_6 = Deed.made(winds, 0.3935, 0.5, .{ .seed = 10, .nth = 6 });
pub const gunslinger_winds_6_b = Deed.made(winds, 0.3935, 0.5, .{ .seed = 14, .nth = 6 });
pub const gunslinger_winds_4 = Deed.made(winds, 0.3935, 0.5, .{ .seed = 30, .nth = 4 });
pub const gunslinger_winds_2 = Deed.made(winds, 0.3935, 0.5, .{ .seed = 50, .nth = 2 });
pub const gunslinger_winds_1 = Deed.made(winds, 0.3935, 0.5, .{ .seed = 64, .nth = 1 });
pub const gunslinger_bang_6 = Deed.made(bang, 0.35, 0.62, .{ .seed = 25, .nth = 6 });
pub const gunslinger_bang_5 = Deed.made(bang, 0.35, 0.62, .{ .seed = 35, .nth = 5 });
pub const gunslinger_bang_4 = Deed.made(bang, 0.35, 0.62, .{ .seed = 45, .nth = 4 });
pub const gunslinger_bang_3 = Deed.made(bang, 0.35, 0.62, .{ .seed = 55, .nth = 3 });
pub const gunslinger_bang_2 = Deed.made(bang, 0.35, 0.62, .{ .seed = 65, .nth = 2 });
pub const gunslinger_bang_1 = Deed.made(bang, 0.35, 0.62, .{ .seed = 75, .nth = 1 });
pub const gunslinger_misfire = Deed.made(misfire, 0.29, 0.5, .{ .seed = 79 });
pub const gunslinger_bounce_1 = Deed.made(bounce, 0.144, 0.3, .{ .seed = 401 });
pub const gunslinger_bounce_2 = Deed.made(bounce, 0.144, 0.3, .{ .seed = 402, .nth = 1 });
pub const gunslinger_bounce_3 = Deed.made(bounce, 0.144, 0.3, .{ .seed = 403, .nth = 2 });
pub const gunslinger_sent = Deed.made(sent, 0.12, 0.3, .{ .seed = 29 });
pub const gunslinger_sent_b = Deed.made(sent, 0.12, 0.3, .{ .seed = 87 });
pub const gunslinger_home = Deed.made(home, 0.44, 0.44, .{ .seed = 35 });
pub const gunslinger_home_b = Deed.made(home, 0.44, 0.44, .{ .seed = 95 });
pub const gunslinger_clinks = Deed.made(clinks, 0.12, 0.4, .{ .seed = 421 });
pub const gunslinger_dry = Deed.made(dry, 0.32, 0.55, .{ .seed = 102 });
pub const gunslinger_opens = Deed.made(opens, 0.41, 0.5, .{ .seed = 111 });
pub const gunslinger_pipe_1 = Deed.made(fill, 0.4, 0.4, .{ .seed = 116, .nth = 1, .lasts = 0.2 });
pub const gunslinger_pipe_2 = Deed.made(fill, 0.4, 0.4, .{ .seed = 123, .nth = 2, .lasts = 0.2 });
pub const gunslinger_pipe_3 = Deed.made(fill, 0.4, 0.4, .{ .seed = 130, .nth = 3, .lasts = 0.2 });
pub const gunslinger_pipe_4 = Deed.made(fill, 0.4, 0.4, .{ .seed = 137, .nth = 4, .lasts = 0.2 });
pub const gunslinger_pipe_5 = Deed.made(fill, 0.4, 0.4, .{ .seed = 144, .nth = 5, .lasts = 0.2 });
pub const gunslinger_pipe_6 = Deed.made(fill, 0.4, 0.4, .{ .seed = 151, .nth = 6, .lasts = 0.2 });
pub const gunslinger_fills_1 = Deed.made(fill, 0.25, 0.27, .{
    .seed = 138,
    .nth = 2,
    .lasts = 0.05,
});
pub const gunslinger_fills_2 = Deed.made(fill, 0.25, 0.27, .{
    .seed = 139,
    .nth = 3,
    .lasts = 0.05,
});
pub const gunslinger_fills_3 = Deed.made(fill, 0.25, 0.27, .{
    .seed = 140,
    .nth = 4,
    .lasts = 0.05,
});
pub const gunslinger_crack_1 = Deed.made(crack, 0.51, 0.66, .{ .seed = 125, .gone = 1 });
pub const gunslinger_crack_2 = Deed.made(crack, 0.59, 0.66, .{ .seed = 152, .gone = 2 });
pub const gunslinger_crack_3 = Deed.made(crack, 0.67, 0.66, .{ .seed = 180, .gone = 3 });
pub const gunslinger_death = Deed.made(strains, 0.95681, 0.6, .{ .seed = 196, .lasts = 0.92 });
pub const gunslinger_bursts = Deed.made(bursts, 1.1, 1.0, .{ .seed = 225 });
pub const gunslinger_falls = Deed.made(falls, 0.26, 0.34, .{ .seed = 431 });
pub const gunslinger_iron = Deed.made(iron, 0.19, 0.24, .{ .seed = 441 });

// iron with water in it: each of the six has its own length, none is a note of the next
const lengths = [_]f32{ 1, 1.19, 0.87, 1.33, 1.07, 0.79 };

fn pipe(which: usize, wet: f32) [5]matter.Mode {
    const hz = 176 * lengths[which % lengths.len];
    return .{
        .{ hz, 1, 0.17 * wet },
        .{ hz * 2.71, 0.9, 0.12 * wet },
        .{ hz * 5.3, 0.7, 0.075 * wet },
        .{ hz * 8.8, 0.45, 0.045 * wet },
        .{ hz * 13.1, 0.3, 0.025 * wet },
    };
}

// a slug of water stops against a bend
fn knock(gpa: Gpa, seed: u32, which: usize) !Samples {
    const water = try matter.rush(gpa, seed, 0.05, &.{ .{ 0, 900 }, .{ 0.05, 420 } }, 1, &.{
        .{ 0, 1 }, .{ 0.05, 0 },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.2, &pipe(which, 0.9), 0.0009), 0, 1 }, .{ water, 0, 0.35 },
    }), 1.5);
}

fn steam(gpa: Gpa, seed: u32, long: f32, hz: Curve, vol: Curve) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.rush(gpa, seed, long, hz, 0.7, vol), 0, 1 },
        .{ try matter.rush(gpa, seed + 1, long, &.{.{ 0, 640 }}, 1.6, vol), 0, 0.35 },
    });
}

// the pressure rises in him: a knock from each of the six, from the ground up, and a lid shut on it
fn notice(gpa: Gpa, take: Deed) !Samples {
    var parts: [lengths.len + 1]Part = undefined;
    parts[0] = .{ try steam(gpa, take.seed, 0.46, &.{ .{ 0, 600 }, .{ 0.46, 2300 } }, &.{
        .{ 0, 0 }, .{ 0.4, 1 }, .{ 0.46, 0 },
    }), 0, 0.4 };
    const places = [_]f32{ 0.02, 0.15, 0.2, 0.31, 0.35, 0.44 };
    for (places, parts[1..], 0..) |place, *part, k| {
        const struck = try knock(gpa, take.seed + 2 + @as(u32, @intCast(k)), k);
        part.* = .{ struck, place - 0.02, 0.35 + 0.9 * place };
    }
    return matter.sum(gpa, &parts);
}

// seconds the pressure stands behind the valve: what is left to the shot is the time to roll
const presses = 0.225;

// as many knocks as he has pairs left, the pressure behind them, then the valve is shut: silence
fn winds(gpa: Gpa, take: Deed) !Samples {
    const places = [_]f32{ 0.86, 0.42, 0.05 };
    const lit = take.nth;
    var parts: [places.len + 1]Part = undefined;
    parts[0] = .{ try steam(gpa, take.seed, presses, &.{ .{ 0, 1300 }, .{ presses, 3000 } }, &.{
        .{ 0, 0 }, .{ presses * 0.9, 1 }, .{ presses, 0.9 },
    }), 0, 0.42 };
    const pairs = (lit + 1) / 2;
    for (places[0..pairs], parts[1..][0..pairs], 0..) |place, *part, k| {
        const struck = try knock(gpa, take.seed + @as(u32, @intCast(k)), k + lit);
        part.* = .{ struck, presses * place, 0.75 };
    }
    return matter.sum(gpa, parts[0 .. pairs + 1]);
}

// the valve is torn open: hard air first, then that pipe runs out behind it
fn bang(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const push = try matter.rush(gpa, seed + 2, 0.13, &.{ .{ 0, 330 }, .{ 0.13, 170 } }, 0.8, &.{
        .{ 0, 1 }, .{ 0.04, 0.7 }, .{ 0.13, 0 },
    });
    const runs_out = try steam(gpa, seed + 3, 0.3, &.{ .{ 0, 2600 }, .{ 0.3, 1100 } }, &.{
        .{ 0, 0 }, .{ 0.06, 1 }, .{ 0.3, 0 },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.blast(gpa, seed, 0.3, 11000, 900, 0.32), 0, 1.3 },
        .{ try matter.struck(gpa, 0.24, &pipe(take.nth, 1.2), 0.0005), 0.001, 0.75 },
        .{ push, 0, 0.9 },
        .{ runs_out, 0.05, 0.4 },
    }), 2);
}

fn misfire(gpa: Gpa, take: Deed) !Samples {
    const coughs = try steam(gpa, take.seed + 1, 0.26, &.{ .{ 0, 1700 }, .{ 0.26, 700 } }, &.{
        .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.07, 0.25 }, .{ 0.12, 0.6 }, .{ 0.26, 0 },
    });
    return matter.sum(gpa, &.{ .{ try knock(gpa, take.seed, 3), 0, 0.9 }, .{ coughs, 0.03, 0.5 } });
}

// a slug off a stone, still wet: it goes on, and says which way it does not
fn bounce(gpa: Gpa, take: Deed) !Samples {
    const off = 1 + 0.11 * @as(f32, @floatFromInt(take.nth));
    const goes = try matter.rush(gpa, take.seed, 0.14, &.{ .{ 0, 2500 }, .{ 0.14, 1300 } }, 1.4, &.{
        .{ 0, 1 }, .{ 0.05, 0.5 }, .{ 0.14, 0 },
    });
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.1, &.{
            .{ 870 * off, 1, 0.045 }, .{ 2190 * off, 0.8, 0.03 }, .{ 3870 * off, 0.4, 0.016 },
        }, 0.0004), 0, 0.8 },
        .{ goes, 0.004, 0.5 },
    });
}

// the slug off your blade: hard, small, gone
fn sent(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.12, &.{
            .{ 1130, 1, 0.07 }, .{ 2870, 0.8, 0.05 }, .{ 4310, 0.4, 0.03 },
        }, 0.0003), 0, 0.8 },
        .{ try matter.blast(gpa, take.seed, 0.07, 6000, 1500, 0.2), 0, 0.5 },
    });
}

// it goes into the pipes: a dent, three of them let go at once
fn home(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const lets_go = try steam(gpa, seed + 3, 0.42, &.{ .{ 0, 3300 }, .{ 0.42, 900 } }, &.{
        .{ 0, 0.4 }, .{ 0.05, 1 }, .{ 0.2, 0.5 }, .{ 0.42, 0 },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.blast(gpa, seed, 0.12, 7000, 800, 0.2), 0, 0.7 },
        .{ try knock(gpa, seed, 0), 0, 0.9 },
        .{ try knock(gpa, seed + 1, 3), 0.05, 0.8 },
        .{ try knock(gpa, seed + 2, 5), 0.13, 0.7 },
        .{ lets_go, 0.02, 0.6 },
    }), 1.4);
}

// a blade on the shut coat: leather over iron, full of water and held by it
fn clinks(gpa: Gpa, take: Deed) !Samples {
    const leather = try matter.rush(gpa, take.seed, 0.05, &.{
        .{ 0, 700 }, .{ 0.05, 300 },
    }, 0.9, &.{
        .{ 0, 1 }, .{ 0.05, 0 },
    });
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.12, &.{
            .{ 233, 0.8, 0.06 }, .{ 631, 1, 0.05 }, .{ 1470, 0.8, 0.03 }, .{ 2960, 0.4, 0.014 },
        }, 0.0006), 0, 0.9 },
        .{ leather, 0, 0.5 },
    });
}

fn paces(gpa: Gpa, take: Deed) !Samples {
    return steam(gpa, take.seed, 0.18, &.{ .{ 0, 700 }, .{ 0.07, 1500 }, .{ 0.18, 800 } }, &.{
        .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.18, 0 },
    });
}

// an iron foot, the water in him goes on for a moment
fn step(gpa: Gpa, take: Deed) !Samples {
    const heel: f32 = if (take.nth == 0) 1 else 0.88;
    const goes_on = try matter.rush(gpa, take.seed, 0.09, &.{ .{ 0, 380 }, .{ 0.09, 620 } }, 3, &.{
        .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.09, 0 },
    });
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.1, &.{
            .{ 143 * heel, 1, 0.06 }, .{ 389 * heel, 0.7, 0.035 }, .{ 911 * heel, 0.4, 0.018 },
        }, 0.002), 0, 1 },
        .{ goes_on, 0.045, 0.3 },
    });
}

// two valves on nothing, and the last air that was in the pipes
fn dry(gpa: Gpa, take: Deed) !Samples {
    const clack = [_]matter.Mode{ .{ 312, 1, 0.03 }, .{ 760, 0.9, 0.02 }, .{ 1690, 0.6, 0.012 } };
    const last_air = try matter.rush(gpa, take.seed, 0.3, &.{
        .{ 0, 1100 }, .{ 0.3, 380 },
    }, 2.4, &.{
        .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.13, 0.35 }, .{ 0.17, 0.7 }, .{ 0.3, 0 },
    });
    // the second as the other hammer falls (system/fight/mob/gunslinger.zig clicks)
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.06, &clack, 0.0006), 0, 0.9 },
        .{ try matter.struck(gpa, 0.06, &clack, 0.0008), 0.155, 0.7 },
        .{ last_air, 0.02, 0.45 },
    });
}

// wet leather thrown open, all six let off what is left
fn opens(gpa: Gpa, take: Deed) !Samples {
    const coat = try matter.rush(gpa, take.seed, 0.12, &.{
        .{ 0, 260 }, .{ 0.05, 720 }, .{ 0.12, 300 },
    }, 0.9, &.{ .{ 0, 0.1 }, .{ 0.045, 1 }, .{ 0.12, 0 } });
    const lets_off = try steam(gpa, take.seed + 1, 0.36, &.{
        .{ 0, 900 }, .{ 0.1, 2300 }, .{ 0.36, 1000 },
    }, &.{ .{ 0, 0 }, .{ 0.1, 1 }, .{ 0.36, 0 } });
    return matter.sum(gpa, &.{ .{ coat, 0, 1 }, .{ lets_off, 0.05, 0.6 } });
}

// water runs into one pipe and stands against the lid
fn fill(gpa: Gpa, take: Deed) !Samples {
    const climbs = take.lasts;
    const hz = 210 * lengths[take.nth % lengths.len];
    const runs = try matter.rush(gpa, take.seed, climbs, &.{
        .{ 0, hz * 3.6 }, .{ climbs, hz * 2.9 },
    }, 0.9, &.{ .{ 0, 0.4 }, .{ climbs * 0.7, 1 }, .{ climbs, 0.5 } });
    return matter.sum(gpa, &.{
        .{ runs, 0, 0.55 }, .{ try knock(gpa, take.seed + 1, take.nth), climbs, 0.9 },
    });
}

// the blade across the open pipes: they are cut, not struck; what is cut leaks on
fn crack(gpa: Gpa, take: Deed) !Samples {
    const n: f32 = @floatFromInt(take.gone);
    const long = 0.4 + 0.08 * n;
    const leaks = try steam(gpa, take.seed + 2, long, &.{
        .{ 0, 4200 }, .{ 0.12, 2600 }, .{ 0.64, 1200 },
    }, &.{ .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.15, 0.5 }, .{ long, 0 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.tear(gpa, take.seed, 0.09, 6, &pipe(take.gone, 0.5)), 0, 0.9 },
        .{ try knock(gpa, take.seed + 1, take.gone + 2), 0.05, 0.8 },
        .{ leaks, 0.03, 0.55 + 0.12 * n },
    }), 1.5);
}

// knocks run from pipe to pipe with nowhere to go, the lids lift
fn strains(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    const places = [_]f32{ 0, 0.21, 0.3, 0.47, 0.53, 0.66, 0.7, 0.79, 0.85, 0.88 };
    var parts: [places.len + 1]Part = undefined;
    parts[0] = .{ try steam(gpa, take.seed, long, &.{ .{ 0, 900 }, .{ long, 4200 } }, &.{
        .{ 0, 0.2 }, .{ long * 0.75, 0.8 }, .{ long - 0.09, 1 }, .{ long - 0.05, 0 },
    }), 0, 0.6 };
    for (places, parts[1..], 1..) |place, *part, k| {
        const struck = try knock(gpa, take.seed + @as(u32, @intCast(k)), k * 2 + k / 3);
        part.* = .{ struck, place * (long - 0.06), 0.4 + 0.6 * place };
    }
    return matter.sum(gpa, &parts);
}

// the shell gives: one crack, the whole load of steam, iron comes down
fn bursts(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const shell = try matter.struck(gpa, 0.34, &.{
        .{ 93, 1, 0.26 }, .{ 141, 0.9, 0.17 }, .{ 326, 0.6, 0.09 },
    }, 0.004);
    const comes_down = try matter.pieces(gpa, seed + 2, 0.9, &.{
        .{ 0, 40 }, .{ 0.9, 7 },
    }, 420, 2100, 0.07, &.{ .{ 0, 0.4 }, .{ 0.2, 1 }, .{ 0.9, 0.3 } });
    const load = try steam(gpa, seed + 3, 1.0, &.{ .{ 0, 2400 }, .{ 1.0, 600 } }, &.{
        .{ 0, 0 }, .{ 0.1, 1 }, .{ 1.0, 0 },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.blast(gpa, seed, 0.75, 12000, 420, 0.5), 0, 1.6 },
        .{ shell, 0.002, 0.9 },
        .{ try matter.struck(gpa, 0.4, &pipe(3, 2), 0.0005), 0, 0.6 },
        .{ comes_down, 0.12, 0.55 },
        .{ load, 0.1, 0.45 },
    }), 2.2);
}

// what is left of him goes over: empty pipes on turf
fn falls(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.weight(gpa, 120, 58, 0.18), 0, 0.5 },
        .{ try matter.struck(gpa, 0.26, &pipe(1, 0.7), 0.0022), 0, 0.8 },
        .{ try matter.struck(gpa, 0.16, &pipe(4, 0.4), 0.0016), 0.06, 0.4 },
        .{ try matter.rush(gpa, take.seed, 0.2, &.{ .{ 0, 700 }, .{ 0.2, 260 } }, 0.7, &.{
            .{ 0, 1 }, .{ 0.2, 0 },
        }), 0.004, 0.4 },
    });
}

// one gun comes down apart from him
fn iron(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.13, &pipe(5, 0.6), 0.0013), 0, 0.8 },
        .{ try matter.struck(gpa, 0.1, &pipe(5, 0.35), 0.0016), 0.09, 0.35 },
        .{ try matter.pieces(gpa, take.seed, 0.1, &.{.{ 0, 90 }}, 500, 1500, 0.006, &.{
            .{ 0, 1 }, .{ 0.1, 0 },
        }), 0.005, 0.3 },
    });
}
