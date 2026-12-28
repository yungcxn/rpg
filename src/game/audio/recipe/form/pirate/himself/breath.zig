//! who drowned and who nearly did: lungs full of sea draw air, a man coughs it up, a last breath

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const cries = @import("../captain/cries.zig");
const dice = @import("../captain/dice.zig");
const Man = @import("../captain/Man.zig");
const rested = @import("../captain/rested.zig");
const sailors = @import("../captain/sailors.zig");
const ship_maker = @import("../captain/ship_maker.zig");
const wet_grain = @import("../captain/wet_grain.zig");
const black_water = @import("black_water.zig");
const himself_drawn = @import("drawn.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const spread = dice.spread;
const bubble = black_water.bubble;

pub const makers = [_]Maker{
    himself_drawn.named("lungs", lungs),     himself_drawn.named("cough", cough),
    himself_drawn.named("leather", leather), ship_maker.named("gasp", gasp),
};

/// lungs that have stood full of sea draw air: it whistles past folds that will not part, water
/// rattles in the windpipe
/// numbers: seconds | metres of throat | hz of the folds | how wet 0 to 1
fn lungs(ask: Ask, rng: *Rng) Error!Samples {
    const long, const length, const hz, const wet = ask.numbers[0..4].*;
    const throat: Throat = .{
        .seconds = long,
        .length = length,
        .seed = rng.next(),
        .hz = &.{ .{ 0, hz * 0.7 }, .{ long * 0.6, hz * 1.15 }, .{ long, hz * 1.5 } },
        .vol = &.{ .{ 0, 0 }, .{ long * 0.12, 0.45 }, .{ long * 0.72, 1 }, .{ long, 0 } },
        .press = &.{ .{ 0, 0.1 }, .{ long * 0.7, 0.55 }, .{ long, 0.2 } },
        .open = &.{ .{ 0, 0.25 }, .{ long * 0.5, 0.75 }, .{ long, 0.5 } },
        .hump = &.{ .{ 0, 0.75 }, .{ long, 0.35 } },
        .tight = &.{ .{ 0, 0.75 }, .{ long * 0.5, 0.45 }, .{ long, 0.6 } },
        .breath = &.{ .{ 0, 2.6 }, .{ long, 2.2 } },
        .jet = &.{ .{ 0, 0.25 }, .{ long, 0.4 } },
        .wild = &.{.{ 0, 0.5 }},
        .flutter_hz = &.{ .{ 0, 24 }, .{ long, 39 } },
        .flutter = &.{ .{ 0, wet }, .{ long * 0.8, wet * 0.5 } },
        .bright = 4200,
        .chest = 0.15,
    };
    const out = try throat.render(ask.gpa);
    var now: f32 = 0.02;
    while (now < long * 0.85) {
        bubble(out, now, spread(rng, 330, 900), 0.22 * wet * signal.chance(rng), 0.1);
        now += signal.wait(rng, 70 * wet + 2);
    }
    return out;
}

/// water in the wrong pipe: the folds burst open, air tears through, then they fall shut on a
/// voice
/// numbers: hz | seconds | how wet 0 to 1 | how much voice 0 to 1
fn cough(ask: Ask, rng: *Rng) Error!Samples {
    const hz, const long, const wet, const voiced = ask.numbers[0..4].*;
    const tail = 0.22 * voiced;
    const throat: Throat = .{
        .seconds = long,
        .length = 0.165,
        .seed = rng.next(),
        .hz = &.{ .{ 0, hz * 1.5 }, .{ long * 0.3, hz * 1.1 }, .{ long, hz * 0.62 } },
        .vol = &.{
            .{ 0, 0.2 },            .{ 0.006, 1 },          .{ 0.045, 0.5 },
            .{ long * 0.42, 0.55 }, .{ long * 0.75, tail }, .{ long, 0 },
        },
        .press = &.{
            .{ 0, 0.9 }, .{ 0.03, 0.15 }, .{ long * 0.45, 0.75 * voiced }, .{ long, 0.3 },
        },
        .open = &.{ .{ 0, 0.35 }, .{ 0.03, 0.8 }, .{ long * 0.6, 0.45 }, .{ long, 0.2 } },
        .hump = &.{ .{ 0, 0.3 }, .{ long, 0.42 } },
        .tight = &.{.{ 0, 0.42 }},
        .breath = &.{ .{ 0, 3.4 }, .{ 0.05, 2.4 }, .{ long * 0.5, 0.5 }, .{ long, 1 } },
        .jet = &.{ .{ 0, 0.3 }, .{ 0.05, 0.12 }, .{ long * 0.5, 0.02 } },
        .wild = &.{ .{ 0, 0.7 }, .{ long, 0.35 } },
        .chest = 0.45,
        .bright = 3600,
        .drive = 0.6,
    };
    const out = try throat.render(ask.gpa);
    for (0..@intFromFloat(9 * wet)) |_| {
        const at = 0.012 + long * 0.5 * signal.chance(rng);
        const spit = spread(rng, 700, 2300);
        wet_grain.knock(out, rng, at, spit, 1.4, 0.007, 0.5 * signal.chance(rng));
        bubble(out, at, spread(rng, 420, 1100), 0.2 * signal.chance(rng), 0.1);
    }
    return out;
}

/// wet felt and leather bend under a hand
/// numbers: seconds | hz of the body | slips a second
fn leather(ask: Ask, rng: *Rng) Error!Samples {
    const long, const hz, const slips = ask.numbers[0..3].*;
    return matter.grind(ask.gpa, rng.next(), long, &.{
        .{ 0, slips }, .{ long * 0.6, slips * 1.8 }, .{ long, slips * 0.8 },
    }, 1, &.{
        .{ hz, 1, 0.03 },          .{ hz * 1.7, 0.8, 0.02 },
        .{ hz * 2.9, 0.5, 0.012 }, .{ hz * 4.7, 0.3, 0.007 },
    }, &.{ .{ 0, 0.2 }, .{ long * 0.3, 1 }, .{ long * 0.7, 0.6 }, .{ long, 0 } });
}

/// men draw breath and it is cut
/// numbers: men | ms
fn gasp(ask: Ask, name_seed: u32) Error!Samples {
    const seconds = ask.number(1, 300) / 1000;
    const seed = sailors.by_numbers(ask, name_seed);
    const out = try signal.silence(ask.gpa, seconds);
    var rng: Rng = .init(seed *% 2654435761 +% 7);
    for (0..5) |_| _ = rng.next();
    for (0..ship_maker.count_of(ask.number(0, 1))) |k| {
        const long = seconds * (0.72 + 0.28 * signal.chance(&rng)) * 1000;
        const man: Man = .{
            .length = 0.15 + 0.045 * signal.chance(&rng),
            .hz = 210 * (1 + 0.5 * signal.white(&rng)),
            .whisper = 0.86,
            .rasp = 0.7,
            .effort = 0.4,
            .wet = 0.25,
            .seed = seed +% @as(u32, @intCast(k)) *% 907,
        };
        const said = try man.shouts(ask.gpa, .{
            .phones = &.{
                .{ .mouth = cries.mouth.u, .ms = long * 0.35, .loud = 0.12, .air = 0.6 },
                .{ .mouth = cries.mouth.o, .ms = long * 0.25, .loud = 0.3, .air = 0.8 },
                .{ .mouth = cries.mouth.e, .ms = long * 0.25, .loud = 0.65, .air = 1 },
                .{ .mouth = cries.mouth.i, .ms = long * 0.15, .air = 1.2 },
            },
            .pitch = &.{ .{ 0, 0.8 }, .{ 1, 1.7 } },
        });
        const heard = said[0..@min(said.len, signal.samples_in(long / 1000))];
        signal.add(out, heard, seconds - long / 1000, 0.6);
    }
    signal.level(out, 0.95);
    signal.ends(out, 0.01, 0.006);
    return out;
}

test "lungs, a cough, a gasp and wet leather sound, start and end at rest" {
    try rested.check(&makers, &.{
        .{ "morph.lungs", &.{ 0.42, 0.2, 215, 0.6 } },
        .{ "morph.cough", &.{ 205, 0.16, 1, 0.5 } },
        .{ "morph.leather", &.{ 0.13, 420, 60 } },
        .{ "ship.gasp", &.{ 1, 95 } },
        .{ "ship.gasp", &.{ 7, 75 } },
    });
}
