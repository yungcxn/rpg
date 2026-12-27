//! what flies past him: a hollow bomb with its fuse, splinters, the burning carcass of the comet

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("dice.zig");
const rested = @import("rested.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const Filter = signal.Filter;
const Gpa = std.mem.Allocator;

pub const makers = [_]Maker{
    .{ .name = "sky.bomb", .make = bomb },
    .{ .name = "sky.whizz", .make = whizz },
    .{ .name = "sky.vents", .make = vents },
    .{ .name = "sky.furnace", .make = furnace },
};

const speed_of_sound = 343.0;
const skipped = 4;

/// `speed` in metres a second, nearest `miss` metres away after `near` seconds, heard for `long`
const Pass = struct { speed: f32, miss: f32, near: f32, long: f32 };

/// how long a thing has to sound to be heard for `long` seconds as it comes
fn sounds_for(long: f32, speed: f32) f32 {
    return long * (1 + speed / speed_of_sound) + 0.05;
}

// its path bends pitch, loudness and what the air swallows, as the real delay does
fn passes(gpa: Gpa, source: []const f32, way: Pass) !Samples {
    const out = try signal.silence(gpa, way.long);
    const speed = way.speed;
    const first = @sqrt(speed * way.near * speed * way.near + way.miss * way.miss);
    var air: Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const along = speed * (way.near - now);
        const away = @sqrt(along * along + way.miss * way.miss);
        const place = (now + (first - away) / speed_of_sound) * signal.rate;
        const whole: usize = @intFromFloat(@max(place, 0));
        if (whole + 1 >= source.len) break;
        const share = place - @as(f32, @floatFromInt(whole));
        const value = source[whole] + (source[whole + 1] - source[whole]) * share;
        sample.* = air.next(value, 11000 / (1 + away / 11), 0.7).low * way.miss / away;
    }
    return out;
}

/// `howl` 0 to 1: how far from round it is; it turns `spin` times a second, `depth` of it heard
const Tears = struct { long: f32, hz: f32, howl: f32, spin: f32, depth: f32 };

// air torn by a ball: lines of eddies with rush round them
fn eddies(gpa: Gpa, seed: u32, tears: Tears) !Samples {
    const howl = tears.howl;
    const depth = tears.depth;
    const out = try signal.silence(gpa, tears.long);
    var rng = dice.rng_of(seed, skipped);
    var lines: [3]Filter = @splat(.{});
    var more: [3]Filter = @splat(.{});
    var rush: Filter = .{};
    var wander: Filter = .{};
    var turned: f32 = signal.chance(&rng);
    for (out) |*sample| {
        const side = signal.sine(signal.turn(&turned, tears.spin));
        const loose = 1 + 6 * wander.next(signal.white(&rng), 14, 0.7).low * 0.35;
        const now_hz = tears.hz * loose * (1 + 0.045 * depth * side);
        var value: f32 = 0;
        for (&lines, &more, [_]f32{ 1, 1.62, 2.31 }, [_]f32{ 1, 0.55, 0.3 }) |*a, *b, k, loud| {
            const narrow = a.next(signal.white(&rng), now_hz * k, 7 + 16 * howl).band;
            value += loud * b.next(narrow, now_hz * k, 4 + 9 * howl).band;
        }
        const air = rush.next(signal.white(&rng), tears.hz * 2.6, 0.5).band;
        const swing = 1 - depth * (0.5 - 0.5 * side);
        sample.* = (value * (3 + 9 * howl) + air * (1.1 - 0.7 * howl)) * swing;
    }
    return out;
}

/// a hollow bomb tumbles down, its fuse spits each time it comes round
/// numbers: hz | tumbles | fuse 0 to 1 | seconds
fn bomb(ask: Ask) Error!Samples {
    const hz, const tumbles, const fuse, const long = ask.numbers[0..4].*;
    const speed = 70.0;
    const body = try eddies(ask.gpa, ask.seed +% 51, .{
        .long = sounds_for(long, speed),
        .hz = hz,
        .howl = 0.15,
        .spin = tumbles,
        .depth = 0.85,
    });
    var rng = dice.rng_of(ask.seed +% 53, skipped);
    var burns: Filter = .{};
    var spits: Filter = .{};
    var turned: f32 = 0.2;
    signal.level(body, 0.9);
    for (body) |*sample| {
        const round = 0.5 + 0.5 * signal.sine(signal.turn(&turned, tumbles));
        const spit = @abs(spits.next(signal.white(&rng), 55, 0.7).low) * 14;
        const hiss = burns.next(signal.white(&rng), 3300 + 900 * round, 1.1).band;
        sample.* += hiss * fuse * (0.25 + 0.75 * round * round) * @min(0.3 + spit, 1.6);
    }
    const way: Pass = .{ .speed = speed, .miss = 5, .near = long + 0.01, .long = long };
    return dice.finished(try passes(ask.gpa, body, way), 0.02, 0.003);
}

/// splinters and scrap fly past, each its own way
/// numbers: count | low hz | high hz | seconds
fn whizz(ask: Ask) Error!Samples {
    const count, const low, const high, const long = ask.numbers[0..4].*;
    const out = try signal.silence(ask.gpa, long);
    var rng = dice.rng_of(ask.seed +% 61, skipped);
    for (0..@intFromFloat(count)) |k| {
        const own = dice.spread(&rng, 0.12, 0.3);
        const at = (long - own) * signal.chance(&rng);
        const hz = dice.spread(&rng, low, high);
        const speed = dice.spread(&rng, 60, 170);
        const spin = dice.spread(&rng, 45, 130);
        const flies = try eddies(ask.gpa, ask.seed *% 7 +% @as(u32, @intCast(k)), .{
            .long = own * 1.6 + 0.05,
            .hz = hz,
            .howl = 0.35,
            .spin = spin,
            .depth = 0.75,
        });
        signal.level(flies, 0.9);
        const near = own * dice.spread(&rng, 0.2, 0.6);
        const miss = dice.spread(&rng, 1.2, 4);
        const way: Pass = .{ .speed = speed, .miss = miss, .near = near, .long = own };
        const heard = try passes(ask.gpa, flies, way);
        signal.ends(heard, 0.01, own * 0.4);
        signal.add(out, heard, at, dice.spread(&rng, 0.4, 1));
    }
    return dice.finished(out, 0.002, 0.02);
}

/// a carcass: an iron pot with holes, its fire screams out of them
/// numbers: seconds | hz | holes | metres a second
fn vents(ask: Ask) Error!Samples {
    const long, const hz, const holes, const speed = ask.numbers[0..4].*;
    const sum = try signal.silence(ask.gpa, sounds_for(long, speed));
    var rng = dice.rng_of(ask.seed +% 151, skipped);
    for (0..@intFromFloat(holes)) |_| {
        const own = hz * dice.spread(&rng, 0.7, 1.7);
        const turns = dice.spread(&rng, 7, 10);
        var phase = signal.chance(&rng);
        var pipe: [3]Filter = @splat(.{});
        var wander: Filter = .{};
        for (sum) |*sample| {
            const round = 0.5 + 0.5 * signal.sine(signal.turn(&phase, turns));
            const loose = 1 + 1.6 * wander.next(signal.white(&rng), 23, 0.7).low;
            const white = signal.white(&rng);
            const one = pipe[0].next(white, own * loose, 34).band;
            const three = pipe[1].next(white, own * loose * 2.9, 28).band;
            const rush = pipe[2].next(white, 1500, 0.6).band;
            sample.* += (one * 17 + three * 8 + rush * 0.22) * (0.15 + 0.85 * round * round);
        }
    }
    for (sum) |*sample| sample.* = std.math.tanh(sample.* * 0.8);
    return burned(ask.gpa, sum, long, speed);
}

/// a mass of fire drags its flame: the flame lags, folds and catches again
/// numbers: seconds | flaps a second | hz | metres a second
fn furnace(ask: Ask) Error!Samples {
    const long, const flaps, const hz, const speed = ask.numbers[0..4].*;
    const burns = try signal.silence(ask.gpa, sounds_for(long, speed));
    var rng = dice.rng_of(ask.seed +% 131, skipped);
    var bands: [3]Filter = @splat(.{});
    var phase: f32 = 0;
    var own: f32 = 1;
    for (burns) |*sample| {
        const before = phase;
        if (signal.turn(&phase, flaps * own) < before) own = dice.spread(&rng, 0.7, 1.4);
        // a fold closes slowly and catches at once
        const flame = 0.35 + 0.65 * std.math.pow(f32, 1 - phase, 1.6);
        const white = signal.white(&rng);
        const low = bands[0].next(white, hz * (0.6 + flame), 0.9).low;
        const mid = bands[1].next(white, hz * 3.4 * (0.5 + flame), 0.8).band;
        const high = bands[2].next(white, 2600, 0.6).band;
        sample.* = std.math.tanh((low * 1.6 + mid * 1.1 * flame + high * 0.3 * flame) * flame * 2);
    }
    return burned(ask.gpa, burns, long, speed);
}

// the comet's two come by alike, nearest as they strike
fn burned(gpa: Gpa, source: []const f32, long: f32, speed: f32) !Samples {
    const way: Pass = .{ .speed = speed, .miss = 6, .near = long + 0.01, .long = long };
    return dice.finished(try passes(gpa, source, way), 0.03, 0.003);
}

test "what flies past starts and ends at rest" {
    try rested.check(&makers, &.{
        .{ "sky.bomb", &.{ 250, 11, 0.6, 0.297 } },
        .{ "sky.whizz", &.{ 3, 800, 2300, 0.26 } },
        .{ "sky.vents", &.{ 0.297, 640, 5, 85 } },
        .{ "sky.furnace", &.{ 0.297, 15, 230, 70 } },
    });
}
