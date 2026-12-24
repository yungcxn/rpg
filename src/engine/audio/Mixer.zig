//! sums the voices and beds into one stereo stream with a gliding room echo, pure, no allocation

const layout = @import("engine:shader/layout.zig");
const std = @import("std");
const audio_synth = @import("engine:audio/synth.zig");
const maker_bed = @import("engine:audio/maker/bed.zig");
const cricket = @import("engine:audio/maker/cricket.zig");
const rustle = @import("engine:audio/maker/rustle.zig");
const Limiter = @import("engine:audio/Limiter.zig");
const panning = @import("engine:audio/panning.zig");
const maker_call = @import("engine:audio/maker/call.zig");
const adpcm = @import("engine:audio/adpcm.zig");
const Held = @import("engine:audio/Held.zig");
const Width = @import("engine:audio/Width.zig");

const Mixer = @This();

pub const voices = 16;
pub const channels = 2;
// the most frames one fixed tick renders (tick_frames), a buffer's size
pub const tick_frames_most = audio_synth.rate / layout.ticks_per_second + 1;
const lowpass_hz = 7000;
const lowpass = 1 - @exp(-std.math.tau * lowpass_hz / @as(f32, audio_synth.rate));
const longest_echo_ms = 250;
const echo_cap = audio_synth.rate * longest_echo_ms / 1000;
// samples the echo delay may move per sample (a slight pitch bend, no clicks)
const delay_glide: f32 = 4.0 / @as(f32, audio_synth.block_frames);
// seconds the other room values take to settle most of the way
const room_glide_s = 1.0;

pub const full = 255;
const q16_bits = 16;
const q16_one = 1 << q16_bits;
const ambience_lu = 5.0;
const ambience_gain: f32 = @exp(ambience_lu * @log(10.0) / 20.0);
// playback speed in 1/`pitch_unit` steps: `pitch` p plays at (pitch_unit + p) / pitch_unit
pub const pitch_unit = 256;
const frac_bits = 8;

// a bed's target: gain (`full` = the spec's level), pan and drive (a cricket: chirps a
// minute; a driven noise bed: its swell; the rustle: grains a second)
pub const Level = struct { gain: u8 = 0, pan: i8 = 0, drive: u8 = 0 };

pub const Bed = union(enum) {
    noise: maker_bed.Spec,
    cricket: cricket.Spec,
    rustle: rustle.Spec,
};
const BedState = union(enum) {
    noise: maker_bed.State,
    cricket: cricket.State,
    rustle: rustle.State,
};

/// what a game hands its mixer once: sounds and calls a voice names by id, the beds by slot
pub const Tables = struct {
    clips: []const adpcm.Clip = &.{},
    calls: []const maker_call.Spec = &.{},
    beds: []const Bed = &.{},
    // the master bus level ahead of the limiter
    volume: f32 = 1,
};

pub const Room = struct {
    delay_ms: f32 = 80,
    feedback: f32 = 0.35,
    wet: f32 = 0.3,
    // low pass in the echo loop, 1 = open
    damp: f32 = 0.5,
};

tables: Tables = .{},
// each voice's sound, its place in tables.clips
clip: [voices]u16 = @splat(0),
stream: [voices]adpcm.Stream = @splat(.{}),
// fixed point, `frac_bits` below the sample index
pos: [voices]u32 = @splat(0),
speed: [voices]u32 = @splat(pitch_unit),
// per voice and side volume in q16 (as rendered: q16_one), so the voice loop shifts
gain_q16: [voices][channels]i32 = @splat(.{ q16_one, q16_one }),
held: [Held.max]Held = @splat(.{}),
width: Width = .{},
lowpass_state: [channels]f32 = @splat(0),
echo: [echo_cap]f32 = @splat(0),
echo_write_at: u32 = 0,
echo_lowpass: f32 = 0,
room: Room = .{},
room_now: Room = .{},
echo_delay_samples: f32 = 80.0 * audio_synth.rate / 1000,
bed_state: [maker_bed.max]BedState = undefined,
bed_level: [maker_bed.max]Level = @splat(.{}),
calls: [maker_call.voices]maker_call.Voice = @splat(.{}),
// the master bus level ahead of the limiter, 1 = as mixed (the game sets its own)
volume: f32 = 1,
limiter: Limiter = .{},
// voices short (a sound cut off, a call not heard), until the owner takes the count
stolen_voices: u32 = 0,

/// what a state dump leaves out (engine/dump.zig), each with its reason
pub const dump_skip = .{
    .tables = "the game's tables, handed over at start, outlive a load",
    .stolen_voices = "a count the mix thread takes each block, no state",
};

pub fn init(tables: Tables) Mixer {
    std.debug.assert(tables.beds.len <= maker_bed.max);
    var m: Mixer = .{ .tables = tables, .volume = tables.volume };
    const states = m.bed_state[0..tables.beds.len];
    for (tables.beds, states, 0..) |spec, *state, index| state.* = switch (spec) {
        .noise => .{ .noise = .init(@intCast(index + 1)) },
        .cricket => .{ .cricket = .init(@intCast(index + 1)) },
        .rustle => .{ .rustle = .init(@intCast(index + 1)) },
    };
    return m;
}

pub fn set_levels(self: *Mixer, levels: *const [maker_bed.max]Level) void {
    self.bed_level = levels.*;
}

/// what each held voice shall do from the next block on
pub fn set_held(self: *Mixer, wants: *const [Held.max]Held.Want) void {
    for (&self.held, wants) |*held, want| held.want = want;
}

// a live call takes a free call voice; with none free it is not heard
pub fn play_call(self: *Mixer, event: maker_call.Event) void {
    for (&self.calls) |*voice| if (!voice.on) return voice.start(self.tables.calls, event);
    self.stolen_voices +%= 1;
}

pub fn set_room(self: *Mixer, room: Room) void {
    self.room = room;
}

// a sound decoded as it plays, by its place in tables.clips
pub fn play(self: *Mixer, sound: u16, gain: u8, pan: i8, pitch: i8) void {
    const pick = self.start(gain, pan, pitch);
    self.clip[pick] = sound;
    self.stream[pick] = .init(self.tables.clips[sound]);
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
    if (least > 0) self.stolen_voices +%= 1;
    self.stream[pick] = .{};
    self.pos[pick] = 0;
    self.speed[pick] = @intCast(pitch_unit + @as(i32, pitch));
    for (&self.gain_q16[pick], panning.gains(gain, pan)) |*q16, side| {
        q16.* = @divTrunc(side * q16_one, full);
    }
    return pick;
}

// `out` holds left, right pairs
pub fn mix(self: *Mixer, out: []i16) void {
    var at: usize = 0;
    while (at < out.len) {
        const count = @min(audio_synth.block_frames * channels, out.len - at);
        self.mix_block(out[at..][0..count]);
        at += count;
    }
}

fn mix_block(self: *Mixer, out: []i16) void {
    const frames = out.len / channels;
    var dry: [audio_synth.block_frames * channels]i32 = @splat(0);
    // what the wide sounds send to the width line
    var sent: [audio_synth.block_frames]i32 = @splat(0);
    var any_wide = false;
    for (&self.stream, &self.pos, self.speed, self.gain_q16, self.clip) |
        *stream,
        *pos,
        speed,
        side_gain,
        sound,
    | {
        if (pos.* >> frac_bits >= stream.len) continue;
        // locals: stores into dry would otherwise reload both through self every frame
        var at = pos.*;
        var decoder = stream.*;
        defer {
            pos.* = at;
            stream.* = decoder;
        }
        const data = self.tables.clips[sound].data;
        const width: i32 = self.tables.clips[sound].width;
        const middle_gain = (side_gain[0] + side_gain[1]) >> 1;
        any_wide = any_wide or width > 0;
        switch (width > 0) {
            // a loop each: a narrow voice pays nothing for the width
            inline else => |wide| for (0..frames) |frame| {
                const sample_at = at >> frac_bits;
                if (sample_at >= decoder.len) break;
                const frac: i32 = @intCast(at & (pitch_unit - 1));
                const two = decoder.pair(data, sample_at);
                const value = two[0] + ((two[1] - two[0]) * frac >> frac_bits);
                for (0..channels) |channel| {
                    dry[frame * channels + channel] += value * side_gain[channel] >> q16_bits;
                }
                if (wide) sent[frame] += (value * middle_gain >> q16_bits) * width >> 8;
                at += speed;
            },
        }
    }

    for (&self.held) |*held| {
        any_wide = any_wide or self.may_be_wide(held);
        held.add(self.tables.clips, dry[0..out.len], sent[0..frames]);
    }
    self.width.add(if (any_wide) &sent else null, dry[0..out.len]);

    var wild: [audio_synth.block_frames * channels]i32 = @splat(0);
    var wild_send: [audio_synth.block_frames]i32 = @splat(0);
    for (&self.calls) |*voice| {
        if (voice.on) voice.add(self.tables.calls, wild[0..out.len], wild_send[0..frames]);
    }

    var beds: [audio_synth.block_frames * channels]f32 = @splat(0);
    const bed_count = self.tables.beds.len;
    for (self.tables.beds, self.bed_state[0..bed_count], self.bed_level[0..bed_count]) |
        spec,
        *state,
        level,
    | switch (spec) {
        .noise => |noise| {
            const gain = @as(f32, @floatFromInt(level.gain)) / full * ambience_gain;
            const pan = @as(f32, @floatFromInt(level.pan)) / panning.side;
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
    for (dry[0..out.len], wild[0..out.len]) |*mixed, voice| mixed.* += scaled(voice);
    var send: [audio_synth.block_frames]i32 = undefined;
    for (send[0..frames], wild_send[0..frames]) |*mixed, voice| mixed.* = scaled(voice);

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

// a hold may begin or change its clip within the block
fn may_be_wide(self: *const Mixer, held: *const Held) bool {
    return self.width_of(held.clip) | self.width_of(held.want.head) |
        self.width_of(held.want.loop) | self.width_of(held.running.loop) > 0;
}

fn width_of(self: *const Mixer, clip: u16) i32 {
    return if (clip == Held.none) 0 else self.tables.clips[clip].width;
}

fn scaled(value: i32) i32 {
    return @intFromFloat(@round(@as(f32, @floatFromInt(value)) * ambience_gain));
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
    const settle = 1 - @exp(-@as(f32, @floatFromInt(frames)) / (room_glide_s * audio_synth.rate));
    const now = &self.room_now;
    now.feedback += (target.feedback - now.feedback) * settle;
    now.wet += (target.wet - now.wet) * settle;
    now.damp += (target.damp - now.damp) * settle;
    return std.math.clamp(target.delay_ms, 1, longest_echo_ms - 1) * audio_synth.rate / 1000;
}

// a test sound encoded into `data`; steady levels of n << shift >> 1 (n under 8) come back exact
fn encoded(pcm: []const i16, data: []u8) adpcm.Clip {
    const bytes = data[0..adpcm.bytes_of(pcm.len)];
    adpcm.encode(pcm, bytes);
    return .init(bytes, @intCast(pcm.len));
}

// the whole frames fixed tick `tick` (from 1) renders: a second of ticks sums to the rate
pub fn tick_frames(tick: u64) usize {
    const end = tick * audio_synth.rate / layout.ticks_per_second;
    const begin = (tick - 1) * audio_synth.rate / layout.ticks_per_second;
    return @intCast(end - begin);
}

/// a share 0..1 of the full gain, clamped
pub fn gain_of(share: f32) u8 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * full));
}

/// the gain of a source `distance` away that is heard to `reach`: a squared fall to 0 there
pub fn falloff(distance: f32, reach: f32) u8 {
    const nearness = std.math.clamp(1 - distance / reach, 0, 1);
    return gain_of(nearness * nearness);
}

/// the `pitch` that plays `semis` semitones off, clamped to what a voice can play
pub fn pitch_of(semis: f32) i8 {
    const speed = @exp2(semis / 12);
    const steps = @round((speed - 1) * pitch_unit);
    return @intFromFloat(std.math.clamp(steps, -128, 127));
}

test "falloff: full at the source, quieter away, silent at the reach" {
    try std.testing.expectEqual(@as(u8, full), falloff(0, 6));
    try std.testing.expect(falloff(2, 6) < full and falloff(2, 6) > falloff(4, 6));
    try std.testing.expectEqual(@as(u8, 0), falloff(6, 6));
    try std.testing.expectEqual(@as(u8, 0), falloff(9, 6));
}

test "pitch steps: an octave down is half speed, up clamps at the voice's limit" {
    try std.testing.expectEqual(@as(i8, 0), pitch_of(0));
    try std.testing.expectEqual(@as(i8, -128), pitch_of(-12));
    try std.testing.expectEqual(@as(i8, 127), pitch_of(12));
    try std.testing.expectEqual(@as(i8, 31), pitch_of(2));
}

test "a second of ticks renders exactly a second of sound" {
    var count: usize = 0;
    for (1..layout.ticks_per_second + 1) |tick| count += tick_frames(tick);
    try std.testing.expectEqual(@as(usize, audio_synth.rate), count);
    for (1..layout.ticks_per_second + 1) |tick| try std.testing.expect(
        tick_frames(tick) <= tick_frames_most,
    );
}

test "mix sums voices on both sides and voices end" {
    const t = std.testing;
    const steady: [400]i16 = @splat(1024);
    const loud: [400]i16 = @splat(20480);
    var data: [2][adpcm.bytes_of(400)]u8 = undefined;
    const clips = [_]adpcm.Clip{ encoded(&steady, &data[0]), encoded(&loud, &data[1]) };
    var m: Mixer = .init(.{ .clips = &clips });
    m.play(0, full, 0, 0);
    m.play(1, full, 0, 0);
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
    const Meter = @import("engine:dev/Meter.zig");
    var tone: [3000]i16 = undefined;
    for (&tone, 0..) |*s, i| {
        const x: f32 = @floatFromInt(i);
        const hann = 0.5 - 0.5 * @cos(std.math.tau * x / tone.len);
        s.* = @intFromFloat(30000 * @sin(x * 0.07) * hann);
    }
    var data: [adpcm.bytes_of(tone.len)]u8 = undefined;
    const clips = [_]adpcm.Clip{encoded(&tone, &data)};
    var m: Mixer = .init(.{ .clips = &clips });
    for (0..8) |_| m.play(0, full, 0, 0);
    var out: [6000 * channels]i16 = undefined;
    m.mix(&out);
    var loudest: u32 = 0;
    for (out) |s| loudest = @max(loudest, @abs(@as(i32, s)));
    try t.expect(loudest <= 30000);
    try t.expect(loudest > @as(u32, @intFromFloat(Limiter.ceiling)) - 1000);
    var meter: Meter = .init(audio_synth.rate, channels);
    meter.add(&out);
    try t.expectEqual(@as(u64, 0), meter.result().clicks);
    var quiet: Mixer = .init(.{ .clips = &clips });
    quiet.play(0, full / 2, 0, 0);
    var a: [6000 * channels]i16 = undefined;
    quiet.mix(&a);
    try t.expectEqual(@as(f32, 1), quiet.limiter.gain);
    var peak: u32 = 0;
    for (a) |s| peak = @max(peak, @abs(@as(i32, s)));
    try t.expect(peak < @as(u32, @intFromFloat(Limiter.ceiling)));
}

test "the echo comes back late and softer" {
    const t = std.testing;
    const echo_len = audio_synth.rate * 80 / 1000;
    const click: [64]i16 = @splat(20480);
    var data: [adpcm.bytes_of(64)]u8 = undefined;
    const clips = [_]adpcm.Clip{encoded(&click, &data)};
    var m: Mixer = .init(.{ .clips = &clips });
    m.play(0, full, 0, 0);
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
    const long: [10]i16 = @splat(1);
    const short: [3]i16 = @splat(2);
    const fresh: [5]i16 = @splat(7);
    var data: [3][adpcm.bytes_of(10)]u8 = undefined;
    const clips = [_]adpcm.Clip{
        encoded(&long, &data[0]), encoded(&short, &data[1]), encoded(&fresh, &data[2]),
    };
    var m: Mixer = .init(.{ .clips = &clips });
    for (0..voices - 1) |_| m.play(0, full, 0, 0);
    m.play(1, full, 0, 0);
    m.play(2, full, 0, 0);
    try std.testing.expectEqual(@as(u32, 5), m.stream[voices - 1].len);
    try std.testing.expectEqual(@as(u32, 1), m.stolen_voices);
}

test "a call with every call voice singing is not heard and counts" {
    const calls = [_]maker_call.Spec{.{
        .phrases = &.{.{ .notes = &.{.{ .hz = 1500, .ms = 90 }} }},
        .level = 200,
    }};
    var m: Mixer = .init(.{ .calls = &calls });
    for (0..maker_call.voices) |_| m.play_call(.{ .call = 0, .seed = 1, .gain = full, .pan = 0 });
    try std.testing.expectEqual(@as(u32, 0), m.stolen_voices);
    m.play_call(.{ .call = 0, .seed = 2, .gain = full, .pan = 0 });
    try std.testing.expectEqual(@as(u32, 1), m.stolen_voices);
}

test "a quieter voice plays at its gain" {
    const steady: [400]i16 = @splat(10240);
    var data: [adpcm.bytes_of(400)]u8 = undefined;
    const clips = [_]adpcm.Clip{encoded(&steady, &data)};
    var m: Mixer = .init(.{ .clips = &clips });
    m.play(0, full / 5, 0, 0);
    var out: [300 * channels]i16 = undefined;
    m.mix(&out);
    try std.testing.expect(@abs(out[200 * channels] - 2048) <= 2);
}

test "the volume scales the mix" {
    const steady: [400]i16 = @splat(10240);
    var data: [adpcm.bytes_of(400)]u8 = undefined;
    const clips = [_]adpcm.Clip{encoded(&steady, &data)};
    var m: Mixer = .init(.{ .clips = &clips });
    m.volume = 0.5;
    m.play(0, full, 0, 0);
    var out: [300 * channels]i16 = undefined;
    m.mix(&out);
    try std.testing.expect(@abs(out[200 * channels] - 5120) <= 2);
}

test "pan: a hard side silences the other, halfway keeps the near side full" {
    const t = std.testing;
    const steady: [400]i16 = @splat(10240);
    var data: [adpcm.bytes_of(400)]u8 = undefined;
    const clips = [_]adpcm.Clip{encoded(&steady, &data)};
    var out: [300 * channels]i16 = undefined;
    var left: Mixer = .init(.{ .clips = &clips });
    left.play(0, full, -panning.side, 0);
    left.mix(&out);
    try t.expect(@abs(out[200 * channels] - 10240) <= 2);
    try t.expect(@abs(out[200 * channels + 1]) <= 2);
    var half: Mixer = .init(.{ .clips = &clips });
    half.play(0, full, panning.side / 2 + 1, 0);
    half.mix(&out);
    try t.expect(@abs(out[200 * channels] - 5120) <= 100);
    try t.expect(@abs(out[200 * channels + 1] - 10240) <= 2);
}

test "a wide sound differs between the ears, a narrow one never, their middle is the same" {
    const t = std.testing;
    var tone: [2000]i16 = undefined;
    for (&tone, 0..) |*s, i| s.* = @intFromFloat(9000 * @sin(@as(f32, @floatFromInt(i)) * 0.2));
    var data: [adpcm.bytes_of(tone.len)]u8 = undefined;
    const narrow = encoded(&tone, &data);
    var clips = [_]adpcm.Clip{ narrow, narrow };
    clips[1].width = full;
    for ([_]bool{ false, true }) |held| {
        var outs: [2][1500 * channels]i16 = undefined;
        for (&outs, 0..) |*out, clip| {
            var m: Mixer = .init(.{ .clips = &clips });
            var wants = Held.silent;
            wants[0] = .{ .loop = @intCast(clip), .gain = full };
            if (held) m.set_held(&wants) else m.play(@intCast(clip), full, 0, 0);
            m.mix(out);
            try t.expectEqual(clip == 1, m.width.left > 0);
        }
        var apart: u32 = 0;
        for (0..1500) |frame| {
            const one = outs[0][frame * channels ..][0..channels];
            const wide = outs[1][frame * channels ..][0..channels];
            try t.expectEqual(one[0], one[1]);
            apart = @max(apart, @abs(@as(i32, wide[0]) - wide[1]));
            try t.expect(@abs(@as(i32, wide[0]) + wide[1] - 2 * @as(i32, one[0])) <= 4);
        }
        try t.expect(apart > 3000);
    }
}

test "pitch: faster ends sooner, slower later" {
    const t = std.testing;
    const steady: [300]i16 = @splat(10240);
    var data: [adpcm.bytes_of(300)]u8 = undefined;
    const clips = [_]adpcm.Clip{encoded(&steady, &data)};
    var out: [300 * channels]i16 = undefined;
    var fast: Mixer = .init(.{ .clips = &clips });
    fast.play(0, full, 0, 127);
    fast.mix(&out);
    try t.expect(@abs(out[250 * channels]) < 1000);
    var slow: Mixer = .init(.{ .clips = &clips });
    slow.play(0, full, 0, -64);
    slow.mix(&out);
    try t.expect(@abs(out[250 * channels] - 10240) <= 2);
}

test "beds join the mix at their gain, silent at 0" {
    const t = std.testing;
    const specs = [_]Bed{.{ .noise = .{ .freq = 600, .level = 0.3 } }};
    var m: Mixer = .init(.{ .beds = &specs });
    var out: [audio_synth.block_frames * channels]i16 = undefined;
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
    var out: [audio_synth.block_frames * channels]i16 = undefined;
    m.mix(&out);
    try t.expectApproxEqAbs(
        before + delay_glide * audio_synth.block_frames,
        m.echo_delay_samples,
        1e-3,
    );
    for (0..2000) |_| m.mix(&out);
    try t.expectApproxEqAbs(@as(f32, 200.0 * audio_synth.rate / 1000), m.echo_delay_samples, 1e-3);
    try t.expectApproxEqAbs(@as(f32, 0.1), m.room_now.wet, 1e-3);
}

test "an echo tail stays click free while its delay glides, in tick sized pieces" {
    const Meter = @import("engine:dev/Meter.zig");
    var tone: [audio_synth.rate / 5]i16 = undefined;
    for (&tone, 0..) |*s, i| {
        const x: f32 = @as(f32, @floatFromInt(i)) / tone.len;
        const hann = 0.5 - 0.5 * @cos(std.math.tau * x);
        s.* = @intFromFloat(20000 * hann * @sin(std.math.tau * 50 * x / 5));
    }
    var data: [adpcm.bytes_of(tone.len)]u8 = undefined;
    const clips = [_]adpcm.Clip{encoded(&tone, &data)};
    var m: Mixer = .init(.{ .clips = &clips });
    m.room = .{ .delay_ms = 10, .feedback = 0.6, .wet = 1, .damp = 1 };
    m.room_now = m.room;
    m.play(0, full, 0, 0);
    var meter: Meter = .init(audio_synth.rate, channels);
    var out: [533 * channels]i16 = undefined;
    for (0..60) |_| {
        m.mix(&out);
        meter.add(&out);
    }
    try std.testing.expectEqual(@as(u64, 0), meter.result().clicks);
}

test "a mixer dumped mid note mixes on sample for sample: voices, calls, beds and echo" {
    const dump = @import("engine:dump.zig");
    var tone: [audio_synth.rate / 2]i16 = undefined;
    for (&tone, 0..) |*s, i| s.* = @intFromFloat(9000 * @sin(@as(f32, @floatFromInt(i)) * 0.03));
    var data: [adpcm.bytes_of(tone.len)]u8 = undefined;
    const clips = [_]adpcm.Clip{encoded(&tone, &data)};
    const calls = [_]maker_call.Spec{.{
        .phrases = &.{.{ .notes = &.{
            .{ .hz = 1500, .ms = 90, .gap = 30 },
            .{ .hz = 900, .ms = 60 },
        } }},
        .songs = .{ 3, 3 },
        .level = 200,
    }};
    const specs = [_]Bed{.{ .noise = .{ .freq = 600, .level = 0.3 } }};
    const tables: Tables = .{ .clips = &clips, .calls = &calls, .beds = &specs };
    var a: Mixer = .init(tables);
    a.bed_level[0].gain = full;
    a.room = .{ .delay_ms = 120, .wet = 0.4 };
    a.play(0, full, 30, 20);
    a.play_call(.{ .call = 0, .seed = 7, .gain = 200, .pan = -40, .far = 90 });
    var out_a: [audio_synth.block_frames * channels]i16 = undefined;
    var out_b: [audio_synth.block_frames * channels]i16 = undefined;
    for (0..20) |_| a.mix(&out_a);
    const Root = struct { mixer: *Mixer };
    var buf: [dump.size(Root)]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    try dump.write(&w, Root{ .mixer = &a });
    var b: Mixer = .init(tables);
    try std.testing.expect((try dump.read(w.buffered(), Root{ .mixer = &b })).same());
    for (0..60) |_| {
        a.mix(&out_a);
        b.mix(&out_b);
        try std.testing.expectEqualSlices(i16, &out_a, &out_b);
    }
}
