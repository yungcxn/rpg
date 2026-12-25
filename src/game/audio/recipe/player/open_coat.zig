//! the player's levels as sounds made in code: his boots strike fire, a foe catches, the wind

const std = @import("std");
const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");
const Gpa = std.mem.Allocator;

const Made = layered.Made;
const Samples = signal.Samples;

// boots tear the turf, the fire takes with a whoomp, dry stalks crackle, it goes out in a hiss
pub const boot_strike: Made = .of(2.1, strike, .{9});
pub const boot_catch: Made = .of(1.6, catches, .{10});
pub const boot_through: Made = .of(1.6, through, .{11});
// each is a little lower and longer than the one before
pub const level_up_2: Made = .of(1.6, rise, .{ 5, 0 });
pub const level_up_3: Made = .of(1.6, rise, .{ 6, 1 });
pub const level_up_4: Made = .of(1.6, rise, .{ 7, 2 });
pub const level_up_5: Made = .of(1.6, rise, .{ 8, 3 });

const loud = 0.8;

const turf: Sweep = .{
    .seconds = 0.13,
    .hz = .{ 900, 3300 },
    .q = 0.9,
    .rise = 0.01,
    .fall = 0.05,
    .gain = 1.1,
};
const dies: Sweep = .{
    .seconds = 0.55,
    .hz = .{ 4200, 2500 },
    .q = 0.6,
    .rise = 0.08,
    .fall = 0.16,
    .gain = 0.16,
};
const dragged: Sweep = .{
    .seconds = 0.2,
    .hz = .{ 700, 4200 },
    .q = 1.2,
    .rise = 0.05,
    .fall = 0.06,
    .gain = 1.3,
};

fn strike(gpa: Gpa, seed: u32) !Samples {
    var rng: Rng = .init(seed);
    const out = try signal.silence(gpa, 2.1);
    sweep(out, &rng, 0, turf);
    thud(out, 0.01, 105, 0.16, 0.6);
    whoomp(out, &rng, 0.09, 0.8, 70);
    crackle(out, &rng, 0.25, 1.35, 22, 0.55);
    sweep(out, &rng, 1.5, dies);
    return finished(out);
}

fn catches(gpa: Gpa, seed: u32) !Samples {
    var rng: Rng = .init(seed);
    const out = try signal.silence(gpa, 1.6);
    whoomp(out, &rng, 0, 1.1, 60);
    crackle(out, &rng, 0.12, 1.45, 26, 0.5);
    return finished(out);
}

fn through(gpa: Gpa, seed: u32) !Samples {
    var rng: Rng = .init(seed);
    const out = try signal.silence(gpa, 1.6);
    sweep(out, &rng, 0, dragged);
    whoomp(out, &rng, 0.07, 1.35, 52);
    crackle(out, &rng, 0.16, 1.4, 28, 0.5);
    return finished(out);
}

const first_clap = 0.3;
const clap_every = 0.11;
const claps = 5;

// the wind swells round him, the old coat flaps, the new one's hem snaps straight
fn rise(gpa: Gpa, seed: u32, step: u8) !Samples {
    var rng: Rng = .init(seed);
    const lower = std.math.pow(f32, 0.94, @floatFromInt(step));
    const longer: f32 = @floatFromInt(step + 2);
    const out = try signal.silence(gpa, 1.6);
    whoosh(out, &rng, 0, 1.15, .{ 240 * lower, 900 * lower }, 2.2, 1.5);
    whoosh(out, &rng, 0.2, 0.8, .{ 900 * lower, 2600 * lower }, 3, 0.35);
    for (0..claps) |k| {
        const late: f32 = if (k % 2 == 1) 0.02 else 0;
        const at = first_clap + clap_every * @as(f32, @floatFromInt(k)) + late;
        clap(out, &rng, at, 0.25 + 0.06 * @as(f32, @floatFromInt(k % 3)));
    }
    clap(out, &rng, 0.98, 1.2);
    thud(out, 0.99, 88 * lower, 0.35, 0.4 + 0.1 * longer);
    return finished(out);
}

fn swell(now: f32, up: f32, fall: f32) f32 {
    return @min(1, now / up) * @exp(-@max(0, now - up) / fall);
}

const Sweep = struct { seconds: f32, hz: [2]f32, q: f32, rise: f32, fall: f32, gain: f32 };

fn sweep(out: Samples, rng: *Rng, at: f32, how: Sweep) void {
    var filter: signal.Filter = .{};
    for (window(out, at, how.seconds), 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const hz = how.hz[0] * std.math.pow(f32, how.hz[1] / how.hz[0], now / how.seconds);
        const band = filter.next(signal.white(rng), hz, how.q).band * how.q;
        sample.* += band * swell(now, how.rise, how.fall) * how.gain;
    }
}

// cloth through the air: swells and falls, flutters
fn whoosh(out: Samples, rng: *Rng, at: f32, seconds: f32, hz: [2]f32, q: f32, gain: f32) void {
    var filter: signal.Filter = .{};
    var phase: f32 = 0;
    for (window(out, at, seconds), 0..) |*sample, i| {
        const share = signal.seconds_at(i) / seconds;
        const arch = @sin(std.math.pi * share);
        const flutter = 1 + 0.45 * signal.sine(signal.turn(&phase, 17 + 14 * share)) * share;
        const middle = hz[0] + (hz[1] - hz[0]) * arch;
        const band = filter.next(signal.white(rng), middle, q).band * q;
        sample.* += band * std.math.pow(f32, @max(0, arch), 1.6) * flutter * gain;
    }
}

// a hem snaps straight: a dry clap, its body under it
fn clap(out: Samples, rng: *Rng, at: f32, gain: f32) void {
    var dry: signal.Filter = .{};
    var body: signal.Filter = .{};
    for (window(out, at, 0.22), 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const top = dry.next(signal.white(rng), 2100, 0.8).band * 0.8 * swell(now, 0.0008, 0.016);
        const low = body.next(signal.white(rng), 520, 1.1).band * 1.1 * swell(now, 0.001, 0.045);
        sample.* += (top + 0.8 * low) * gain;
    }
}

fn thud(out: Samples, at: f32, hz: f32, seconds: f32, gain: f32) void {
    var phase: f32 = 0;
    for (window(out, at, seconds), 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const wave = signal.sine(signal.turn(&phase, hz * (1 + 1.2 * @exp(-now / 0.018))));
        const out_soft = @min(1, (seconds - now) / 0.04);
        sample.* += wave * swell(now, 0.002, seconds * 0.3) * out_soft * gain;
    }
}

// the fire takes: air sucked in and let go over a deep push
fn whoomp(out: Samples, rng: *Rng, at: f32, gain: f32, low: f32) void {
    var filter: signal.Filter = .{};
    for (window(out, at, 0.42), 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const off = (now - 0.07) / 0.07;
        const band = filter.next(signal.white(rng), 260 + 1900 * @exp(-off * off), 0.8).band * 0.8;
        sample.* += band * swell(now, 0.06, 0.11) * 1.5 * gain;
    }
    thud(out, at + 0.035, low, 0.3, 0.8 * gain);
}

// dry stalks: pops of all sizes, never even, over a low breathing roar
fn crackle(out: Samples, rng: *Rng, at: f32, seconds: f32, each_second: f32, gain: f32) void {
    const part = window(out, at, seconds);
    var roar: signal.Filter = .{};
    for (part, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const hz = 330 + 130 * @sin(std.math.tau * 2.3 * now);
        const breath = 1 + 0.35 * @sin(std.math.tau * 7.1 * now);
        const band = roar.next(signal.white(rng), hz, 0.8).band * 0.8;
        sample.* += band * 0.5 * gain * breath * lasting(now, seconds);
    }
    var next = signal.wait(rng, each_second);
    while (next < seconds - 0.06) : (next += signal.wait(rng, each_second)) {
        const hz = 1500 + 3700 * signal.chance(rng);
        const fall = 0.002 + 0.006 * signal.chance(rng);
        const size = (0.5 + 2.1 * signal.chance(rng)) * gain * lasting(next, seconds);
        var pop: signal.Filter = .{};
        for (window(part, next, 0.03), 0..) |*sample, i| {
            const band = pop.next(signal.white(rng), hz, 2).band * 2;
            sample.* += band * swell(signal.seconds_at(i), 0.0004, fall) * size;
        }
    }
}

fn lasting(now: f32, seconds: f32) f32 {
    return @min(1, now / 0.08) * @min(1, (seconds - now) / (seconds * 0.35));
}

fn window(out: Samples, at: f32, seconds: f32) Samples {
    const from = @min(out.len, signal.samples_in(at));
    return out[from..@min(out.len, from + signal.samples_in(seconds))];
}

fn finished(out: Samples) Samples {
    for (out) |*sample| sample.* = std.math.tanh(sample.* * 1.3);
    signal.no_offset(out);
    signal.ends(out, 0.001, 0.06);
    signal.level(out, loud);
    return out;
}
