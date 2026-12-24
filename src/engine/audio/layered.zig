//! a sound of layers that sound together, each a source through its own filter and envelope, pure

const std = @import("std");
const builtin = @import("builtin");
const audio_synth = @import("engine:audio/synth.zig");
const Rng = @import("engine:Rng.zig");

const rate = audio_synth.rate;

// a value at a second of its layer; between two points a curve runs as its use needs
// (`Travel`), before the first and past the last it holds
pub const Point = struct { at: f32, value: f32 };
pub const Curve = []const Point;

pub fn flat(comptime value: f32) Curve {
    return &.{.{ .at = 0, .value = value }};
}

pub fn slide(comptime from: f32, comptime to: f32, comptime seconds: f32) Curve {
    return &.{ .{ .at = 0, .value = from }, .{ .at = seconds, .value = to } };
}

/// full at once, then out over `seconds`
pub fn fall(comptime loudest: f32, comptime seconds: f32) Curve {
    return slide(loudest, 0, seconds);
}

/// in over `rise` seconds, then out over `seconds`
pub fn swell(comptime loudest: f32, comptime rise: f32, comptime seconds: f32) Curve {
    return &.{
        .{ .at = 0, .value = 0 },
        .{ .at = rise, .value = loudest },
        .{ .at = rise + seconds, .value = 0 },
    };
}

pub const Tone = struct {
    wave: enum { sine, triangle, saw, pulse },
    hz: Curve,
    // pulse only: the share of the period it is high
    duty: Curve = flat(0.5),
    // copies spread evenly over `spread` cents: one thick voice
    voices: u8 = 1,
    spread: f32 = 0,
};

// a sine bent by a second one `ratio` times as high: a whole ratio stays a note, any other
// clangs; `index` is how far it bends (0 a plain sine, 1 brassy, 5 a snarl)
const Bent = struct {
    hz: Curve,
    ratio: f32,
    index: Curve,
    // the second sine bends itself: past 1 it breaks into noise
    feedback: f32 = 0,
};

const Noise = struct {
    // hz a new value is drawn at, null: every sample (white)
    clock: ?Curve = null,
    // the nes' short register: 93 steps over and over, a metal rasp with a pitch
    metal: bool = false,
};

// a body struck once: each mode a sine that dies by itself
pub const Struck = struct { hz: f32, modes: []const Mode };
// `ring`: seconds until it is 60 db down
pub const Mode = struct { ratio: f32, gain: f32, ring: f32 };

pub const Source = union(enum) { tone: Tone, bent: Bent, noise: Noise, struck: Struck };

const Filter = struct {
    pass: enum { low, band, high },
    hz: Curve,
    // 0.7 flat, 4 a clear whistle, 12 it sings
    q: f32 = 0.7,
};

// multiplied by a sine: every partial splits in two, none a harmonic of the other
pub const Ring = struct { hz: Curve, share: f32 = 1 };

pub const Layer = struct {
    // seconds into the sound
    at: f32 = 0,
    dur: f32,
    source: Source,
    // up to two, one after the other
    filters: []const Filter = &.{},
    ring: ?Ring = null,
    // pushed into a soft clip, the loudness kept: 0 off, 1 warm, 4 torn
    drive: f32 = 0,
    vol: Curve,
    // seconds it fades in over, whatever `vol` says: against a click
    attack: f32 = 0.001,
};

// the sound again `every` seconds later, each time `again` as loud and duller (`soft`: the share
// of the way a sample takes to the next, 1 open)
pub const Echo = struct { every: f32, again: f32, soft: f32 = 0.5, tail: f32 };

pub const Patch = struct { layers: []const Layer, echo: ?Echo = null };

/// a sound written as code: `make` returns its samples, -1 to 1, as many as `seconds` say
pub const Made = struct {
    seconds: f32,
    make: *const fn (std.mem.Allocator) Error![]f32,
    width: u8 = 0,

    // a sound written in words may hold one nobody knows
    pub const Error = std.mem.Allocator.Error || error{BadLine};

    /// `voice` called with an allocator, then `args`: a take, a level
    pub fn of(comptime seconds: f32, comptime voice: anytype, comptime args: anytype) Made {
        const Call = struct {
            fn make(gpa: std.mem.Allocator) Error![]f32 {
                return @call(.auto, voice, .{gpa} ++ args);
            }
        };
        return .{ .seconds = seconds, .make = Call.make };
    }

    fn render(made: Made, gpa: std.mem.Allocator, out: []i16) RenderError!void {
        var arena: std.heap.ArenaAllocator = .init(gpa);
        defer arena.deinit();
        const samples = try made.make(arena.allocator());
        if (samples.len != out.len) {
            const lasts = @as(f32, @floatFromInt(samples.len)) / rate;
            if (!builtin.is_test)
                std.debug.print("lasts {d:.5} s, written {d:.5}\n", .{ lasts, made.seconds });
            return error.WrongLength;
        }
        for (out, samples) |*sample, value| {
            sample.* = @intFromFloat(@round(std.math.clamp(value, -1, 1) * audio_synth.full_scale));
        }
    }
};

const RenderError = Made.Error || error{WrongLength};

/// how wide a sound stands (`Clip.width`) from a share: 0 one point, 1 the widest
pub fn width_of(share: f32) u8 {
    return @intFromFloat(@round(share * std.math.maxInt(u8)));
}

/// a sound of the game: a line of segments one after another, a patch, or code
pub const Sound = union(enum) {
    line: []const audio_synth.Segment,
    patch: Patch,
    made: Made,

    pub fn samples(sound: Sound) usize {
        return switch (sound) {
            .line => |segments| audio_synth.samples_of(segments),
            .patch => |patch| samples_of(patch),
            .made => |made| samples_in(made.seconds),
        };
    }

    pub fn width(sound: Sound) u8 {
        return switch (sound) {
            .line, .patch => 0,
            .made => |made| made.width,
        };
    }

    /// `out` and `mix` hold `samples` each; `mix` is only written by a patch, only code allocates
    pub fn render(
        sound: Sound,
        gpa: std.mem.Allocator,
        mix: []f32,
        out: []i16,
    ) RenderError!void {
        switch (sound) {
            .line => |segments| audio_synth.render(segments, out),
            .patch => |patch| render_patch(patch, mix, out),
            .made => |made| try made.render(gpa, out),
        }
    }
};

pub fn samples_of(patch: Patch) usize {
    var last: f32 = 0;
    for (patch.layers) |layer| last = @max(last, layer.at + layer.dur);
    return samples_in(last + if (patch.echo) |echo| echo.tail else 0);
}

fn samples_in(seconds: f32) usize {
    return @intFromFloat(@round(seconds * rate));
}

// seconds a layer cut off by its length, and the whole sound, fade out over
const release = 0.003;

fn render_patch(patch: Patch, mix: []f32, out: []i16) void {
    std.debug.assert(out.len == samples_of(patch) and mix.len == out.len);
    @memset(mix, 0);
    for (patch.layers, 0..) |layer, index| {
        const start = samples_in(layer.at);
        const end = @min(start + samples_in(layer.dur), mix.len);
        add_layer(layer, @intCast(index), mix[start..end]);
    }
    if (patch.echo) |echo| add_echo(echo, mix);
    for (out, mix, 0..) |*sample, value, i| {
        const left = @as(f32, @floatFromInt(out.len - 1 - i)) / (release * rate);
        const clipped = std.math.clamp(value * @min(left, 1), -1, 1);
        sample.* = @intFromFloat(@round(clipped * audio_synth.full_scale));
    }
}

fn add_layer(layer: Layer, seed: u32, mix: []f32) void {
    var voice: Voice = .init(seed);
    var filtered: [max_filters]Resonance = @splat(.{});
    var ring_phase: f32 = 0;
    std.debug.assert(layer.filters.len <= max_filters);
    const push = 1 + layer.drive * 3;
    const push_back = 1 / std.math.tanh(push);

    for (mix, 0..) |*sum, i| {
        const now = @as(f32, @floatFromInt(i)) / rate;
        var value = voice.next(layer.source, now);
        for (layer.filters, filtered[0..layer.filters.len]) |filter, *state| {
            value = state.next(filter, value_at(filter.hz, now, .ratio), value);
        }
        if (layer.ring) |ring| {
            ring_phase = turned(ring_phase, value_at(ring.hz, now, .ratio));
            const carried = value * @sin(ring_phase * std.math.tau);
            value += (carried - value) * ring.share;
        }
        if (layer.drive > 0) value = std.math.tanh(value * push) * push_back;

        const left = @as(f32, @floatFromInt(mix.len - 1 - i)) / (release * rate);
        const gate = @min(now / layer.attack, left, 1);
        sum.* += value * value_at(layer.vol, now, .loudness) * gate;
    }
}

const max_filters = 2;
const max_voices = 7;

const Voice = struct {
    phases: [max_voices]f32 = @splat(0),
    // the bending sine: its turn and its last value
    bender_phase: f32 = 0,
    bender: f32 = 0,
    rng: Rng,
    register: u16 = 1,
    clock: f32 = 0,
    held: f32,

    fn init(seed: u32) Voice {
        var rng: Rng = .init(seed + 1);
        const held = drawn(&rng);
        return .{ .rng = rng, .held = held };
    }

    fn next(self: *Voice, source: Source, now: f32) f32 {
        return switch (source) {
            .tone => |tone| self.next_tone(tone, now),
            .bent => |bent| self.next_bent(bent, now),
            .noise => |noise| self.next_noise(noise, now),
            .struck => |struck| ringing(struck, now),
        };
    }

    fn next_tone(self: *Voice, tone: Tone, now: f32) f32 {
        std.debug.assert(tone.voices >= 1 and tone.voices <= max_voices);
        const hz = value_at(tone.hz, now, .ratio);
        const duty = value_at(tone.duty, now, .line);
        const count: f32 = @floatFromInt(tone.voices);
        var sum: f32 = 0;
        for (self.phases[0..tone.voices], 0..) |*phase, i| {
            const place = if (tone.voices == 1)
                0
            else
                @as(f32, @floatFromInt(i)) / (count - 1) - 0.5;
            const own_hz = hz * std.math.pow(f32, 2, place * tone.spread / 1200);
            phase.* = turned(phase.*, own_hz);
            const step = own_hz / rate;
            sum += switch (tone.wave) {
                .sine => @sin(phase.* * std.math.tau),
                .triangle => 4 * @abs(phase.* - 0.5) - 1,
                .saw => 2 * phase.* - 1 - edge(phase.*, step),
                .pulse => pulse: {
                    const level: f32 = if (phase.* < duty) 1 else -1;
                    const down = @mod(phase.* - duty, 1);
                    break :pulse level + edge(phase.*, step) - edge(down, step) - (2 * duty - 1);
                },
            };
        }
        // copies out of step add up as noise does
        return sum / @sqrt(count);
    }

    fn next_bent(self: *Voice, bent: Bent, now: f32) f32 {
        const hz = value_at(bent.hz, now, .ratio);
        self.bender_phase = turned(self.bender_phase, hz * bent.ratio);
        self.phases[0] = turned(self.phases[0], hz);
        self.bender = @sin(self.bender_phase * std.math.tau + self.bender * bent.feedback);
        const index = value_at(bent.index, now, .line);
        return @sin(self.phases[0] * std.math.tau + self.bender * index);
    }

    fn next_noise(self: *Voice, noise: Noise, now: f32) f32 {
        const hz = if (noise.clock) |clock| value_at(clock, now, .ratio) else rate;
        self.clock += hz / rate;
        while (self.clock >= 1) : (self.clock -= 1) {
            if (!noise.metal) {
                self.held = drawn(&self.rng);
                continue;
            }
            const bit = (self.register ^ (self.register >> 6)) & 1;
            self.register = (self.register >> 1) | (bit << 14);
            self.held = if (self.register & 1 == 0) 1 else -1;
        }
        return self.held;
    }
};

fn drawn(rng: *Rng) f32 {
    return @as(f32, @floatFromInt(rng.next() >> 8)) / (1 << 23) - 1;
}

fn ringing(struck: Struck, now: f32) f32 {
    var sum: f32 = 0;
    for (struck.modes) |mode| {
        const hz = struck.hz * mode.ratio;
        // past half the rate it would fold back as a wrong note
        if (hz >= rate / 2) continue;
        const turn = @mod(@as(f64, hz) * now, 1);
        const sixty_db = @log(1000.0);
        sum += mode.gain * @sin(@as(f32, @floatCast(turn)) * std.math.tau) *
            @exp(-sixty_db * now / mode.ring);
    }
    return sum;
}

fn turned(phase: f32, hz: f32) f32 {
    return @mod(phase + hz / rate, 1);
}

// polyblep: rounds a jump up of 2 at phase 0 over the sample on each side, so a high saw or pulse
// folds no false notes back
pub fn edge(phase: f32, step: f32) f32 {
    if (phase < step) {
        const x = phase / step;
        return x + x - x * x - 1;
    }
    if (phase > 1 - step) {
        const x = (phase - 1) / step;
        return x * x + x + x + 1;
    }
    return 0;
}

// a state variable filter solved within the sample: it stays stable at any sweep and sharpness
const Resonance = struct {
    band: f32 = 0,
    low: f32 = 0,

    fn next(self: *Resonance, filter: Filter, hz: f32, value: f32) f32 {
        const tune = @tan(std.math.pi * @min(hz, highest_hz) / rate);
        const damping = 1 / filter.q;
        const high = (value - (damping + tune) * self.band - self.low) /
            (1 + tune * (tune + damping));
        const band = tune * high + self.band;
        const low = tune * band + self.low;
        self.band = tune * high + band;
        self.low = tune * band + low;
        return switch (filter.pass) {
            .low => low,
            .band => band * damping,
            .high => high,
        };
    }

    const highest_hz = 0.45 * rate;
};

const Travel = enum { line, ratio, loudness };

fn value_at(curve: Curve, now: f32, comptime travel: Travel) f32 {
    if (now <= curve[0].at) return curve[0].value;
    for (curve[0 .. curve.len - 1], curve[1..]) |from, to| {
        if (now >= to.at) continue;
        const share = (now - from.at) / (to.at - from.at);
        return switch (travel) {
            .line => from.value + (to.value - from.value) * share,
            .ratio => from.value * std.math.pow(f32, to.value / from.value, share),
            .loudness => loudness: {
                const root = std.math.cbrt(from.value) +
                    (std.math.cbrt(to.value) - std.math.cbrt(from.value)) * share;
                break :loudness root * root * root;
            },
        };
    }
    return curve[curve.len - 1].value;
}

fn add_echo(echo: Echo, mix: []f32) void {
    const back = samples_in(echo.every);
    var dulled: f32 = 0;
    for (back..mix.len) |i| {
        dulled += echo.soft * (mix[i - back] - dulled);
        mix[i] += dulled * echo.again;
    }
}

fn rendered(comptime patch: Patch) [samples_of(patch)]i16 {
    var out: [samples_of(patch)]i16 = undefined;
    var mix: [out.len]f32 = undefined;
    render_patch(patch, &mix, &out);
    return out;
}

fn held_sine(comptime hz: f32) Layer {
    const tone: Tone = .{ .wave = .sine, .hz = flat(hz) };
    return .{ .dur = 0.2, .source = .{ .tone = tone }, .vol = flat(0.3) };
}

test "layers sound together: two tones side by side are both there, a third is not" {
    const Meter = @import("engine:dev/Meter.zig");
    const both = rendered(.{ .layers = &.{
        held_sine(440),
        held_sine(1500),
    } });
    const none = Meter.tone_power(&both, 900, rate);
    try std.testing.expect(Meter.tone_power(&both, 440, rate) > 100 * none);
    try std.testing.expect(Meter.tone_power(&both, 1500, rate) > 100 * none);
}

const late_hiss: Layer = .{
    .at = 0.1,
    .dur = 0.05,
    .source = .{ .noise = .{} },
    .vol = flat(0.5),
};

test "a late layer is silent until its second, the length is the last layer's end" {
    const Meter = @import("engine:dev/Meter.zig");
    const samples = rendered(.{ .layers = &.{late_hiss} });
    try std.testing.expectEqual(rate * 15 / 100, samples.len);
    for (samples[0 .. rate / 10]) |sample| try std.testing.expectEqual(0, sample);
    try std.testing.expect(Meter.brightness(samples[rate / 10 ..]) > 0.5);
    try std.testing.expectEqual(0, samples[samples.len - 1]);
}

test "a pitch slides by a constant share: halfway in time is the geometric middle" {
    try std.testing.expectApproxEqRel(400, value_at(slide(200, 800, 1), 0.5, .ratio), 1e-4);
    try std.testing.expectEqual(500, value_at(slide(200, 800, 1), 0.5, .line));
    try std.testing.expectApproxEqRel(0.125, value_at(fall(1, 1), 0.5, .loudness), 1e-4);
    try std.testing.expectEqual(0, value_at(fall(1, 1), 2, .loudness));
}

test "a filter passes its side and holds at any sharpness and height" {
    const Meter = @import("engine:dev/Meter.zig");
    const hiss: Source = .{ .noise = .{} };
    const dull = rendered(.{ .layers = &.{.{
        .dur = 0.2,
        .source = hiss,
        .filters = &.{.{ .pass = .low, .hz = flat(500) }},
        .vol = flat(0.5),
    }} });
    const bright = rendered(.{ .layers = &.{.{
        .dur = 0.2,
        .source = hiss,
        .filters = &.{.{ .pass = .high, .hz = flat(5000) }},
        .vol = flat(0.5),
    }} });
    try std.testing.expect(Meter.brightness(&dull) * 10 < Meter.brightness(&bright));
    for ([_]f32{ 0.5, 4, 40 }) |q| for ([_]f32{ 40, 3000, 20000 }) |hz| {
        var state: Resonance = .{};
        var rng: Rng = .init(5);
        const filter: Filter = .{ .pass = .band, .hz = &.{}, .q = q };
        for (0..rate) |_| {
            try std.testing.expect(@abs(state.next(filter, hz, drawn(&rng))) < 4);
        }
    };
}

test "a struck body rings at its modes, the high ones die first" {
    const Meter = @import("engine:dev/Meter.zig");
    const bar = rendered(.{ .layers = &.{.{
        .dur = 0.4,
        .source = .{ .struck = .{ .hz = 500, .modes = &.{
            .{ .ratio = 1, .gain = 0.4, .ring = 0.8 },
            .{ .ratio = 2.765, .gain = 0.4, .ring = 0.2 },
        } } },
        .vol = flat(1),
    }} });
    const early = bar[0 .. rate / 20];
    const late = bar[rate * 3 / 10 ..][0 .. rate / 20];
    const high = 500 * 2.765;
    const high_early = Meter.tone_power(early, high, rate) / Meter.tone_power(early, 500, rate);
    const high_late = Meter.tone_power(late, high, rate) / Meter.tone_power(late, 500, rate);
    try std.testing.expect(high_early > 30 * high_late);
}

test "a bent sine: a whole ratio keeps to its harmonics, a broken one leaves them" {
    const Meter = @import("engine:dev/Meter.zig");
    const Side = struct {
        fn off_note(comptime ratio: f32) f64 {
            const samples = rendered(.{ .layers = &.{.{
                .dur = 0.25,
                .source = .{ .bent = .{ .hz = flat(400), .ratio = ratio, .index = flat(2) } },
                .vol = flat(0.5),
            }} });
            // 1.41 times as high: its first upper side is at 964 hz
            return Meter.tone_power(&samples, 964, rate) / Meter.tone_power(&samples, 400, rate);
        }
    };
    try std.testing.expect(Side.off_note(1.41) > 100 * Side.off_note(2));
}

test "a high saw folds no false note back" {
    const Meter = @import("engine:dev/Meter.zig");
    const samples = rendered(.{ .layers = &.{.{
        .dur = 0.25,
        .source = .{ .tone = .{ .wave = .saw, .hz = flat(3000) } },
        .vol = flat(0.5),
    }} });
    // its 9th harmonic (27 khz) would fold to 5 khz
    const folded = Meter.tone_power(&samples, 5000, rate);
    try std.testing.expect(Meter.tone_power(&samples, 3000, rate) > 1000 * folded);
}

const blip: Layer = .{
    .dur = 0.02,
    .source = .{ .tone = .{ .wave = .sine, .hz = flat(800) } },
    .vol = flat(0.5),
};

test "an echo comes back at its time, quieter" {
    const Meter = @import("engine:dev/Meter.zig");
    const samples = rendered(.{
        .layers = &.{blip},
        .echo = .{ .every = 0.064, .again = 0.5, .tail = 0.1 },
    });
    const first = Meter.tone_power(samples[0 .. rate / 50], 800, rate);
    const again = Meter.tone_power(samples[rate * 64 / 1000 ..][0 .. rate / 50], 800, rate);
    const between = Meter.tone_power(samples[rate * 3 / 100 ..][0 .. rate / 50], 800, rate);
    try std.testing.expect(again < first / 4 and again > 20 * between);
}

const rasp: Noise = .{ .clock = flat(6000), .metal = true };
const two_hisses: Patch = .{ .layers = &.{
    .{ .dur = 0.05, .source = .{ .noise = rasp }, .vol = flat(0.4) },
    .{ .dur = 0.05, .source = .{ .noise = .{} }, .drive = 2, .vol = flat(0.4) },
} };

test "a patch starts and ends at silence, the same every time" {
    const once = rendered(two_hisses);
    const twice = rendered(two_hisses);
    try std.testing.expectEqualSlices(i16, &once, &twice);
    try std.testing.expectEqual(0, once[0]);
    try std.testing.expectEqual(0, once[once.len - 1]);
}

fn ramp(gpa: std.mem.Allocator, top: f32) ![]f32 {
    const out = try gpa.alloc(f32, rate / 100);
    for (out, 0..) |*sample, i| {
        sample.* = top * @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(out.len - 1));
    }
    return out;
}

test "code is a sound: its samples as made, cut at full scale, a wrong length refused" {
    const t = std.testing;
    const sound: Sound = .{ .made = .of(0.01, ramp, .{2}) };
    var out: [rate / 100]i16 = undefined;
    try t.expectEqual(out.len, sound.samples());
    try sound.render(t.allocator, &.{}, &out);
    try t.expectEqual(0, out[0]);
    try t.expectEqual(audio_synth.full_scale, out[out.len - 1]);
    try t.expectEqual(audio_synth.full_scale, out[out.len * 3 / 4]);
    try t.expectApproxEqAbs(32767.0 / 2.0, @as(f32, out[out.len / 4]), 200);
    var short: [100]i16 = undefined;
    const wrong: Made = .of(0.02, ramp, .{1});
    try t.expectError(error.WrongLength, wrong.render(t.allocator, &short));
}
