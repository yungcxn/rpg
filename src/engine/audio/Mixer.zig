//! sums the voices and beds into one stereo stream with a gliding room echo, pure, no allocation

const std = @import("std");
const synth = @import("synth");
const bed = @import("bed.zig");
const cricket = @import("cricket.zig");
const rustle = @import("rustle.zig");
const Limiter = @import("Limiter.zig");
const pan_split = @import("pan.zig");
pub const call = @import("call.zig");
pub const adpcm = @import("adpcm.zig");

const Mixer = @This();

pub const voices = 16;
pub const channels = 2;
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
pub const side = pan_split.side;
// playback speed in 1/`pitch_unit` steps: `pitch` p plays at (pitch_unit + p) / pitch_unit
pub const pitch_unit = 256;
const frac_bits = 8;

// float: the bus in f32 (today); int: q15 filters, an i16 echo ring, the integer limiter
pub const Math = enum { float, int };
const Echo = union { float: [echo_cap]f32, int: [echo_cap]i16 };
const lowpass_q15: i64 = @intFromFloat(@round(lowpass * 32768));
const ambience_q12: i32 = @intFromFloat(@round(ambience_gain * 4096));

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

sound: [voices][]const i16 = @splat(&.{}),
// a voice plays adpcm when its stream has a length
stream: [voices]adpcm.Stream = @splat(.{}),
// fixed point, `frac_bits` below the sample index
pos: [voices]u32 = @splat(0),
speed: [voices]u32 = @splat(pitch_unit),
// per voice and side volume, `full` = as rendered
gain: [voices][channels]i32 = @splat(.{ full, full }),
lowpass_state: [channels]f32 = @splat(0),
math: Math = .float,
echo: Echo = .{ .float = @splat(0) },
// the int bus: in 1/256 of a sample step (delay in 1/256 samples)
lowpass_q8: [channels]i64 = @splat(0),
echo_lowpass_q8: i64 = 0,
echo_delay_q8: i32 = 80 * synth.rate / 1000 * 256,
limiter_int: Limiter.Int = .{},
echo_write_at: u32 = 0,
echo_lowpass: f32 = 0,
room: Room = .{},
room_now: Room = .{},
echo_delay_samples: f32 = 80.0 * synth.rate / 1000,
beds: []const Bed = &.{},
bed_state: [bed.max]BedState = undefined,
bed_level: [bed.max]Level = @splat(.{}),
calls: [call.voices]call.Voice = @splat(.{}),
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

pub fn set_math(self: *Mixer, math: Math) void {
    self.math = math;
    self.echo = switch (math) {
        .float => .{ .float = @splat(0) },
        .int => .{ .int = @splat(0) },
    };
}

pub fn play(self: *Mixer, samples: []const i16, gain: u8, pan: i8, pitch: i8) void {
    const pick = self.start(gain, pan, pitch);
    self.sound[pick] = samples;
}

// an adpcm sound of `len` samples (adpcm.encode), decoded as it plays
pub fn play_adpcm(self: *Mixer, data: []const u8, len: u32, gain: u8, pan: i8, pitch: i8) void {
    const pick = self.start(gain, pan, pitch);
    self.stream[pick] = .init(data, len);
}

fn start(self: *Mixer, gain: u8, pan: i8, pitch: i8) usize {
    var pick: usize = 0;
    var least: usize = std.math.maxInt(usize);
    for (self.sound, self.stream, self.pos, 0..) |sound, stream, position, voice| {
        const left = @max(sound.len, stream.len) -| (position >> frac_bits);
        if (left < least) {
            least = left;
            pick = voice;
        }
    }
    const shares = pan_split.sides(std.math.clamp(pan, -side, side));
    self.sound[pick] = &.{};
    self.stream[pick] = .{};
    self.pos[pick] = 0;
    self.speed[pick] = @intCast(pitch_unit + @as(i32, pitch));
    self.gain[pick] = .{
        @divTrunc(@as(i32, gain) * shares[0], side),
        @divTrunc(@as(i32, gain) * shares[1], side),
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
    switch (self.math) {
        inline else => |math| self.mix_block_as(math, out),
    }
}

fn mix_block_as(self: *Mixer, comptime math: Math, out: []i16) void {
    const frames = out.len / channels;
    var dry: [block_frames * channels]i32 = @splat(0);
    for (&self.sound, &self.stream, &self.pos, self.speed, self.gain) |
        sound,
        *stream,
        *pos,
        speed,
        side_gain,
    | {
        const len = @max(sound.len, stream.len);
        for (0..frames) |frame| {
            const sample_at = pos.* >> frac_bits;
            if (sample_at >= len) break;
            const frac: i32 = @intCast(pos.* & (pitch_unit - 1));
            const two: [2]i32 = if (stream.len > 0) stream.pair(sample_at) else .{
                sound[sample_at],
                if (sample_at + 1 < sound.len) sound[sample_at + 1] else 0,
            };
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
            const pan = @as(f32, @floatFromInt(level.pan)) / side;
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
    for (dry[0..out.len], wild[0..out.len]) |*d, w| d.* += scaled(math, w);
    for (send[0..frames], wild_send[0..frames]) |*d, w| d.* += scaled(math, w);
    const want = self.glide_room(frames);
    if (math == .int) return self.bus_int(out, &dry, &send, &beds, want);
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
        self.echo.float[self.echo_write_at] = mid + room.feedback * self.echo_lowpass;
        self.echo_write_at = (self.echo_write_at + 1) % echo_cap;
        var pair: [channels]f32 = undefined;
        for (self.lowpass_state, &pair, 0..) |state, *slot, channel| {
            slot.* = @round(state + room.wet * delayed + beds[frame * channels + channel]);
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

fn scaled(comptime math: Math, v: i32) i32 {
    if (math == .int) return (v * ambience_q12 + 2048) >> 12;
    return @intFromFloat(@round(@as(f32, @floatFromInt(v)) * ambience_gain));
}

fn q15(x: f32) i64 {
    return @intFromFloat(@round(x * 32768));
}

fn round_q8(x: i64) i32 {
    return @intCast(std.math.clamp((x + 128) >> 8, -(1 << 30), 1 << 30));
}

// the bus after the sums in integers: low pass, gliding echo, limiter (same shape as float)
fn bus_int(
    self: *Mixer,
    out: []i16,
    dry: []const i32,
    send: []const i32,
    beds: []const f32,
    want: f32,
) void {
    const frames = out.len / channels;
    const room = self.room_now;
    const feedback = q15(room.feedback);
    const wet = q15(room.wet);
    const damp = q15(room.damp);
    const want_q8: i32 = @intFromFloat(@round(want * 256));
    const glide_q8: i32 = @intFromFloat(delay_glide * 256);
    const ring = &self.echo.int;
    for (0..frames) |frame| {
        for (&self.lowpass_q8, 0..) |*state, channel| {
            const input = @as(i64, dry[frame * channels + channel]) << 8;
            state.* += (input - state.*) * lowpass_q15 >> 15;
        }
        self.echo_delay_q8 += std.math.clamp(want_q8 - self.echo_delay_q8, -glide_q8, glide_q8);
        const back: u32 = @intCast(self.echo_delay_q8 >> 8);
        const frac: i64 = self.echo_delay_q8 & 255;
        const newer = (self.echo_write_at + echo_cap - back) % echo_cap;
        const older = if (newer == 0) echo_cap - 1 else newer - 1;
        const delayed = @as(i64, ring[newer]) * 256 + (@as(i64, ring[older]) - ring[newer]) * frac;
        self.echo_lowpass_q8 += damp * (delayed - self.echo_lowpass_q8) >> 15;
        const avg = @divTrunc(self.lowpass_q8[0] + self.lowpass_q8[1], 2);
        const mid = avg + (@as(i64, send[frame]) << 8);
        const back_in = round_q8(mid + (feedback * self.echo_lowpass_q8 >> 15));
        ring[self.echo_write_at] = @intCast(std.math.clamp(back_in, -32768, 32767));
        self.echo_write_at = if (self.echo_write_at + 1 == echo_cap) 0 else self.echo_write_at + 1;
        var pair: [channels]i32 = undefined;
        for (self.lowpass_q8, &pair, 0..) |state, *slot, channel| {
            const bed_now: i32 = @intFromFloat(@round(beds[frame * channels + channel]));
            slot.* = round_q8(state + (wet * delayed >> 15)) + bed_now;
        }
        self.limiter_int.frame(&pair);
        for (pair, 0..) |value, channel| {
            out[frame * channels + channel] = @intCast(std.math.clamp(value, -32768, 32767));
        }
    }
}

// the echo `echo_delay_samples` back, linear in between
fn echo_tap(self: *const Mixer) f32 {
    const back = @floor(self.echo_delay_samples);
    const frac = self.echo_delay_samples - back;
    const back_samples: u32 = @intFromFloat(back);
    const newer = (self.echo_write_at + echo_cap - back_samples) % echo_cap;
    const older = (newer + echo_cap - 1) % echo_cap;
    return self.echo.float[newer] + (self.echo.float[older] - self.echo.float[newer]) * frac;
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

test "mix sums voices on both sides and voices end" {
    const t = std.testing;
    var m: Mixer = .{};
    const steady: [400]i16 = @splat(1000);
    const loud: [400]i16 = @splat(20000);
    m.play(&steady, full, 0, 0);
    m.play(&loud, full, 0, 0);
    var out: [800 * channels]i16 = undefined;
    m.mix(&out);
    // the low pass settles on the sum within a few samples
    try t.expectEqual(@as(i16, 21000), out[300 * channels]);
    try t.expectEqual(@as(i16, 21000), out[300 * channels + 1]);
    // both voices ended (the echo is still quiet this early)
    try t.expect(@abs(out[600 * channels]) < 100);
}

test "a stack of loud sounds stays under the limiter's top, a quiet clip is untouched" {
    const t = std.testing;
    const Meter = @import("meter.zig");
    var tone: [3000]i16 = undefined;
    for (&tone, 0..) |*s, i| {
        const x: f32 = @floatFromInt(i);
        const hann = 0.5 - 0.5 * @cos(std.math.tau * x / tone.len);
        s.* = @intFromFloat(30000 * @sin(x * 0.07) * hann);
    }
    var m: Mixer = .{};
    for (0..8) |_| m.play(&tone, full, 0, 0);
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
    quiet.play(&tone, full / 2, 0, 0);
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
    const click: [64]i16 = @splat(20000);
    m.play(&click, full, 0, 0);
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
    for (0..voices - 1) |_| m.play(&long, full, 0, 0);
    m.play(&short, full, 0, 0);
    const fresh: [5]i16 = @splat(7);
    m.play(&fresh, full, 0, 0);
    try std.testing.expectEqual(@as(usize, 5), m.sound[voices - 1].len);
}

test "a quieter voice plays at its gain" {
    var m: Mixer = .{};
    const steady: [400]i16 = @splat(10000);
    m.play(&steady, full / 5, 0, 0);
    var out: [300 * channels]i16 = undefined;
    m.mix(&out);
    try std.testing.expect(@abs(out[200 * channels] - 2000) <= 2);
}

test "pan: a hard side silences the other, halfway keeps the near side full" {
    const t = std.testing;
    const steady: [400]i16 = @splat(10000);
    var out: [300 * channels]i16 = undefined;
    var left: Mixer = .{};
    left.play(&steady, full, -side, 0);
    left.mix(&out);
    try t.expect(@abs(out[200 * channels] - 10000) <= 2);
    try t.expect(@abs(out[200 * channels + 1]) <= 2);
    var half: Mixer = .{};
    half.play(&steady, full, side / 2 + 1, 0);
    half.mix(&out);
    try t.expect(@abs(out[200 * channels] - 5000) <= 100);
    try t.expect(@abs(out[200 * channels + 1] - 10000) <= 2);
}

test "pitch: faster ends sooner, slower later" {
    const t = std.testing;
    const steady: [300]i16 = @splat(10000);
    var out: [300 * channels]i16 = undefined;
    var fast: Mixer = .{};
    fast.play(&steady, full, 0, 127);
    fast.mix(&out);
    try t.expect(@abs(out[250 * channels]) < 1000);
    var slow: Mixer = .{};
    slow.play(&steady, full, 0, -64);
    slow.mix(&out);
    try t.expect(@abs(out[250 * channels] - 10000) <= 2);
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
    const Meter = @import("meter.zig");
    var tone: [synth.rate / 5]i16 = undefined;
    for (&tone, 0..) |*s, i| {
        const x: f32 = @as(f32, @floatFromInt(i)) / tone.len;
        const hann = 0.5 - 0.5 * @cos(std.math.tau * x);
        s.* = @intFromFloat(20000 * hann * @sin(std.math.tau * 50 * x / 5));
    }
    var m: Mixer = .{ .room = .{ .delay_ms = 10, .feedback = 0.6, .wet = 1, .damp = 1 } };
    m.room_now = m.room;
    m.play(&tone, full, 0, 0);
    var meter: Meter = .init(synth.rate, channels);
    var out: [533 * channels]i16 = undefined;
    for (0..60) |_| {
        m.mix(&out);
        meter.add(&out);
    }
    try std.testing.expectEqual(@as(u64, 0), meter.result().clicks);
}

test "the int bus: sums exactly, quiet passes the limiter, a loud stack stays clean" {
    const t = std.testing;
    const Meter = @import("meter.zig");
    var m: Mixer = .{};
    m.set_math(.int);
    const steady: [400]i16 = @splat(1000);
    const loud: [400]i16 = @splat(20000);
    m.play(&steady, full, 0, 0);
    m.play(&loud, full, 0, 0);
    var out: [800 * channels]i16 = undefined;
    m.mix(&out);
    try t.expectEqual(@as(i16, 21000), out[300 * channels]);
    try t.expectEqual(@as(i16, 21000), out[300 * channels + 1]);
    var tone: [3000]i16 = undefined;
    for (&tone, 0..) |*s, i| {
        const x: f32 = @floatFromInt(i);
        const hann = 0.5 - 0.5 * @cos(std.math.tau * x / tone.len);
        s.* = @intFromFloat(30000 * @sin(x * 0.07) * hann);
    }
    var stack: Mixer = .{};
    stack.set_math(.int);
    for (0..8) |_| stack.play(&tone, full, 0, 0);
    var big: [6000 * channels]i16 = undefined;
    stack.mix(&big);
    var loudest: u32 = 0;
    for (big) |s| loudest = @max(loudest, @abs(@as(i32, s)));
    try t.expect(loudest <= 30000 and loudest > @as(u32, @intFromFloat(Limiter.ceiling)) - 1000);
    var meter: Meter = .init(synth.rate, channels);
    meter.add(&big);
    try t.expectEqual(@as(u64, 0), meter.result().clicks);
    var quiet: Mixer = .{};
    quiet.set_math(.int);
    quiet.play(&tone, full / 2, 0, 0);
    quiet.mix(&big);
    try t.expectEqual(Limiter.Int.one, quiet.limiter_int.gain);
}

test "int and float buses agree within a few steps through a gliding echo and pans" {
    var tone: [synth.rate / 5]i16 = undefined;
    for (&tone, 0..) |*s, i| {
        const x: f32 = @as(f32, @floatFromInt(i)) / tone.len;
        const hann = 0.5 - 0.5 * @cos(std.math.tau * x);
        s.* = @intFromFloat(12000 * hann * @sin(std.math.tau * 300 * x));
    }
    var pair: [2]Mixer = .{ .{}, .{} };
    pair[1].set_math(.int);
    var outs: [2][533 * channels]i16 = undefined;
    var worst: i32 = 0;
    for (0..60) |tick| {
        for (&pair, &outs) |*m, *o| {
            if (tick == 0) m.play(&tone, full, -side / 2, 0);
            if (tick == 10) m.play(&tone, full / 2, side, 20);
            if (tick == 20) m.set_room(.{ .delay_ms = 200, .feedback = 0.6, .wet = 0.5 });
            m.mix(o);
        }
        for (outs[0], outs[1]) |a, b| {
            worst = @max(worst, @as(i32, @intCast(@abs(@as(i32, a) - b))));
        }
    }
    try std.testing.expect(worst <= 8);
}

test "an adpcm voice plays what the codec decodes, through pitch and to its end" {
    var pcm: [700]i16 = undefined;
    for (&pcm, 0..) |*s, i| s.* = @intFromFloat(9000 * @sin(@as(f32, @floatFromInt(i)) * 0.03));
    var data: [adpcm.bytes_of(700)]u8 = undefined;
    adpcm.encode(&pcm, &data);
    var decoded: [700]i16 = undefined;
    adpcm.decode_all(&data, &decoded);
    for ([_]i8{ 0, 100, -60 }) |pitch| {
        var a: Mixer = .{};
        var b: Mixer = .{};
        a.play(&decoded, full, 0, pitch);
        b.play_adpcm(&data, 700, full, 0, pitch);
        var oa: [1500 * channels]i16 = undefined;
        var ob: [1500 * channels]i16 = undefined;
        a.mix(&oa);
        b.mix(&ob);
        try std.testing.expectEqualSlices(i16, &oa, &ob);
    }
}
