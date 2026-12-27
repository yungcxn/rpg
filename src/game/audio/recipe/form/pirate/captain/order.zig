//! how he orders: the glass drawn, a bell, "Below!", the chain and the oak of the bow that comes

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("dice.zig");
const rested = @import("rested.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const Filter = signal.Filter;

pub const makers = [_]Maker{
    .{ .name = "sky.draw", .make = draw },
    .{ .name = "sky.bell", .make = bell },
    .{ .name = "sky.word", .make = word },
    .{ .name = "sky.links", .make = links },
    .{ .name = "sky.timber", .make = timber },
};

// the glass, the bell and the voice were picked with draws of their own, not dice.rng_of's
fn rng_of(seed: u32) Rng {
    var rng: Rng = .init(seed *% 2654435761 +% 197);
    for (0..4) |_| _ = rng.next();
    return rng;
}

const click_seconds = 0.0005;

// metal on metal: in and out again, nothing stands still after it
fn click(now: f32) f32 {
    if (now < 0 or now > click_seconds) return 0;
    return @sin(std.math.tau * now / click_seconds);
}

/// one tube of a spyglass runs out of the other and seats on its collar
/// numbers: seconds | metres of air in it from | to | hz of the collar | grit 0 to 1 | how hard it
/// seats | seconds it rings
fn draw(ask: Ask) Error!Samples {
    const long, const from, const to, const collar, const grit, const seat, const ring =
        ask.numbers[0..7].*;
    const out = try signal.silence(ask.gpa, long + ring * 1.6 + 0.05);
    var rng = rng_of(ask.seed +% 43);
    var felt: Filter = .{};
    var soft: f32 = 0;
    var air: signal.Delay(512) = .{};
    var brass: [6]signal.Mode = @splat(.{});
    var next: f32 = 0;
    var slip: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = std.math.clamp(now / long, 0, 1);
        const pull = @sin(std.math.pi * share * 0.86);
        const runs = if (now < long) std.math.pow(f32, pull, 1.3) else 0;
        if (now >= next and now < long) {
            next = now + dice.spread(&rng, 0.6, 1.5) / (90 + 260 * runs);
            slip = dice.spread(&rng, 0.3, 1);
        }
        slip *= 0.93;
        const rubs = felt.next(signal.white(&rng), 2500, 0.55).band * runs * (1 - 0.4 * grit) +
            slip * grit * 0.9 * signal.white(&rng);
        const after = now - long;
        const hit = seat * (click(after) + 0.45 * click(after - 0.011));
        // the air in it grows longer: its note sinks as it is drawn, and stands when it seats
        const metres = from + (to - from) * share;
        soft += (air.read(4 * metres / 343 * signal.rate * 0.5 - 1) - soft) * 0.62;
        const column = rubs * 0.8 + hit * 0.8 - soft * 0.86;
        air.write(column);
        var metal: f32 = 0;
        for (
            &brass,
            [_]f32{ 0.42, 1, 1.37, 1.94, 2.6, 3.3 },
            [_]f32{ 0.8, 1, 0.8, 0.55, 0.35, 0.2 },
        ) |*mode, ratio, part| {
            const push = rubs * 0.035 + hit * 0.5;
            metal += part * mode.next(push, collar * ratio, ring / @sqrt(ratio));
        }
        sample.* = column * 0.8 + metal * 0.6;
    }
    return dice.finished(out, 0.003, 0.02);
}

// hum, prime, tierce, quint, nominal and what lies over: ratio, loudness, share of the ring
const bell_partials = [_][3]f32{
    .{ 0.5, 0.4, 1.5 },
    .{ 1, 0.7, 0.9 },
    .{ 1.19, 1, 0.8 },
    .{ 1.51, 0.45, 0.5 },
    .{ 2, 1.3, 0.62 },
    .{ 2.52, 0.7, 0.4 },
    .{ 2.66, 0.65, 0.36 },
    .{ 3.02, 1, 0.34 },
    .{ 4.16, 0.8, 0.24 },
    .{ 5.42, 0.6, 0.17 },
    .{ 6.79, 0.42, 0.12 },
    .{ 8.2, 0.3, 0.09 },
    .{ 9.7, 0.2, 0.06 },
};

/// bronze struck by iron
/// numbers: hz of its strike note | seconds its hum stands | ms the clapper stays on it | dirt 0
/// to 1: cracked, buzzing bronze
fn bell(ask: Ask) Error!Samples {
    const hz, const ring, const hard_ms, const dirt = ask.numbers[0..4].*;
    const hard = hard_ms / 1000;
    const out = try signal.silence(ask.gpa, ring);
    var rng = rng_of(ask.seed +% 29);
    for (bell_partials) |partial| {
        const beats = 1 + 0.0016 + 0.0035 * signal.chance(&rng);
        for ([_]f32{ 1, beats }, [_]f32{ 1, 0.7 }) |twin, part| {
            var mode: signal.Mode = .{};
            const own = hz * partial[0] * twin;
            // a soft clapper cannot reach what is higher than it is short
            const reached = 1 / (1 + std.math.pow(f32, own * hard * 1.1, 2));
            for (out, 0..) |*sample, i| {
                const push: f32 = if (i == 0) 1 else 0;
                sample.* += partial[1] * part * reached * mode.next(push, own, ring * partial[2]);
            }
        }
    }
    signal.level(out, 0.9);
    var clank: Filter = .{};
    var rattle: Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const hits = clank.next(signal.white(&rng), hz * 4.5, 0.6).band * signal.decay(now, 0.02);
        // the crack opens and shuts with the swing of the wall
        const bent = @abs(sample.*) * rattle.next(signal.white(&rng), hz * 5, 0.7).band;
        sample.* += hits * 0.8 + bent * dirt * 2;
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.0002, ring * 0.3);
    return out;
}

// "below": at a share of the word the mouth is so open, the tongue so far, the tube so narrow, the
// voice so loud; the numbers lie on each vowel's first two formants in Throat's own tube
const Mouth = struct { at: f32, open: f32, hump: f32, tight: f32, loud: f32 };
const below = [_]Mouth{
    .{ .at = 0, .open = 0.03, .hump = 0.65, .tight = 0.6, .loud = 0 },
    .{ .at = 0.05, .open = 0.8, .hump = 0.7, .tight = 0.8, .loud = 0.7 },
    .{ .at = 0.2, .open = 0.06, .hump = 0.38, .tight = 0.8, .loud = 0.55 },
    .{ .at = 0.34, .open = 0.2, .hump = 0.32, .tight = 0.94, .loud = 1 },
    .{ .at = 0.66, .open = 0.2, .hump = 0.32, .tight = 0.94, .loud = 1 },
    .{ .at = 0.86, .open = 0.06, .hump = 0.42, .tight = 0.94, .loud = 0.5 },
    .{ .at = 1, .open = 0.06, .hump = 0.42, .tight = 0.94, .loud = 0 },
};
const below_seconds: f32 = 0.58;

/// a man shouts "Below!" over the water
/// numbers: the word, the page had others too | hz of the shout | how slow, 1 as said | how torn
/// his voice is, 0 to 1
fn word(ask: Ask) Error!Samples {
    _, const middle, const slow, const torn = ask.numbers[0..4].*;
    var man = rng_of(ask.seed +% 3);
    const shout = middle * dice.spread(&man, 0.95, 1.06);
    const seed = ask.seed *% 5 +% 1;
    var rng = rng_of(seed);
    const long = below_seconds * slow;
    var open: [below.len][2]f32 = undefined;
    var hump: [below.len][2]f32 = undefined;
    var tight: [below.len][2]f32 = undefined;
    var vol: [below.len][2]f32 = undefined;
    for (below, 0..) |mouth, k| {
        const at = mouth.at * long;
        open[k] = .{ at, mouth.open };
        hump[k] = .{ at, mouth.hump };
        tight[k] = .{ at, mouth.tight };
        // the breath is spent at the front
        vol[k] = .{ at, mouth.loud * (1.15 - 0.6 * mouth.at) };
    }
    const top = dice.spread(&rng, 0.13, 0.24);
    // a shout is thrown: up into it, held by force, gone as the breath goes
    const hz = [_][2]f32{
        .{ 0, shout * dice.spread(&rng, 0.62, 0.8) },
        .{ long * top, shout * dice.spread(&rng, 1.1, 1.24) },
        .{ long * 0.45, shout * dice.spread(&rng, 1, 1.12) },
        .{ long * 0.7, shout * dice.spread(&rng, 0.9, 1) },
        .{ long, shout * dice.spread(&rng, 0.68, 0.8) },
    };
    const voice: Throat = .{
        .seconds = long,
        .length = 0.17,
        .seed = seed,
        .hz = &hz,
        .vol = &vol,
        .press = &.{.{ 0, 0.9 }},
        .open = &open,
        .hump = &hump,
        .tight = &tight,
        .breath = &.{ .{ 0, 0.3 }, .{ long * 0.2, 0.16 }, .{ long, 0.5 } },
        .wild = &.{ .{ 0, 0.6 * torn }, .{ long * 0.4, 0.5 * torn }, .{ long, torn } },
        .sub = &.{ .{ 0, 0.1 }, .{ long * 0.5, 0.5 * torn }, .{ long, 0.8 * torn } },
        .chest = 0.1,
        .drive = 0.9,
        .bright = 6000,
    };
    const out = try voice.render(ask.gpa);
    // the ring of a voice that is forced, 2 to 4 khz
    var ring: Filter = .{};
    for (out) |*sample| sample.* += 1.5 * ring.next(sample.*, 2700, 1.1).band;
    signal.level(out, 0.9);
    signal.ends(out, 0.003, 0.02);
    signal.level(out, 0.9);
    return out;
}

/// a chain: each link strikes its neighbour and both ring
/// numbers: seconds | strikes | hz of a link | seconds it rings | the share of it that comes as one
/// heap
fn links(ask: Ask) Error!Samples {
    const long, const strikes, const hz, const ring, const heap = ask.numbers[0..5].*;
    const out = try signal.silence(ask.gpa, long + ring * 1.4);
    var rng = dice.rng_of(ask.seed +% 97, 4);
    for (0..@intFromFloat(strikes)) |k| {
        const share = (@as(f32, @floatFromInt(k)) + signal.chance(&rng)) / strikes;
        const piled = signal.chance(&rng) < heap;
        const at = if (piled) 0.5 * long * share * share else long * std.math.pow(f32, share, 1.4);
        const loud = dice.spread(&rng, 0.25, 1) * (1 - 0.6 * share);
        for ([_]f32{ 1, 1.13 }) |neighbour| {
            const own = hz * dice.spread(&rng, 0.8, 1.35) * neighbour;
            var modes: [4]signal.Mode = @splat(.{});
            for (out[signal.samples_in(at)..], 0..) |*sample, i| {
                const now = signal.seconds_at(i);
                if (now > ring * 1.3) break;
                const push: f32 = if (now < 0.00025) 0.4 + 0.3 * signal.white(&rng) else 0;
                var value: f32 = 0;
                // a link is a bent bar joined to itself
                for (
                    &modes,
                    [_]f32{ 1, 1.52, 2.76, 4.4 },
                    [_]f32{ 1, 0.7, 0.55, 0.25 },
                ) |*mode, ratio, part| {
                    value += part * mode.next(push, own * ratio, ring / @sqrt(ratio));
                }
                sample.* += value * loud * 0.5;
            }
        }
    }
    return dice.finished(out, 0, 0.03);
}

/// a hull bends: pegged oak slips tooth by tooth, no two alike
/// numbers: seconds | slips a second | at the end of them | hz of the plank
fn timber(ask: Ask) Error!Samples {
    const long, const slips, const ends_at, const hz = ask.numbers[0..4].*;
    const slipping = [_][2]f32{ .{ 0, slips }, .{ long * 0.7, ends_at }, .{ long, slips * 0.8 } };
    const loud = [_][2]f32{ .{ 0, 0.2 }, .{ long * 0.35, 1 }, .{ long * 0.7, 0.8 }, .{ long, 0 } };
    const modes = [_]matter.Mode{
        .{ hz * 0.46, 0.9, 0.05 },
        .{ hz, 1, 0.045 },
        .{ hz * 1.63, 0.8, 0.035 },
        .{ hz * 2.7, 0.6, 0.025 },
        .{ hz * 4.1, 0.35, 0.016 },
    };
    return matter.grind(ask.gpa, ask.seed, long, &slipping, 0.75, &modes, &loud);
}

test "an order's sounds start and end at rest" {
    try rested.check(&makers, &.{
        .{ "sky.draw", &.{ 0.045, 0.15, 0.28, 1950, 0, 1.4, 0.14 } },
        .{ "sky.bell", &.{ 246, 1.4, 0.6, 0.4 } },
        .{ "sky.word", &.{ 4, 285, 0.85, 0.8 } },
        .{ "sky.links", &.{ 0.22, 13, 540, 0.06, 0.1 } },
        .{ "sky.timber", &.{ 0.22, 13, 20, 280 } },
    });
}
