//! the wet earth he is full of: torn turf, a bank that slides, a sack set down, ground under it

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "dead.turf", .make = turf },
    .{ .name = "dead.slump", .make = slump },
    .{ .name = "dead.sack", .make = sack },
    .{ .name = "dead.ground", .make = ground },
    .{ .name = "dead.earth", .make = earth },
};

/// a foot pulled through grass: blades tear one by one, earth grinds under it, it catches
/// numbers: seconds, how deep 0 to 1, how often it catches
fn turf(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.4);
    const deep = ask.number(1, 0.4);
    const catches = ask.number(2, 3);
    var rng = stuff.by_take(ask);
    const out = try signal.silence(ask.gpa, long + 0.03);
    var pull: f32 = 0.6;
    var goal: f32 = 1;
    var now: f32 = 0;
    while (now < long) {
        if (signal.chance(&rng) < catches / 90.0) goal = dice.between(&rng, 0.12, 1);
        pull += (goal - pull) * 0.16;
        const share = now / long;
        const shaped = pull * @min(1, share * 9) * @min(1, (1 - share) * 3.4);
        const blade = dice.spread(&rng, 1300, 4200);
        const ring = dice.between(&rng, 0.004, 0.011);
        stuff.grain(out, &rng, now, blade, 1.6, ring, 0.42 * shaped * (1.1 - deep));
        if (signal.chance(&rng) < 0.3 + 0.5 * deep) {
            const clod = dice.spread(&rng, 170, 760);
            stuff.grain(out, &rng, now, clod, 1.1, 0.012 + 5 / clod, shaped * (0.4 + 1.5 * deep));
        }
        now += signal.wait(&rng, 230 + 160 * pull);
    }
    return dice.finished(out, 0.006, 0.05);
}

/// ground that gives way: a crack runs, the mass slides, what lay on it comes after
/// numbers: seconds, size 0 to 1, second it is at its worst
fn slump(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.8);
    const size = ask.number(1, 0.6);
    const worst = ask.number(2, 0.08);
    var rng = stuff.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    var low: signal.Filter = .{};
    var low2: signal.Filter = .{};
    var sway: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const rises = @min(1, now / worst);
        const falls = if (now > worst) signal.decay(now - worst, long * 0.95) else 1;
        const rolls = @max(0.1, 1 + 26 * sway.next(signal.white(&rng), 9, 0.7).low);
        const top = 110 + 420 * rises * falls + 130 * (1 - size);
        const mass = low.next(signal.white(&rng), top, 0.8).low;
        sample.* = low2.next(mass, 58, 0.7).high * rises * rises * falls * rolls * (1.2 + size);
    }
    // clods and stones, thick at the worst of it, single ones at the end
    var now: f32 = worst * 0.4;
    while (now < long - 0.05) {
        const falls = if (now > worst) signal.decay(now - worst, long * 1.3) else now / worst;
        const heavy = signal.chance(&rng);
        const hz = 210 * std.math.pow(f32, 8, 1 - heavy * heavy);
        const loud = (0.2 + heavy) * (0.25 + falls) * dice.between(&rng, 0.4, 1);
        stuff.grain(out, &rng, now, hz, 1.5, 0.01 + 6 / hz, loud * 0.9);
        stuff.grain(out, &rng, now, hz * 3.2, 0.9, 0.007, loud * 0.9);
        now += signal.wait(&rng, 12 + 95 * falls * (0.5 + size));
    }
    return dice.finished(out, 0.001, 0.09);
}

/// a sack of wet earth set down: it gives, then sits. numbers: weight 0 to 1, how wet, seconds
fn sack(ask: Ask) Error!Samples {
    const mass = ask.number(0, 0.5);
    const wet = ask.number(1, 0.3);
    const long = ask.number(2, 0.2);
    var rng = stuff.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    const hz = 175 - 70 * mass;
    var body: signal.Filter = .{};
    var skin: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const meets = @min(1, now / (0.003 + 0.004 * mass));
        const noise = signal.white(&rng);
        const deep = body.next(noise, hz * (1 + 0.6 * @exp(-now * 50)), 1.5).band;
        const top = skin.next(noise, 700 * (1 - 0.4 * mass), 0.6).band;
        sample.* = meets * (deep * 3 * signal.decay(now, long * 0.8) +
            top * 1.1 * signal.decay(now, 0.05 + 0.03 * mass));
    }
    var now: f32 = 0.012;
    while (now < long - 0.02) : (now += signal.wait(&rng, 80)) {
        const loud = 0.5 * (1 - now / long);
        stuff.grain(out, &rng, now, dice.spread(&rng, 300, 1100 + 1400 * wet), 1.6, 0.012, loud);
    }
    return dice.finished(out, 0.0004, 0.03);
}

/// the ground under a great weight: a push below, heard on a small speaker too
/// numbers: hz it falls from, hz it falls to, seconds, how grainy
fn ground(ask: Ask) Error!Samples {
    const hz = ask.number(0, 130);
    const down = ask.number(1, 58);
    const out = try matter.weight(ask.gpa, hz, down, ask.number(2, 0.24));
    var rng = stuff.by_take(ask);
    const rough = ask.number(3, 0.4);
    var slow: signal.Filter = .{};
    for (out) |*sample| sample.* *= 1 + rough * 9 * slow.next(signal.white(&rng), 70, 0.7).low;
    return dice.finished(out, 0.001, 0.03);
}

/// turf bursts and comes down in clods. numbers: seconds, clods a second, low hz, high hz, front
fn earth(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.4);
    const each = ask.number(1, 60);
    const low = ask.number(2, 160);
    const high = ask.number(3, 900);
    const front = ask.number(4, 1);
    var rng = dice.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    // roots part first, the more the nearer the burst
    for (0..stuff.whole(14 * front)) |_| {
        const at = 0.03 * @sqrt(signal.chance(&rng));
        stuff.grain(out, &rng, at, dice.spread(&rng, 500, 2400), 1.2, 0.007, 0.5 * front);
    }
    stuff.grain(out, &rng, 0.012, 330, 0.5, 0.07, 2.4 * front);
    stuff.grain(out, &rng, 0.014, 1100, 0.5, 0.03, 0.9 * front);
    var now: f32 = 0.03;
    while (now < long - 0.03) {
        const share = now / long;
        const heavy = signal.chance(&rng);
        const hz = low * std.math.pow(f32, high / low, 1 - heavy * heavy);
        stuff.grain(out, &rng, now, hz, 1.4, 0.012 + 6 / hz, (0.3 + heavy) * (1.1 - share));
        stuff.grain(out, &rng, now, hz * 3.1, 0.8, 0.005, 0.25 * (1 - share));
        now += signal.wait(&rng, each * (1.15 - share));
    }
    return dice.finished(out, 0.0004, 0.05);
}
