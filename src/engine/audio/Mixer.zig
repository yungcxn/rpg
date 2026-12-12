//! sums the voices and beds into one stereo stream with a gliding room echo, pure, no allocation

const std = @import("std");
const synth = @import("synth");
const bed = @import("makers/bed.zig");
const cricket = @import("makers/cricket.zig");
const rustle = @import("makers/rustle.zig");
const Limiter = @import("Limiter.zig");
const pan_split = @import("pan.zig");
const Rng = @import("../Rng.zig");
const call = @import("makers/call.zig");
const adpcm = @import("adpcm");

const Mixer = @This();

pub const voices = 16;
pub const channels = 2;
// the most frames one fixed tick renders (tick_frames), a buffer's size
pub const tick_frames_most = synth.rate / Rng.ticks_per_second + 1;
const lowpass_hz = 7000;
const lowpass = 1 - @exp(-std.math.tau * lowpass_hz / @as(f32, synth.rate));
pub const block_frames = 256;
const longest_echo_ms = 250;
const echo_cap = synth.rate * longest_echo_ms / 1000;
// samples the echo delay may move per sample (a slight pitch bend, no clicks)
const delay_glide: f32 = 4.0 / @as(f32, block_frames);
// seconds the other room values take to settle most of the way
const room_glide_s = 1.0;

pub const full = 255;
pub const ambience_lu = 5.0;
const ambience_gain: f32 = @exp(ambience_lu * @log(10.0) / 20.0);
// playback speed in 1/`pitch_unit` steps: `pitch` p plays at (pitch_unit + p) / pitch_unit
pub const pitch_unit = 256;
const frac_bits = 8;

// a bed's target: gain (`full` = the spec's level), pan and drive (a cricket: chirps a
// minute; a driven noise bed: its swell; the rustle: grains a second)
pub const Level = struct { gain: u8 = 0, pan: i8 = 0, drive: u8 = 0 };

pub const Bed = union(enum) { noise: bed.Spec, cricket: cricket.Spec, rustle: rustle.Spec };
const BedState = union { noise: bed.State, cricket: cricket.State, rustle: rustle.State };

pub const Room = struct {
    delay_ms: f32 = 80,
    feedback: f32 = 0.35,
    wet: f32 = 0.3,
    // low pass in the echo loop, 1 = open
    damp: f32 = 0.5,
};

stream: [voices]adpcm.Stream = @splat(.{}),
// fixed point, `frac_bits` below the sample index
pos: [voices]u32 = @splat(0),
speed: [voices]u32 = @splat(pitch_unit),
// per voice and side volume, `full` = as rendered
gain: [voices][channels]i32 = @splat(.{ full, full }),
lowpass_state: [channels]f32 = @splat(0),
echo: [echo_cap]f32 = @splat(0),
echo_write_at: u32 = 0,
echo_lowpass: f32 = 0,
room: Room = .{},
room_now: Room = .{},
echo_delay_samples: f32 = 80.0 * synth.rate / 1000,
beds: []const Bed = &.{},
bed_state: [bed.max]BedState = undefined,
bed_level: [bed.max]Level = @splat(.{}),
calls: [call.voices]call.Voice = @splat(.{}),
// the master bus level ahead of the limiter, 1 = as mixed (the game sets its own)
volume: f32 = 1,
limiter: Limiter = .{},

pub fn set_beds(self: *Mixer, specs: []const Bed) void {
    std.debug.assert(specs.len <= bed.max);
    self.beds = specs;
    for (specs, self.bed_state[0..specs.len], 0..) |spec, *state, index| state.* = switch (spec) {
        .noise => .{ .noise = .init(@intCast(index + 1)) },
        .cricket => .{ .cricket = .init(@intCast(index + 1)) },
        .rustle => .{ .rustle = .init(@intCast(index + 1)) },
    };
}

pub fn set_levels(self: *Mixer, levels: []const Level) void {
    @memcpy(self.bed_level[0..levels.len], levels);
}

// a live call takes a free call voice; with none free it is not heard
pub fn play_call(self: *Mixer, event: call.Event) void {
    for (&self.calls) |*voice| if (voice.first == null) return voice.start(event);
}

pub fn set_room(self: *Mixer, room: Room) void {
    self.room = room;
}

// a sound decoded as it plays
pub fn play(self: *Mixer, clip: adpcm.Clip, gain: u8, pan: i8, pitch: i8) void {
    const pick = self.start(gain, pan, pitch);
    self.stream[pick] = .init(clip);
}

fn start(self: *Mixer, gain: u8, pan: i8, pitch: i8) usize {
    var pick: usize = 0;
    var least: usize = std.math.maxInt(usize);
    for (self.stream, self.pos, 0..) |stream, position, voice| {
        const left = stream.len -| (position >> frac_bits);
        if (left < least) {
            least = left;
            pick = voice;
        }
    }
    const shares = pan_split.sides(std.math.clamp(pan, -pan_split.side, pan_split.side));
    self.stream[pick] = .{};
    self.pos[pick] = 0;
    self.speed[pick] = @intCast(pitch_unit + @as(i32, pitch));
    self.gain[pick] = .{
        @divTrunc(@as(i32, gain) * shares[0], pan_split.side),
        @divTrunc(@as(i32, gain) * shares[1], pan_split.side),
    };
    return pick;
}

// `out` holds left, right pairs
pub fn mix(self: *Mixer, out: []i16) void {
    var at: usize = 0;
    while (at < out.len) {
        const n = @min(block_frames * channels, out.len - at);
        self.mix_block(out[at..][0..n]);
        at += n;
    }
}

fn mix_block(self: *Mixer, out: []i16) void {
    const frames = out.len / channels;
    var dry: [block_frames * channels]i32 = @splat(0);
    for (&self.stream, &self.pos, self.speed, self.gain) |
        *stream,
        *pos,
        speed,
        side_gain,
    | {
        for (0..frames) |frame| {
            const sample_at = pos.* >> frac_bits;
            if (sample_at >= stream.len) break;
            const frac: i32 = @intCast(pos.* & (pitch_unit - 1));
            const two = stream.pair(sample_at);
            const value = two[0] + ((two[1] - two[0]) * frac >> frac_bits);
            for (0..channels) |channel| {
                dry[frame * channels + channel] += @divTrunc(value * side_gain[channel], full);
            }
            pos.* += speed;
        }
    }
    var send: [block_frames]i32 = @splat(0);
    var wild: [block_frames * channels]i32 = @splat(0);
    var wild_send: [block_frames]i32 = @splat(0);
    for (&self.calls) |*voice| {
        if (voice.first != null) voice.add(wild[0..out.len], wild_send[0..frames]);
    }
    var beds: [block_frames * channels]f32 = @splat(0);
    for (self.beds, self.bed_state[0..self.beds.len], self.bed_level[0..self.beds.len]) |
        spec,
        *state,
        level,
    | switch (spec) {
        .noise => |noise| {
            const gain = @as(f32, @floatFromInt(level.gain)) / full * ambience_gain;
            const pan = @as(f32, @floatFromInt(level.pan)) / pan_split.side;
            state.noise.add(noise, beds[0..out.len], gain, pan, level.drive);
        },
        .cricket => |spec_cricket| {
            const gain = level.gain;
            state.cricket.add(spec_cricket, wild[0..out.len], gain, level.pan, level.drive);
        },
        .rustle => |spec_rustle| {
            const gain = level.gain;
            state.rustle.add(spec_rustle, wild[0..out.len], gain, level.pan, level.drive);
        },
    };
    for (dry[0..out.len], wild[0..out.len]) |*d, w| d.* += scaled(w);
    for (send[0..frames], wild_send[0..frames]) |*d, w| d.* += scaled(w);
    const want = self.glide_room(frames);
    const room = self.room_now;
    for (0..frames) |frame| {
        for (&self.lowpass_state, 0..) |*state, channel| {
            const input: f32 = @floatFromInt(dry[frame * channels + channel]);
            state.* += lowpass * (input - state.*);
        }
        const glide = std.math.clamp(
            want - self.echo_delay_samples,
            -delay_glide,
            delay_glide,
        );
        self.echo_delay_samples += glide;
        const delayed = self.echo_tap();
        self.echo_lowpass += room.damp * (delayed - self.echo_lowpass);
        const mid = (self.lowpass_state[0] + self.lowpass_state[1]) / 2 +
            @as(f32, @floatFromInt(send[frame]));
        self.echo[self.echo_write_at] = mid + room.feedback * self.echo_lowpass;
        self.echo_write_at = (self.echo_write_at + 1) % echo_cap;
        var pair: [channels]f32 = undefined;
        for (self.lowpass_state, &pair, 0..) |state, *slot, channel| {
            const mixed = state + room.wet * delayed + beds[frame * channels + channel];
            slot.* = @round(mixed * self.volume);
        }
        self.limiter.frame(&pair);
        for (pair, 0..) |value, channel| {
            const clamped = std.math.clamp(
                @round(value),
                std.math.minInt(i16),
                std.math.maxInt(i16),
            );
            out[frame * channels + channel] = @intFromFloat(clamped);
        }
    }
}

fn scaled(v: i32) i32 {
    return @intFromFloat(@round(@as(f32, @floatFromInt(v)) * ambience_gain));
}

// the echo `echo_delay_samples` back, linear in between
fn echo_tap(self: *const Mixer) f32 {
    const back = @floor(self.echo_delay_samples);
    const frac = self.echo_delay_samples - back;
    const back_samples: u32 = @intFromFloat(back);
    const newer = (self.echo_write_at + echo_cap - back_samples) % echo_cap;
    const older = (newer + echo_cap - 1) % echo_cap;
    return self.echo[newer] + (self.echo[older] - self.echo[newer]) * frac;
}

// glides the room values a block on, returns the delay the echo glides to
fn glide_room(self: *Mixer, frames: usize) f32 {
    const target = self.room;
    const settle = 1 - @exp(-@as(f32, @floatFromInt(frames)) / (room_glide_s * synth.rate));
    const now = &self.room_now;
    now.feedback += (target.feedback - now.feedback) * settle;
    now.wet += (target.wet - now.wet) * settle;
    now.damp += (target.damp - now.damp) * settle;
    return std.math.clamp(target.delay_ms, 1, longest_echo_ms - 1) * synth.rate / 1000;
}

// a test sound encoded into `data`; steady levels of n << shift >> 1 (n under 8) come back exact
fn encoded(pcm: []const i16, data: []u8) adpcm.Clip {
    const bytes = data[0..adpcm.bytes_of(pcm.len)];
    adpcm.encode(pcm, bytes);
    return .init(bytes, @intCast(pcm.len));
}

// the whole frames fixed tick `tick` (from 1) renders: a second of ticks sums to the rate
pub fn tick_frames(tick: u64) usize {
    const end = tick * synth.rate / Rng.ticks_per_second;
    const begin = (tick - 1) * synth.rate / Rng.ticks_per_second;
    return @intCast(end - begin);
}

test "a second of ticks renders exactly a second of sound" {
    var count: usize = 0;
    for (1..Rng.ticks_per_second + 1) |tick| count += tick_frames(tick);
    try std.testing.expectEqual(@as(usize, synth.rate), count);
    for (1..Rng.ticks_per_second + 1) |tick| try std.testing.expect(
        tick_frames(tick) <= tick_frames_most,
    );
}

test "mix sums voices on both sides and voices end" {
    const t = std.testing;
    var m: Mixer = .{};
    const steady: [400]i16 = @splat(1024);
    const loud: [400]i16 = @splat(20480);
    var data: [2][adpcm.bytes_of(400)]u8 = undefined;
    m.play(encoded(&steady, &data[0]), full, 0, 0);
    m.play(encoded(&loud, &data[1]), full, 0, 0);
    var out: [800 * channels]i16 = undefined;
    m.mix(&out);
    // the low pass settles on the sum within a few samples
    try t.expectEqual(@as(i16, 21504), out[300 * channels]);
    try t.expectEqual(@as(i16, 21504), out[300 * channels + 1]);
    // both voices ended (the echo is still quiet this early)
    try t.expect(@abs(out[600 * channels]) < 100);
}

test "a stack of loud sounds stays under the limiter's top, a quiet clip is untouched" {
    const t = std.testing;
    const Meter = @import("../dev/meter.zig");
    var tone: [3000]i16 = undefined;
    for (&tone, 0..) |*s, i| {
        const x: f32 = @floatFromInt(i);
        const hann = 0.5 - 0.5 * @cos(std.math.tau * x / tone.len);
        s.* = @intFromFloat(30000 * @sin(x * 0.07) * hann);
    }
    var data: [adpcm.bytes_of(tone.len)]u8 = undefined;
    const clip = encoded(&tone, &data);
    var m: Mixer = .{};
    for (0..8) |_| m.play(clip, full, 0, 0);
    var out: [6000 * channels]i16 = undefined;
    m.mix(&out);
    var loudest: u32 = 0;
    for (out) |s| loudest = @max(loudest, @abs(@as(i32, s)));
    try t.expect(loudest <= 30000);
    try t.expect(loudest > @as(u32, @intFromFloat(Limiter.ceiling)) - 1000);
    var meter: Meter = .init(synth.rate, channels);
    meter.add(&out);
    try t.expectEqual(@as(u64, 0), meter.result().clicks);
    var quiet: Mixer = .{};
    quiet.play(clip, full / 2, 0, 0);
    var a: [6000 * channels]i16 = undefined;
    quiet.mix(&a);
    try t.expectEqual(@as(f32, 1), quiet.limiter.gain);
    var peak: u32 = 0;
    for (a) |s| peak = @max(peak, @abs(@as(i32, s)));
    try t.expect(peak < @as(u32, @intFromFloat(Limiter.ceiling)));
}

test "the echo comes back late and softer" {
    const t = std.testing;
    const echo_len = synth.rate * 80 / 1000;
    var m: Mixer = .{};
    const click: [64]i16 = @splat(20480);
    var data: [adpcm.bytes_of(64)]u8 = undefined;
    m.play(encoded(&click, &data), full, 0, 0);
    var out: [(echo_len + 400) * channels]i16 = undefined;
    m.mix(&out);
    var early: u32 = 0;
    for (out[200 * channels .. echo_len * channels]) |s| early = @max(early, @abs(@as(i32, s)));
    var late: u32 = 0;
    for (out[echo_len * channels .. (echo_len + 200) * channels]) |s|
        late = @max(late, @abs(@as(i32, s)));
    try t.expect(early < 50);
    try t.expect(late > 1000 and late < 20000);
}

test "a new sound takes the voice closest to its end when all are busy" {
    var m: Mixer = .{};
    const long: [10]i16 = @splat(1);
    const short: [3]i16 = @splat(2);
    const fresh: [5]i16 = @splat(7);
    var data: [3][adpcm.bytes_of(10)]u8 = undefined;
    for (0..voices - 1) |_| m.play(encoded(&long, &data[0]), full, 0, 0);
    m.play(encoded(&short, &data[1]), full, 0, 0);
    m.play(encoded(&fresh, &data[2]), full, 0, 0);
    try std.testing.expectEqual(@as(u32, 5), m.stream[voices - 1].len);
}

test "a quieter voice plays at its gain" {
    var m: Mixer = .{};
    const steady: [400]i16 = @splat(10240);
    var data: [adpcm.bytes_of(400)]u8 = undefined;
    m.play(encoded(&steady, &data), full / 5, 0, 0);
    var out: [300 * channels]i16 = undefined;
    m.mix(&out);
    try std.testing.expect(@abs(out[200 * channels] - 2048) <= 2);
}

test "the volume scales the mix" {
    var m: Mixer = .{ .volume = 0.5 };
    const steady: [400]i16 = @splat(10240);
    var data: [adpcm.bytes_of(400)]u8 = undefined;
    m.play(encoded(&steady, &data), full, 0, 0);
    var out: [300 * channels]i16 = undefined;
    m.mix(&out);
    try std.testing.expect(@abs(out[200 * channels] - 5120) <= 2);
}

test "pan: a hard side silences the other, halfway keeps the near side full" {
    const t = std.testing;
    const steady: [400]i16 = @splat(10240);
    var data: [adpcm.bytes_of(400)]u8 = undefined;
    const clip = encoded(&steady, &data);
    var out: [300 * channels]i16 = undefined;
    var left: Mixer = .{};
    left.play(clip, full, -pan_split.side, 0);
    left.mix(&out);
    try t.expect(@abs(out[200 * channels] - 10240) <= 2);
    try t.expect(@abs(out[200 * channels + 1]) <= 2);
    var half: Mixer = .{};
    half.play(clip, full, pan_split.side / 2 + 1, 0);
    half.mix(&out);
    try t.expect(@abs(out[200 * channels] - 5120) <= 100);
    try t.expect(@abs(out[200 * channels + 1] - 10240) <= 2);
}

test "pitch: faster ends sooner, slower later" {
    const t = std.testing;
    const steady: [300]i16 = @splat(10240);
    var data: [adpcm.bytes_of(300)]u8 = undefined;
    const clip = encoded(&steady, &data);
    var out: [300 * channels]i16 = undefined;
    var fast: Mixer = .{};
    fast.play(clip, full, 0, 127);
    fast.mix(&out);
    try t.expect(@abs(out[250 * channels]) < 1000);
    var slow: Mixer = .{};
    slow.play(clip, full, 0, -64);
    slow.mix(&out);
    try t.expect(@abs(out[250 * channels] - 10240) <= 2);
}

test "beds join the mix at their gain, silent at 0" {
    const t = std.testing;
    const specs = [_]Bed{.{ .noise = .{ .freq = 600, .level = 0.3 } }};
    var m: Mixer = .{};
    m.set_beds(&specs);
    var out: [block_frames * channels]i16 = undefined;
    m.mix(&out);
    for (out) |s| try t.expectEqual(@as(i16, 0), s);
    m.bed_level[0].gain = full;
    var loudest: u32 = 0;
    for (0..200) |_| {
        m.mix(&out);
        for (out) |s| loudest = @max(loudest, @abs(@as(i32, s)));
    }
    try t.expect(loudest > 500);
}

test "the room glides: the delay moves a few samples a block toward its target" {
    const t = std.testing;
    var m: Mixer = .{};
    const before = m.echo_delay_samples;
    m.room = .{ .delay_ms = 200, .wet = 0.1 };
    var out: [block_frames * channels]i16 = undefined;
    m.mix(&out);
    try t.expectApproxEqAbs(before + delay_glide * block_frames, m.echo_delay_samples, 1e-3);
    for (0..2000) |_| m.mix(&out);
    try t.expectApproxEqAbs(@as(f32, 200.0 * synth.rate / 1000), m.echo_delay_samples, 1e-3);
    try t.expectApproxEqAbs(@as(f32, 0.1), m.room_now.wet, 1e-3);
}

test "an echo tail stays click free while its delay glides, in tick sized pieces" {
    const Meter = @import("../dev/meter.zig");
    var tone: [synth.rate / 5]i16 = undefined;
    for (&tone, 0..) |*s, i| {
        const x: f32 = @as(f32, @floatFromInt(i)) / tone.len;
        const hann = 0.5 - 0.5 * @cos(std.math.tau * x);
        s.* = @intFromFloat(20000 * hann * @sin(std.math.tau * 50 * x / 5));
    }
    var m: Mixer = .{ .room = .{ .delay_ms = 10, .feedback = 0.6, .wet = 1, .damp = 1 } };
    m.room_now = m.room;
    var data: [adpcm.bytes_of(tone.len)]u8 = undefined;
    m.play(encoded(&tone, &data), full, 0, 0);
    var meter: Meter = .init(synth.rate, channels);
    var out: [533 * channels]i16 = undefined;
    for (0..60) |_| {
        m.mix(&out);
        meter.add(&out);
    }
    try std.testing.expectEqual(@as(u64, 0), meter.result().clicks);
}
