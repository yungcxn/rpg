//! the sword as one long thin blade: drawn along what grips it, through a body, shaking in the turf

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "sheath.draw", .make = draw },
    .{ .name = "sheath.slice", .make = slice },
    .{ .name = "sheath.quiver", .make = quiver },
};

const line_count = 20;
// over it a line is left out
const most_hz = 11500;

/// its lines, shares of the lowest: the same blade every time
const Blade = struct {
    ratio: [line_count]f32,
    gain: [line_count]f32,

    fn of() Blade {
        var rng: Rng = .init(90210);
        for (0..8) |_| _ = rng.next();
        var out: Blade = undefined;
        for (&out.ratio, &out.gain, 0..) |*ratio, *gain, k| {
            const nth: f32 = @floatFromInt(k);
            // a bar's lines crowd upward: the square of odd numbers, bent by its taper
            ratio.* = std.math.pow(f32, 1 + 0.19 * nth, 1.38) * dice.between(&rng, 0.965, 1.035);
            gain.* = dice.between(&rng, 0.35, 1) / (1 + 0.05 * nth);
        }
        return out;
    }
};

/// the blade driven by `push`: each line a pair that beats, the lowest rings `ring` seconds
fn sings(gpa: std.mem.Allocator, push: []const f32, hz: f32, ring: f32, tilt: f32) Error!Samples {
    const out = try signal.silence(gpa, signal.seconds_at(push.len));
    const blade: Blade = .of();
    for (blade.ratio, blade.gain, 0..) |ratio, gain, k| {
        const own = hz * ratio;
        if (own > most_hz) continue;
        const lasts = ring / (1 + 0.075 * @as(f32, @floatFromInt(k)));
        const loud = gain * std.math.pow(f32, ratio, tilt);
        for ([_]f32{ 1, 1.0045 }, [_]f32{ 1, 0.62 }) |twin, share| {
            var mode: signal.Mode = .{};
            for (out, push) |*sample, force| {
                sample.* += loud * share * mode.next(force, own * twin, lasts);
            }
        }
    }
    return out;
}

/// drawn out along something that grips it: the rub climbs, the blade comes free and rings
/// numbers: seconds, hz of its lowest line, seconds it rings on, grip 0 to 1, how free it comes
fn draw(ask: Ask) Error!Samples {
    const is_held = ask.seconds > 0;
    const long = stuff.lasts(ask, 0, 0.35);
    const hz = ask.number(1, 1500);
    const ring = ask.number(2, 0.6);
    const grip = ask.number(3, 0.4);
    const free = ask.number(4, 1);
    var rng = stuff.for_arms(ask);
    const push = try signal.silence(ask.gpa, if (is_held) long else long + ring);
    const rub = try signal.silence(ask.gpa, signal.seconds_at(push.len));
    var band: signal.Filter = .{};
    var thin: signal.Filter = .{};
    var body: signal.Filter = .{};
    var catches: stuff.Gust = .{};
    const drawn = signal.samples_in(long);
    for (push[0..drawn], rub[0..drawn], 0..) |*force, *sample, i| {
        const share = signal.seconds_at(i) / long;
        const goes = if (is_held) 0.5 else share;
        const swell = if (is_held)
            1
        else
            std.math.pow(f32, share, 1.1) * @min(1, (1 - share) * 26);
        const held = catches.next(&rng, 34, grip * 1.1) * swell;
        const noise = signal.white(&rng) * held;
        force.* = band.next(noise, hz * (0.8 + 1.7 * goes), 0.8).band;
        sample.* = force.* * 0.9 +
            thin.next(noise, hz * (1.5 + 1.7 * goes), 1.6).band * 0.6 +
            body.next(noise, hz * (0.3 + 0.3 * goes), 1).band * 1.5;
    }
    if (!is_held) stuff.shove(push, &rng, long - 0.002, 1.6 * free, 0.0006);
    const out = try sings(ask.gpa, push, hz, ring, 0.1);
    signal.level(out, 1);
    signal.level(rub, 0.55);
    signal.add(out, rub, 0, 1);
    return dice.finished(out, 0.004, @min(0.12, ring * 0.3));
}

/// an edge goes through a body: a bright hiss that falls shut, the steel sings under it
/// numbers: seconds, hz of the blade, ring, how deep the body is 0 to 1
fn slice(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.09);
    const hz = ask.number(1, 1500);
    const ring = ask.number(2, 0.25);
    const deep = ask.number(3, 0.6);
    var rng = stuff.for_arms(ask);
    const push = try signal.silence(ask.gpa, long + ring);
    stuff.shove(push, &rng, 0, 1, 0.0009);
    const edge = try signal.silence(ask.gpa, long + ring);
    var high: signal.Filter = .{};
    var low: signal.Filter = .{};
    var body: signal.Filter = .{};
    for (edge, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = @min(1, now / long);
        const noise = signal.white(&rng);
        const fast = @min(1, now / 0.003) * std.math.pow(f32, 1 - share, 1.4);
        const falls = 5200 * std.math.pow(f32, 0.22, share);
        sample.* = high.next(noise * fast, falls, 0.9).band * 1.6 +
            low.next(noise * fast, falls * 0.42, 1.2).band;
        // what it goes into gives, once
        const gives = @min(1, now / 0.004) * signal.decay(@max(0, now - 0.012), 0.2);
        sample.* += body.next(noise, 250 - 60 * deep, 1.3).band * 3.4 * deep * gives;
    }
    const out = try sings(ask.gpa, push, hz, ring, -0.1);
    signal.level(out, 0.62);
    signal.level(edge, 1);
    signal.add(out, edge, 0, 1);
    return dice.finished(out, 0.0004, 0.05);
}

/// it stands in the ground and shakes: the lines beat as it swings, slower and slower
/// numbers: hz, seconds, swings a second at first, how far it bends in semitones
fn quiver(ask: Ask) Error!Samples {
    const hz = ask.number(0, 900);
    const long = ask.number(1, 0.9);
    const swings = ask.number(2, 17);
    const bend = ask.number(3, 0.9);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    const blade: Blade = .of();
    const heard = 12;
    for (blade.ratio[0..heard], blade.gain[0..heard], 0..) |ratio, gain, k| {
        var phase: f32 = signal.chance(&rng);
        var swing: f32 = 0;
        const lasts = long * 1.25 / (1 + 0.12 * @as(f32, @floatFromInt(k)));
        for (out, 0..) |*sample, i| {
            const now = signal.seconds_at(i);
            const share = now / long;
            const wide = signal.decay(now, long * 2.2);
            const side = signal.sine(signal.turn(&swing, swings * (1 - 0.35 * share)));
            const own = hz * ratio * std.math.pow(f32, 2, side * bend * wide / 12);
            const loud = 1 - 0.62 * wide * (0.5 + 0.5 * side);
            const tone = signal.sine(signal.turn(&phase, own)) * gain;
            sample.* += tone / std.math.pow(f32, ratio, 0.55) * loud *
                signal.decay(now, lasts) * @min(1, now * 900);
        }
    }
    signal.level(out, 1);
    stuff.grain(out, &rng, 0, 420, 0.7, 0.07, 3.2);
    stuff.grain(out, &rng, 0, 2600, 0.6, 0.02, 1.6);
    return dice.finished(out, 0.0004, 0.08);
}
