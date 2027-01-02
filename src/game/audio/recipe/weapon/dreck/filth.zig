//! what a never washed knife is wet with: cold, stringy, sticky. `seed` picks the take

// never here: a pitch that rises out of a bubble, a low buzz, a shake at 20 to 60 hz
const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");

const Gpa = Track.Gpa;
const Curve = Throat.Curve;
const Samples = signal.Samples;
const Modes = []const matter.Mode;

pub fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

pub fn rng_of(seed: usize) Rng {
    return .init(@as(u32, @truncate(seed)) *% 2654435761 +% 1297);
}

/// another take each time the word comes, and one a level
pub fn take(now: Cue) usize {
    return now.before * 17 + now.number * 5 + now.level * 101 + 9;
}

// a push of noise at a moment: what every small letting go is made of
fn push_at(pushes: Samples, rng: *Rng, when: f32, loud: f32, long: f32) void {
    const start = signal.samples_in(@max(when, 0));
    if (start >= pushes.len) return;
    const count = signal.samples_in(long * 1.4) + 6;
    for (pushes[start..@min(start + count, pushes.len)], 0..) |*push, i| {
        const fades = signal.decay(signal.seconds_at(i), long);
        push.* += (0.35 + 0.65 * signal.white(rng)) * loud * fades;
    }
}

fn rung(gpa: Gpa, pushes: Samples, modes: Modes, dry: f32) !Samples {
    const out = try gpa.alloc(f32, pushes.len);
    for (out, pushes) |*sample, push| sample.* = push * dry;
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        for (out, pushes) |*sample, push| sample.* += mode[1] * ring.next(push, mode[0], mode[2]);
    }
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.0004, 0.01);
    return out;
}

/// tack lets go: a short skin of glue peels, thicker and thicker, and is off with a tick at `hz`
pub fn tack(gpa: Gpa, seed: usize, hz: f32, peel: f32, ring: f32) !Samples {
    const pushes = try signal.silence(gpa, peel + ring * 1.6 + 0.02);
    var rng = rng_of(seed);
    var now: f32 = 0;
    while (now < peel) {
        const share = now / peel;
        push_at(pushes, &rng, now, 0.05 + 0.2 * share * share, 0.0016);
        now += 0.0012 + 0.006 * signal.chance(&rng) * (1.25 - share);
    }
    push_at(pushes, &rng, peel, 1.6, 0.003);
    return rung(gpa, pushes, &.{
        .{ hz, 1, ring },
        .{ hz * 1.71, 0.7, ring * 0.5 },
        .{ hz * 3.13, 0.6, ring * 0.25 },
    }, 0.55);
}

/// a wet snap: a few strands go within 9 ms, then the loose end flaps
pub fn snap(gpa: Gpa, seed: usize, modes: Modes, strands: usize, flap: f32) !Samples {
    const pushes = try signal.silence(gpa, 0.1 + flap * 1.6);
    var rng = rng_of(seed);
    push_at(pushes, &rng, 0, 1.5, 0.004);
    for (1..strands) |k| {
        push_at(
            pushes,
            &rng,
            0.0021 * num(k) + 0.0025 * signal.chance(&rng),
            1.1 - 0.12 * num(k),
            0.003,
        );
    }
    const body = try rung(gpa, pushes, modes, 0.6);
    var band: signal.Filter = .{};
    for (body, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const fall = signal.decay(now, flap * 1.7);
        sample.* += 0.5 * band.next(signal.white(&rng), 900 + 1600 * fall, 1.1).band * fall;
    }
    signal.level(body, 0.9);
    signal.ends(body, 0.0004, 0.008);
    return body;
}

/// a wet sheet comes down: patches land within `spread` seconds, soft over a dull body
pub fn slap(gpa: Gpa, seed: usize, low: f32, bright: f32, spread: f32, patches: usize) !Samples {
    const out = try signal.silence(gpa, spread + 0.2);
    var rng = rng_of(seed);
    for (0..patches) |k| {
        const share = num(k) / num(patches);
        const start = signal.samples_in(spread * share * (0.7 + 0.5 * signal.chance(&rng)));
        const loud = (1 - 0.55 * share) * (0.6 + 0.4 * signal.chance(&rng));
        const fades = 0.06 + 0.05 * signal.chance(&rng);
        var one: signal.Filter = .{};
        const over = bright * (0.7 + 0.6 * signal.chance(&rng));
        for (out[start..], 0..) |*sample, i| {
            const now = signal.seconds_at(i);
            const down = over * (0.35 + 0.65 * signal.decay(now, 0.05));
            sample.* += one.next(
                signal.white(&rng),
                down,
                0.8,
            ).low * loud * signal.decay(now, fades) * @min(1, now / 0.0006);
        }
    }
    const body = try grist.struck(gpa, spread + 0.2, &.{
        .{ low, 1, 0.13 },
        .{ low * 2.17, 0.7, 0.08 },
        .{ low * 3.4, 0.5, 0.04 },
    }, 0.0022);
    signal.level(out, 0.8);
    for (out, body) |*sample, under| sample.* += 0.75 * under;
    signal.level(out, 0.9);
    signal.ends(out, 0.0006, 0.02);
    return out;
}

/// a skin read by what is dragged over it: slow is dark, quick is bright, `speed` 1 as it lies
pub fn drag(
    gpa: Gpa,
    seed: usize,
    long: f32,
    speed: Curve,
    grain: f32,
    lumps: f32,
    modes: Modes,
) !Samples {
    const skin = try signal.silence(gpa, 2.5);
    var rng = rng_of(seed);
    var one: signal.Filter = .{};
    for (skin) |*sample| sample.* = one.next(signal.white(&rng), grain, 0.9).band;
    const pushes = try signal.silence(gpa, long);
    var place: f32 = 0;
    var lump: f32 = 1;
    var glide: f32 = 0;
    var next: f32 = 0;
    for (pushes, 0..) |*sample, i| {
        // grit in it: apart in time, whatever the speed, or a slow hand flutters
        if (signal.seconds_at(i) >= next) {
            lump = 1 + lumps * (2 * signal.chance(&rng) - 1);
            next += 0.0015 + 0.004 * signal.chance(&rng);
        }
        const quick = Throat.at(speed, signal.seconds_at(i));
        place = @mod(place + quick, num(skin.len - 2));
        const whole: usize = @intFromFloat(place);
        const share = place - num(whole);
        const height = skin[whole] + (skin[whole + 1] - skin[whole]) * share;
        glide += (lump - glide) * 0.06;
        sample.* = height * glide * std.math.pow(f32, quick, 0.8);
    }
    const out = try gpa.dupe(f32, pushes);
    for (modes) |mode| {
        var body: signal.Filter = .{};
        for (out, pushes) |*sample, push| sample.* += mode[1] * body.next(
            push,
            mode[0],
            mode[2],
        ).band;
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.003, 0.02);
    return out;
}

/// seconds to the first answer of a room
pub const room = 0.08;
/// what comes in a row falls just behind its answers, or knock and answer together flutter
pub fn behind(second: f32) f32 {
    return @round(second / room) * room + 0.004;
}

// under this many a second grains are heard one by one and flutter: they get quieter, never sparser
const dense = 640;

/// small bits that fall and roll: as matter.pieces, but dense to the end
pub fn crumbs(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    each_second: Curve,
    low: f32,
    high: f32,
    ring: f32,
    vol: Curve,
) !Samples {
    const thick = try gpa.dupe([2]f32, each_second);
    for (thick) |*point| point[1] = @max(point[1], dense);
    return matter.pieces(gpa, seed, seconds, thick, low, high, ring, vol);
}

/// gristle: `each_second` cracks to the break at its end, never so few that they flutter
pub fn crackle(gpa: Gpa, seed: usize, seconds: f32, each_second: f32, modes: Modes) !Samples {
    const count: usize = @intFromFloat(seconds * @max(each_second, dense));
    return grist.tear(gpa, seed, seconds, count, modes);
}

/// fibres part, so many a second that it is one tear; the band moves along `hz`
pub fn rend(
    gpa: Gpa,
    seed: usize,
    long: f32,
    each_second: Curve,
    hz: Curve,
    q: f32,
    vol: Curve,
) !Samples {
    const pushes = try signal.silence(gpa, long + 0.03);
    var rng = rng_of(seed);
    var now: f32 = 0;
    while (now < long) {
        push_at(pushes, &rng, now, Throat.at(vol, now) * (0.5 + 0.5 * signal.chance(&rng)), 0.0028);
        now += signal.wait(&rng, @max(Throat.at(each_second, now), dense)) + 0.0006;
    }
    // the wet between the fibres: without it the holes between two of them flutter
    for (pushes, 0..) |*push, i| {
        const second = signal.seconds_at(i);
        if (second < long) push.* += 0.35 * signal.white(&rng) * Throat.at(vol, second);
    }
    const out = try gpa.alloc(f32, pushes.len);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    for (out, pushes, 0..) |*sample, push, i| {
        const band = Throat.at(hz, signal.seconds_at(i));
        sample.* = one.next(push, band, q).band + 0.6 * two.next(
            push,
            band * 2.7,
            q,
        ).band + 0.15 * push;
    }
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.001, 0.012);
    return out;
}

/// breath through shut teeth
pub fn teeth(gpa: Gpa, seed: usize, long: f32, vol: Curve) !Samples {
    const out = try signal.silence(gpa, long);
    var rng = rng_of(seed);
    var gap: signal.Filter = .{};
    var lip: signal.Filter = .{};
    var mouth: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const raw = signal.white(&rng);
        const wide = gap.next(
            raw,
            3300,
            1.6,
        ).band + 0.5 * lip.next(raw, 5600, 2).band + 0.55 * mouth.next(raw, 1350, 1.8).band;
        sample.* = wide * Throat.at(vol, signal.seconds_at(i));
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.02);
    return out;
}

/// the body that stops it; lines nearer than the lowest is high beat at 40 to 60 hz
pub fn thud(gpa: Gpa, low: f32, long: f32, dull: f32) !Samples {
    return grist.struck(gpa, long * 1.6, &.{
        .{ low, 1, long },
        .{ low * 2.13, 0.8, long * 0.62 },
        .{ low * 3.37, 0.6, long * 0.3 },
        .{ low * 5.3, 0.35, long * 0.12 },
    }, dull);
}
