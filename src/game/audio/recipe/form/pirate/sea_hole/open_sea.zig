//! a ball punches a hole into the open sea: it stands open, claps shut, a jet, the drop comes back

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("../captain/dice.zig");
const wet_grain = @import("../captain/wet_grain.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const rate: f32 = signal.rate;
const between = dice.between;
const spread = dice.spread;
const finished = dice.finished;
const lump = wet_grain.knock;

pub const makers = [_]Maker{
    .{ .name = "splash.bowl", .make = bowl },
    .{ .name = "splash.slam", .make = slam },
    .{ .name = "splash.needle", .make = needle },
    .{ .name = "splash.plop", .make = plop },
};

fn by_take(ask: Ask) Rng {
    const take: u32 = @truncate(ask.take);
    var rng: Rng = .init(ask.seed *% 2654435761 +% take *% 7919 +% 57);
    for (0..4) |_| _ = rng.next();
    return rng;
}

/// 0 at `from`, 1 at `to`, smooth between
fn ramp(now: f32, from: f32, to: f32) f32 {
    const share = std.math.clamp((now - from) / (to - from), 0, 1);
    return share * share * (3 - 2 * share);
}

/// whole until `from`, then it dies in `long` seconds
fn kept(now: f32, from: f32, long: f32) f32 {
    return if (now < from) 1 else signal.decay(now - from, long);
}

/// torn water is never even: a loudness that wanders about 1
const Torn = struct {
    slow: signal.Filter = .{},

    fn next(self: *Torn, rng: *Rng, hz: f32, depth: f32) f32 {
        const wave = self.slow.next(signal.white(rng), hz, 0.6).low * @sqrt(rate / hz) * 0.5;
        return @max(0.04, 1 + depth * wave);
    }
};

/// noise under a falling or rising top, two filters steep
const Mass = struct {
    one: signal.Filter = .{},
    two: signal.Filter = .{},
    floor: signal.Filter = .{},

    fn next(self: *Mass, rng: *Rng, top: f32, bottom: f32) f32 {
        const low = self.two.next(self.one.next(signal.white(rng), top, 0.7).low, top, 0.7).low;
        return self.floor.next(low, bottom, 0.7).high * @sqrt(4000 / top);
    }
};

/// air shut in water: minnaert's hz; in white water the foam round it damps it `foam` times faster
fn bubble(out: Samples, at: f32, hz: f32, gain: f32, rise: f32, foam: f32) void {
    const radius = 3.26 / hz;
    const alone = 0.13 / radius + 0.0072 * std.math.pow(f32, radius, -1.5);
    // a great one alone rings on for fifteen turns, in broken water it is torn after three or four
    const damping = foam * @max(alone, hz * 0.16);
    const start = signal.samples_in(@max(at, 0));
    if (start >= out.len) return;
    var phase: f32 = 0;
    for (out[start..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const left = @exp(-damping * now);
        if (left < 0.002) return;
        const swept = hz * (1 + rise * @min(damping * now, 3));
        sample.* += signal.sine(signal.turn(&phase, swept)) * left * gain * @min(1, now * hz);
    }
}

/// the ball punches a bowl into the sea: a hard slap, air torn in behind it, its hollow deeper as
/// the bowl grows; open it breathes; as the walls come it climbs and is choked. hz of the open bowl
/// | seconds until the walls meet | seconds it grows | breath 0..1
fn bowl(ask: Ask) Error!Samples {
    const hz = ask.number(0, 130);
    const open = ask.number(1, 0.46);
    const grows = ask.number(2, 0.12);
    const breath = ask.number(3, 0.4);
    var rng = by_take(ask);
    const out = try signal.silence(ask.gpa, open + 0.012);
    var skin: Mass = .{};
    var rim: Mass = .{};
    var hollow: [3]signal.Filter = @splat(.{});
    var torn: Torn = .{};
    var walls: Torn = .{};
    const closing = @min(0.15, open * 0.42);
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const slap = skin.next(&rng, 700 + 7000 * @exp(-now / 0.007), 300) *
            signal.decay(now, 0.045);
        const shut = std.math.clamp((now - open + closing) / closing, 0, 1);
        const shuts = std.math.pow(f32, shut, 1.7);
        // a tube shut at its foot: the shorter, the higher, its next note three times the first
        const note = hz * (1 + 4.2 * @exp(-now / (grows * 0.4)) + 2.6 * shuts);
        const drawn = signal.white(&rng) * torn.next(&rng, 27, 0.7);
        var tube: f32 = 0;
        for (&hollow, [_]f32{ 1, 2.9, 4.7 }, [_]f32{ 1, 0.42, 0.2 }) |*one, ratio, loud| {
            tube += one.next(drawn, note * ratio, 5).band * loud * 2.4 / @sqrt(note * ratio / 300);
        }
        const early = ramp(now, 0.004, 0.03) *
            (kept(now, 0.03, grows * 3.2) * (1 - breath) + breath * 0.5);
        const pulled = shuts * 1.15;
        const runs = rim.next(&rng, 2400, 700) * walls.next(&rng, 40, 1) * ramp(now, 0.02, 0.1) *
            (0.1 + 0.3 * shuts);
        sample.* = slap * 2.6 + tube * (early * 1.5 + pulled) + runs;
    }
    for (0..7) |_| {
        const at = between(&rng, 0.01, 0.1);
        lump(out, &rng, at, spread(&rng, 1400, 4200), 0.9, 0.009, between(&rng, 0.1, 0.45));
    }
    return finished(out, 0.0003, 0.01);
}

/// the walls of the bowl meet: many flat hands of water within a hundredth of a second, the air
/// they caught breaks up. size 0..1 | hz of the caught air | churn 0..1
fn slam(ask: Ask) Error!Samples {
    const size = ask.number(0, 0.8);
    const hz = ask.number(1, 118);
    const churn = ask.number(2, 0.6);
    var rng = by_take(ask);
    const long = 0.3 + 0.3 * size;
    const out = try signal.silence(ask.gpa, long);
    var body: Mass = .{};
    var torn: Torn = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const top = 300 + (3900 - 1000 * size) * @exp(-now / (0.026 + 0.016 * size));
        sample.* = body.next(&rng, top, 80) * @min(1, now / 0.0012) *
            signal.decay(now, 0.14 + 0.16 * size) * torn.next(&rng, 60, 0.5) * 1.5;
    }
    for (0..6) |k| {
        const at = 0.013 * size * signal.chance(&rng) * @as(f32, if (k == 0) 0 else 1);
        lump(out, &rng, at, spread(&rng, 650, 3000), 0.5, 0.03, between(&rng, 0.7, 1.5));
    }
    for ([_]f32{ 1, 1.23, 1.58, 2.07, 2.9, 3.8 }, 0..) |ratio, k| {
        const at = 0.009 + 0.011 * @as(f32, @floatFromInt(k)) * between(&rng, 0.5, 1.5);
        const own = hz * ratio * between(&rng, 0.94, 1.06);
        bubble(out, at, own, 0.36 / @sqrt(ratio), 0.04, 1.9);
    }
    var now: f32 = 0.03;
    while (now < long * 0.9) : (now += signal.wait(&rng, 20 + 320 * churn * (1 - now / long))) {
        const left = 1 - now / long;
        const small = spread(&rng, hz * 2, 1700);
        bubble(out, now, small, 0.34 * left * signal.chance(&rng) * @sqrt(300 / small), 0.03, 1.5);
    }
    return finished(out, 0.0003, long * 0.3);
}

/// a thin jet out of the middle: pressed through a point it whips up, then breaks into beads. hz |
/// seconds | how many beads a second it breaks into
fn needle(ask: Ask) Error!Samples {
    const hz = ask.number(0, 2300);
    const long = ask.number(1, 0.38);
    const often = ask.number(2, 46);
    var rng = by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    var thin: [2]signal.Filter = @splat(.{});
    var edge: signal.Filter = .{};
    var foot: Mass = .{};
    var torn: Torn = .{};
    var bead: f32 = 1;
    var next: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / long;
        if (now > next) {
            next = now + between(&rng, 0.5, 1.5) / (often * (1 + share));
            bead = between(&rng, 0.35, 1.1);
        }
        bead *= 1 - 0.0045 * ramp(share, 0.15, 0.5);
        const shoots = 0.42 + 0.58 * ramp(now, 0, 0.035) - 0.22 * share;
        const noise = signal.white(&rng) * torn.next(&rng, 130, 0.6);
        const line = thin[0].next(noise, hz * shoots, 2.6).band +
            0.6 * thin[1].next(noise, hz * 1.7 * shoots, 2.2).band;
        const spits = edge.next(noise, 4300, 0.8).band * 0.35;
        const lifts = foot.next(&rng, 700, 220) * signal.decay(now, 0.12) * 0.6;
        const whole = @min(1, now / 0.005) * std.math.pow(f32, 1 - share, 1.5);
        const broken = 1 + (bead - 1) * ramp(share, 0.12, 0.4);
        sample.* = ((line + spits) * broken + lifts) * whole;
    }
    return finished(out, 0.001, 0.05);
}

/// the round drop comes down whole: a slap, a small cup of water, and it shuts. hz | weight 0..1
fn plop(ask: Ask) Error!Samples {
    const hz = ask.number(0, 320);
    const weight = ask.number(1, 0.6);
    var rng = by_take(ask);
    const out = try signal.silence(ask.gpa, 0.3);
    lump(out, &rng, 0, 1500 - 500 * weight, 0.6, 0.016, 1.3);
    lump(out, &rng, 0.004, hz * 1.5, 0.6, 0.05, 1.3);
    bubble(out, 0.026, hz, 0.45, 0.03, 1.1);
    bubble(out, 0.034, hz * between(&rng, 1.3, 1.5), 0.3, 0.02, 1.4);
    bubble(out, 0.052, hz * between(&rng, 2, 2.4), 0.12, 0.03, 2);
    lump(out, &rng, 0.03, hz * 2.6, 0.7, 0.03, 0.7);
    var now: f32 = 0.05;
    while (now < 0.24) : (now += signal.wait(&rng, 60)) {
        const left = 1 - now / 0.26;
        lump(out, &rng, now, spread(&rng, 1300, 3900), 0.9, 0.007, 0.35 * left *
            signal.chance(&rng));
    }
    return finished(out, 0.0004, 0.06);
}

test "a hole in the sea is heard: each of its sounds starts and ends at rest" {
    const t = std.testing;
    const asked = [_]struct { []const u8, []const f32 }{
        .{ "splash.bowl", &.{ 178, 0.462, 0.07, 0.22 } },
        .{ "splash.slam", &.{ 0.6, 150, 0.4 } },
        .{ "splash.needle", &.{ 2500, 0.3, 52 } },
        .{ "splash.plop", &.{ 360, 0.5 } },
    };
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    for (makers, asked) |maker, one| {
        try t.expectEqualStrings(maker.name, one[0]);
        const out = try maker.make(.{ .gpa = arena.allocator(), .numbers = one[1], .seed = 1 });
        var most: f32 = 0;
        for (out) |sample| most = @max(most, @abs(sample));
        try t.expect(most > 0.8 and most < 1);
        try t.expect(@abs(out[0]) < 0.02 and @abs(out[out.len - 1]) < 0.02);
    }
}
