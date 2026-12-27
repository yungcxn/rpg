//! how his crew is told and makes ready: a drum, the pipe, the flat of blades on the rail

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("dice.zig");
const rested = @import("rested.zig");
const ship_maker = @import("ship_maker.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const spread = dice.spread;
const skipped = 5;

/// `drum <hz of the skin> <strokes of the ruff before the blow> <ms of the ruff>`,
/// `blades <blows> <over ms> <how many swords>`,
/// `pipe <0 the still, held high, 1 low up to high, 2 high falls away> <ms> <hz>`
pub const makers = [_]Maker{
    ship_maker.named("drum", drum),
    ship_maker.named("blades", blades),
    ship_maker.named("pipe", pipe),
};

const stroke_seconds = 0.45;
// a round skin's own notes over its lowest
const skin_ratios = [_]f32{ 1, 1.594, 2.136, 2.653, 3.156, 4.06 };

fn stroke(into: Samples, rng: *Rng, at: f32, skin: f32, loud: f32) void {
    const start = signal.samples_in(at);
    if (start >= into.len) return;
    var modes: [skin_ratios.len]signal.Mode = @splat(.{});
    var wires: signal.Filter = .{};
    for (into[start..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now > stroke_seconds) return;
        const white = signal.white(rng);
        const stick = white * signal.decay(now, 0.007) * 0.25 + @as(f32, if (i == 0) 0.8 else 0);
        // a hard blow draws the skin tighter for a moment
        const tight = skin * (1 + 0.09 * loud * @exp(-now / 0.03));
        var head: f32 = 0;
        for (&modes, skin_ratios, 0..) |*mode, ratio, nth| {
            const order = ship_maker.float(nth);
            const ring = 0.36 / (1 + 0.55 * order);
            head += mode.next(stick, tight * ratio, ring) * (1 + 0.12 * order);
        }
        const buzz = wires.next(white, 2300, 0.6).band * signal.decay(now, 0.13) * 0.4 *
            @min(now / 0.004, 1);
        sample.* += loud * (head + buzz * loud + 0.9 * stick);
    }
}

fn drum(ask: Ask, seed: u32) Error!Samples {
    const skin = ask.number(0, 90);
    const strokes = ask.number(1, 0);
    const ruff = ship_maker.count_of(strokes);
    const seconds = ask.number(2, 0) / 1000;
    var rng = dice.rng_of(seed, skipped);
    const out = try signal.silence(ask.gpa, seconds + stroke_seconds);
    var now: f32 = 0;
    for (0..ruff) |nth| {
        const share = ship_maker.float(nth + 1) / ship_maker.float(ruff + 1);
        const loud = 0.12 + 0.4 * share * spread(&rng, 0.8, 1.1);
        stroke(out, &rng, now, skin * 1.02, loud);
        now += seconds / strokes * spread(&rng, 0.88, 1.12);
    }
    stroke(out, &rng, seconds, skin, 1);
    signal.level(out, 0.95);
    signal.ends(out, 0.0002, 0.05);
    return out;
}

// in the fist that holds it: each blade has its own steel, nobody keeps time
fn blades(ask: Ask, seed: u32) Error!Samples {
    const gpa = ask.gpa;
    const blows = ask.number(0, 5);
    const seconds = ask.number(1, 250) / 1000;
    const swords: u32 = @intFromFloat(ask.number(2, 4));
    var rng = dice.rng_of(seed, skipped);
    const out = try signal.silence(gpa, seconds + 0.3);
    var now: f32 = 0;
    const each_second = blows / seconds;
    while (now < seconds) : (now += signal.wait(&rng, each_second) + 0.012) {
        var one = dice.rng_of(seed +% 61 *% (rng.next() % swords), skipped);
        const steel = spread(&one, 390, 760);
        const loud = spread(&rng, 0.35, 1);
        const ring = spread(&rng, 0.07, 0.19);
        const blow = try matter.struck(gpa, 0.26, &.{
            .{ steel, 0.7, ring },                .{ steel * 2.756, 1, ring * 0.9 },
            .{ steel * 4.1, 0.5, ring * 0.7 },    .{ steel * 5.404, 0.8, ring * 0.6 },
            .{ steel * 8.93, 0.45, ring * 0.35 },
        }, 0.00012);
        const rail = spread(&rng, 230, 330);
        const wood = try matter.struck(gpa, 0.12, &.{
            .{ rail, 1, 0.055 }, .{ rail * 1.8, 0.9, 0.04 }, .{ rail * 3.4, 0.7, 0.02 },
        }, 0.0006);
        signal.add(out, blow, now, 0.5 * loud);
        signal.add(out, wood, now, 0.8 * loud);
    }
    signal.level(out, 0.95);
    signal.ends(out, 0, 0.04);
    return out[0..signal.samples_in(seconds + 0.28)];
}

// its tone by the share of the call
const calls = [_]Throat.Curve{
    &.{ .{ 0, 1.08 }, .{ 0.12, 1.2 }, .{ 0.8, 1.19 }, .{ 1, 1.05 } },
    &.{ .{ 0, 0.94 }, .{ 0.4, 0.97 }, .{ 0.56, 1.3 }, .{ 0.9, 1.31 }, .{ 1, 1.2 } },
    &.{ .{ 0, 1.24 }, .{ 0.25, 1.3 }, .{ 0.5, 1.0 }, .{ 0.75, 0.93 }, .{ 1, 0.7 } },
};
const pressed: Throat.Curve = &.{ .{ 0, 0.7 }, .{ 0.15, 1 }, .{ 0.8, 0.85 }, .{ 1, 0 } };

// breath over a hole into a hollow ball: it hisses first, speaks, and the hand on it bends the tone
fn pipe(ask: Ask, seed: u32) Error!Samples {
    const call = calls[ship_maker.count_of(ask.number(0, 0))];
    const long = ask.number(1, 280) / 1000;
    const hz = ask.number(2, 1650);
    const out = try signal.silence(ask.gpa, long);
    var rng = dice.rng_of(seed, skipped);
    var phase: f32 = 0;
    var tongue: f32 = 0;
    var shake: f32 = 0;
    var ball: signal.Filter = .{};
    var hole: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / long;
        shake += (signal.white(&rng) - shake) * 0.004;
        const tone = hz * Throat.at(call, share) * (1 + 0.16 * shake);
        const white = signal.white(&rng);
        const jet = ball.next(white, tone, 9).band;
        const spit = hole.next(white, 3600, 0.7).band;
        const trill = 1 - 0.4 * (0.5 + 0.5 * signal.sine(signal.turn(&tongue, 23 + 60 * shake)));
        const speaks = @min(@max(now - 0.012, 0) / 0.022, 1);
        const wave = signal.sine(signal.turn(&phase, tone));
        sample.* = Throat.at(pressed, share) * trill *
            (speaks * (0.55 * wave + 0.08 * wave * wave + 1.6 * jet) +
                spit * (0.12 + 0.5 * (1 - speaks)));
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.03);
    return out;
}

test "the drum, the pipe and the blades sound and rest at their ends" {
    try rested.check(&makers, &.{
        .{ "ship.drum", &.{ 104, 0 } },
        .{ "ship.drum", &.{ 98, 7, 260 } },
        .{ "ship.blades", &.{ 5, 230, 2 } },
        .{ "ship.pipe", &.{ 0, 280, 1650 } },
        .{ "ship.pipe", &.{ 1, 570, 1650 } },
        .{ "ship.pipe", &.{ 2, 520, 1650 } },
    });
}
