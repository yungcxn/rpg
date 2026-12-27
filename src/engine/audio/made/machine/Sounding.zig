//! a machine layer's source as it sounds, a sample at a time: tones, a motor, an arc, struck steel

const std = @import("std");
const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");
const LayerSpec = @import("engine:audio/made/machine/LayerSpec.zig");

const Sounding = @This();

const rate = signal.rate;
const tau = std.math.tau;

rng: Rng,
drift: Wander,
phases: [LayerSpec.most_copies]f32,
// noise: the value held; an arc: how hard this half wave struck; a crackle: what is left
force: f32 = 0,
last: f32 = 0,
shift: u16 = 0x4001,
arc_low: signal.Filter = .{},
arc_high: signal.Filter = .{},
grains: [32]Grain = @splat(.{}),
next_grain: usize = 0,
// samples a maker gave, taken so far
taken: usize = 0,

pub fn init(source: LayerSpec.Source, seed: u32) Sounding {
    var rng = LayerSpec.rng_of(seed);
    var phases: [LayerSpec.most_copies]f32 = undefined;
    for (&phases) |*one| one.* = signal.chance(&rng);
    if (source != .saw) phases = @splat(0);
    const drawn = signal.white(&rng);
    return .{
        .rng = rng,
        .drift = .init(seed +% 171),
        .phases = phases,
        .force = if (source == .clock) drawn else 0,
    };
}

pub fn next(self: *Sounding, spec: *const LayerSpec, now: f32) f32 {
    var hz = spec.hz.get(now);
    if (spec.drift) |drift| {
        hz *= std.math.pow(f32, 2, self.drift.next(drift.hz) * drift.cents / 1200);
    }
    return switch (spec.source) {
        .sine => signal.sine(signal.turn(&self.phases[0], hz)),
        .tri => 1 - 4 * @abs(signal.turn(&self.phases[0], hz) - 0.5),
        .saw => |saw| self.next_saws(hz, @intFromFloat(saw.copies.get(now)), saw.cents.get(now)),
        .sq => |square| self.next_square(hz, square.duty.get(now)),
        .fm => |fm| self.next_fm(hz, fm.ratio, fm.index.get(now), fm.feedback.get(now)),
        .motor => |motor| self.next_motor(hz, motor.teeth.get(now), motor.wear.get(now)),
        .arc => |arc| self.next_arc(hz, arc.top.get(now), arc.mains.get(now)),
        .noise => signal.white(&self.rng),
        .clock => self.next_clock(hz),
        .metal => self.next_metal(hz),
        .steel, .modes => struck(spec, hz, now),
        .crackle => self.next_crackle(hz),
        .shards => |shards| self.next_shards(
            hz,
            shards.low.get(now),
            shards.high.get(now),
            shards.ring,
        ),
        .ticks => |ticks| self.next_ticks(
            hz,
            ticks.hz.get(now),
            ticks.ring_ms.get(now) / 1000,
            now,
        ),
        .made => |made| self.next_given(made.samples),
    };
}

fn next_given(self: *Sounding, samples: []const f32) f32 {
    if (self.taken == samples.len) return 0;
    defer self.taken += 1;
    return samples[self.taken];
}

fn next_saws(self: *Sounding, hz: f32, copies: usize, cents: f32) f32 {
    var sum: f32 = 0;
    for (self.phases[0..copies], 0..) |*phase, k| {
        const place = if (copies == 1) 0 else @as(f32, @floatFromInt(k)) /
            @as(f32, @floatFromInt(copies - 1)) * 2 - 1;
        // a cent is 1.000578 times the hz
        const own = hz * (1 + place * cents * 0.000578);
        const turned = signal.turn(phase, own);
        sum += 2 * turned - 1 - layered.edge(turned, own / rate);
    }
    return sum / @sqrt(@as(f32, @floatFromInt(copies)));
}

fn next_square(self: *Sounding, hz: f32, duty: f32) f32 {
    const step = hz / rate;
    const phase = signal.turn(&self.phases[0], hz);
    const high: f32 = if (phase < duty) 1 else -1;
    const up = layered.edge(phase, step);
    const down = layered.edge(@mod(phase + 1 - duty, 1), step);
    return high + up - down - (2 * duty - 1);
}

fn next_fm(self: *Sounding, hz: f32, ratio: f32, index: f32, feedback: f32) f32 {
    const bender = @sin(tau * signal.turn(&self.phases[1], hz * ratio) + self.last * feedback);
    self.last = (self.last + bender) / 2;
    return @sin(tau * signal.turn(&self.phases[0], hz) + bender * index);
}

// the mesh's harmonics, never quite round: the rotor pushes them to and fro, `wear` lets it hiss
fn next_motor(self: *Sounding, hz: f32, teeth: f32, wear: f32) f32 {
    const mesh = tau * signal.turn(&self.phases[0], hz);
    const rotor = tau * signal.turn(&self.phases[1], hz / teeth);
    var sum: f32 = 0;
    for ([_]f32{ 1, 0.7, 0.62, 0.34, 0.3, 0.2, 0.16, 0.1 }, 1..) |share, harmonic| {
        const k: f32 = @floatFromInt(harmonic);
        if (hz * k < 0.45 * rate) sum += share * @sin(mesh * k + 0.4 * k * @sin(rotor));
    }
    sum *= 1 + 0.45 * wear * @sin(rotor) + 0.3 * wear * @sin(2 * rotor + 1);
    return sum + wear * signal.white(&self.rng) * (0.5 + 0.5 * @sin(mesh));
}

// now and then a half wave does not strike at all
fn next_arc(self: *Sounding, hz: f32, top: f32, mains: f32) f32 {
    const phase = &self.phases[0];
    if (stepped(phase, mains / rate)) {
        const luck = signal.chance(&self.rng);
        self.force = if (luck < 0.14) 0.05 else 0.3 + 0.7 * luck;
    }
    const spark = signal.white(&self.rng) * @exp(-3.2 * phase.*);
    const high = self.arc_high.next(spark, hz, 0.8).high;
    const band = self.arc_low.next(high, top, 1.1).low;
    return self.force * (band + 0.16 * (1 - 2 * phase.*));
}

fn next_clock(self: *Sounding, hz: f32) f32 {
    if (stepped(&self.phases[0], hz / rate)) self.force = signal.white(&self.rng);
    return self.force;
}

fn next_metal(self: *Sounding, hz: f32) f32 {
    self.phases[0] += hz / rate;
    while (self.phases[0] >= 1) : (self.phases[0] -= 1) {
        const bit = (self.shift ^ (self.shift >> 6)) & 1;
        self.shift = (self.shift >> 1) | (bit << 14);
    }
    return if (self.shift & 1 == 1) 1 else -1;
}

fn struck(spec: *const LayerSpec, hz: f32, now: f32) f32 {
    var sum: f32 = 0;
    for (spec.modes[0..spec.mode_count], 0..) |mode, k| {
        const own = hz * mode.ratio;
        if (own > 0.46 * rate) continue;
        const off: f32 = @floatFromInt(k % 5);
        sum += mode.gain * @sin(tau * own * now + off) * signal.decay(now, mode.ring);
    }
    return sum;
}

fn next_crackle(self: *Sounding, hz: f32) f32 {
    if (signal.chance(&self.rng) < hz / rate) {
        const size = std.math.pow(f32, signal.chance(&self.rng), 2);
        self.force = size * std.math.sign(signal.white(&self.rng));
    }
    self.last += (self.force - self.last) * 0.45;
    self.force *= 0.72;
    return self.last;
}

fn next_shards(self: *Sounding, hz: f32, low: f32, high: f32, ring: f32) f32 {
    if (signal.chance(&self.rng) < hz / rate) {
        const own = low * std.math.pow(f32, high / low, signal.chance(&self.rng));
        const kick = 0.15 + 0.85 * std.math.pow(f32, signal.chance(&self.rng), 2);
        self.strike(own, ring, kick);
    }
    return self.ringing();
}

fn next_ticks(self: *Sounding, hz: f32, steel_hz: f32, ring: f32, now: f32) f32 {
    const phase = &self.phases[0];
    phase.* += hz / rate;
    if (phase.* >= 1 or now == 0) {
        phase.* -= @floor(phase.*);
        const own = steel_hz * (1 + 0.05 * signal.white(&self.rng));
        const kick = 0.75 + 0.25 * signal.white(&self.rng);
        self.strike(own, ring, kick);
        self.strike(own * 2.31, ring * 0.6, kick * 0.7);
        self.strike(own * 4.17, ring * 0.3, kick * 0.5);
    }
    return self.ringing();
}

// true as the phase comes round
fn stepped(phase: *f32, step: f32) bool {
    phase.* += step;
    if (phase.* < 1) return false;
    phase.* -= @floor(phase.*);
    return true;
}

const Grain = struct {
    left: usize = 0,
    mode: signal.Mode = .{},
    hz: f32 = 0,
    ring: f32 = 0,
    kick: f32 = 0,
};

// the oldest of the grains gives way
fn strike(self: *Sounding, hz: f32, ring: f32, kick: f32) void {
    self.grains[self.next_grain] = .{
        .left = signal.samples_in(ring * 1.2),
        .hz = hz,
        .ring = ring,
        .kick = kick,
    };
    self.next_grain = (self.next_grain + 1) % self.grains.len;
}

fn ringing(self: *Sounding) f32 {
    var sum: f32 = 0;
    for (&self.grains) |*grain| {
        if (grain.left == 0) continue;
        grain.left -= 1;
        sum += grain.mode.next(grain.kick, grain.hz, grain.ring);
        grain.kick = 0;
    }
    return sum;
}

/// a value between -1 and 1 that wanders to another one hz times a second
pub const Wander = struct {
    rng: Rng,
    from: f32 = 0,
    to: f32 = 0,
    share: f32 = 1,

    pub fn init(seed: u32) Wander {
        return .{ .rng = .init(seed) };
    }

    pub fn next(self: *Wander, hz: f32) f32 {
        self.share += hz / rate;
        if (self.share >= 1) {
            self.share -= 1;
            self.from = self.to;
            self.to = signal.white(&self.rng);
        }
        const soft = self.share * self.share * (3 - 2 * self.share);
        return self.from + (self.to - self.from) * soft;
    }
};

fn sounded(comptime text: []const u8) ![rate / 5]f32 {
    const spec: LayerSpec = try .parse(text, 1);
    var source: Sounding = .init(spec.source, 1);
    var out: [rate / 5]f32 = undefined;
    for (&out, 0..) |*sample, i| sample.* = source.next(&spec, signal.seconds_at(i));
    return out;
}

test "every source sounds and stays finite, a note is on its hz" {
    const Meter = @import("engine:dev/Meter.zig");
    inline for (.{
        .{ "sine 440", true },
        .{ "tri 440", true },
        .{ "saw 440 3 10", true },
        .{ "sq 440 .3", true },
        .{ "fm 440 2 1 .3", true },
        .{ "motor 440 8 .6", true },
        .{ "modes 440 1:1:300 2.76:.5:160", true },
        .{ "sine 440 drift 9 20", true },
        .{ "steel 440 20 .9 340", false },
        .{ "arc 1600 9000 100", false },
        .{ "noise", false },
        .{ "clock 4000", false },
        .{ "metal 4000", false },
        .{ "crackle 300", false },
        .{ "shards 200 800 6000 40", false },
        .{ "ticks 30 1200 20", false },
    }) |row| {
        const samples = try sounded(row[0]);
        var pcm: [samples.len]i16 = undefined;
        var loudest: f32 = 0;
        for (samples, &pcm) |sample, *whole| {
            try std.testing.expect(std.math.isFinite(sample));
            loudest = @max(loudest, @abs(sample));
            whole.* = @intFromFloat(std.math.clamp(sample, -1, 1) * 9000);
        }
        try std.testing.expect(loudest > 0.05 and loudest < 20);
        if (row[1]) try std.testing.expect(Meter.pitch_margin(&pcm, 440, rate) > 8);
    }
}
