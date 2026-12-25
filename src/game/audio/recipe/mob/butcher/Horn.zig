//! an ox horn blown by what cannot blow: lips beating on the air of a raw cone, whole or split

const std = @import("std");
const Rng = @import("engine:Rng.zig");
const signal = @import("engine:audio/made/signal.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Curve = Throat.Curve;

const Horn = @This();

seed: u32,
seconds: f32,
// its bore; blown it speaks 1.6 to 1.8 times that, the lips push the note up
hz: f32,
// how tight the lips are to that: 0.8 slack, 1.1 speaks, 1.4 pressed
lips: Curve = &.{.{ 0, 1.1 }},
// breath against the lips, 0 to 1
blow: Curve,
// what comes out, 0 to 1: a tongue or a hand that stops it
vol: Curve,
// air that only passes through
air: Curve = &.{.{ 0, 0.12 }},
// his chest shakes the breath: how much, how often
growl: Curve = &.{.{ 0, 0.3 }},
growl_hz: f32 = 43,
// the crack in its wall: 0 none, 1 it stands open
split: Curve = &.{.{ 0, 0 }},

// the lips already beat when the tongue lets go
const warm = 0.05;
const bell_dull = 0.3;
const bell_back = 0.93;
const lip_rest = 0.08;
const lip_ring = 7.0;
const narrow = 4.0;
// where along the bore the crack is
const crack_at = 0.41;

pub fn render(self: Horn, gpa: std.mem.Allocator) !signal.Samples {
    const out = try signal.silence(gpa, self.seconds);
    const before = signal.samples_in(warm);
    var rng: Rng = .init(self.seed *% 7919 +% 3);
    var bore: signal.Delay(1024) = .{};
    var lip: f32 = lip_rest;
    var lip_speed: f32 = 0;
    var bell: f32 = 0;
    var shake: Shake = .{};
    var hiss: signal.Filter = .{};
    var leak: signal.Filter = .{};
    var hide: signal.Filter = .{};
    var deep: signal.Filter = .{};
    const around = 0.5 * signal.rate / self.hz - 1.8 - (1 - bell_dull) / bell_dull;

    for (0..out.len + before) |i| {
        const now = @as(f32, @floatFromInt(i)) / signal.rate - warm;
        const noise = signal.white(&rng);
        shake.next(&rng, self.growl_hz);
        const gap = shake.gap * Throat.at(self.split, now);
        const chest = 1 - Throat.at(self.growl, now) * shake.now();
        const mouth = 2 * Throat.at(self.blow, now) * chest * (1 + 0.07 * noise);

        // out to the bell and back upside down; an open crack lets some out on the way
        const gone = bore.read(around);
        bell += (gone - bell) * bell_dull;
        const lost = bore.read(around * crack_at) * 0.5 * gap;
        const back = -bell_back * bell * (1 - 0.6 * gap) - lost;

        // breath squeezes through the lips, the column pushes back
        const drop = mouth - 2 * back;
        const slit = narrow * @max(lip, 0);
        const speed = 0.5 * (@sqrt(slit * slit + 4 * @abs(drop)) - slit);
        const flow = @max(lip, 0) * speed * std.math.sign(drop);
        const front = back + narrow * flow;
        const pushed = mouth - (front + back);

        const slips = 1 + 0.07 * gap * shake.wander;
        const tune = std.math.tau * self.hz * Throat.at(self.lips, now) * slips;
        const pull = tune * tune * (lip_rest + pushed - lip) - tune / lip_ring * lip_speed;
        lip_speed += pull / signal.rate;
        lip += lip_speed / signal.rate;
        if (lip < 0) lip_speed *= 0.5;
        lip = @max(lip, -0.05);
        bore.write(front);

        if (i < before) continue;
        const rush = hiss.next(noise, 520 + 2 * self.hz, 0.9);
        const passes = Throat.at(self.air, now) * (0.4 + 2 * @abs(flow));
        const air = (rush.band + 0.4 * rush.low) * passes;
        const spits = leak.next(noise, 1250, 2).band * gap * (0.12 + 1.1 * @abs(flow));
        const leaves = std.math.tanh((gone - 0.9 * bell) * (0.8 + 0.8 * gap)) * chest * chest;
        const heard = deep.next(hide.next(leaves + air + spits, 3900, 0.7).low, 95, 0.7).high;
        out[i - before] = heard * Throat.at(self.vol, now);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.002, 0.012);
    return out;
}

// what is never even in him: the chest that shakes the breath, the crack that opens and shuts
const Shake = struct {
    phase: f32 = 0,
    deep: f32 = 0.7,
    gap: f32 = 1,
    gap_aim: f32 = 1,
    wander: f32 = 0,

    fn next(self: *Shake, rng: *Rng, hz: f32) void {
        self.phase += hz / signal.rate * (0.7 + 0.6 * signal.chance(rng));
        self.gap += (self.gap_aim - self.gap) * 0.012;
        if (self.phase < 1) return;
        self.phase -= 1;
        self.deep = 0.4 + 0.6 * signal.chance(rng);
        self.gap_aim = if (signal.chance(rng) < 0.6) 1 else 0.25;
        self.wander = 2 * signal.chance(rng) - 1;
    }

    fn now(self: Shake) f32 {
        return self.deep * (0.5 - 0.5 * @cos(self.phase * std.math.tau));
    }
};
