// sums up to `voices` sounds and the beds into one interleaved stereo stream (left, right),
// pure and allocation free. each voice has a gain, a pan (balance: the middle plays at full
// on both sides, a hard side silences the other) and a pitch (played faster or slower,
// linear in between samples). a new sound takes a free voice or the one closest to its
// end. the voices go through a one pole low pass (the 16 bit console feel), then a feedback
// echo of their middle comes back on both sides: the room, whose delay, feedback, wetness
// and damping glide to the place the listener is in. the beds (shaped noise, `bed.zig`)
// join after the low pass and skip the echo; crickets (`cricket.zig`) and the leaves' rustle
// (`rustle.zig`) are beds of their own that sound into the voices. live calls (`call.zig`)
// join the voices, the far ones with more of them sent to the echo than heard dry.
const std = @import("std");
const synth = @import("synth");
const bed = @import("bed.zig");
const cricket = @import("cricket.zig");
const rustle = @import("rustle.zig");
pub const call = @import("call.zig");

const Mixer = @This();

pub const voices = 16;
pub const channels = 2;
const lowpass_hz = 7000;
const lowpass = 1 - @exp(-std.math.tau * lowpass_hz / @as(f32, synth.rate));
const block = 256;
const longest_echo_ms = 250;
const echo_cap = synth.rate * longest_echo_ms / 1000;
// samples the echo delay may move per sample (a slight pitch bend, no clicks)
const delay_glide: f32 = 4.0 / @as(f32, block);
// seconds the other room values take to settle most of the way
const room_glide_s = 1.0;

pub const full = 255;
// pan range: -`side` hard left, 0 middle, `side` hard right
pub const side = 127;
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

sound: [voices][]const i16 = @splat(&.{}),
// fixed point, `frac_bits` below the sample index
pos: [voices]u32 = @splat(0),
speed: [voices]u32 = @splat(pitch_unit),
// per voice and side volume, `full` = as rendered
gain: [voices][channels]i32 = @splat(.{ full, full }),
lp: [channels]f32 = @splat(0),
echo: [echo_cap]f32 = @splat(0),
echo_at: u32 = 0,
echo_lp: f32 = 0,
room: Room = .{},
room_now: Room = .{},
delay: f32 = 80.0 * synth.rate / 1000,
beds: []const Bed = &.{},
bed_state: [bed.max]BedState = undefined,
// per bed target: gain (`full` = the spec's level), pan and drive
bed_gain: [bed.max]u8 = @splat(0),
bed_pan: [bed.max]i8 = @splat(0),
bed_drive: [bed.max]u8 = @splat(0),
calls: [call.voices]call.Voice = @splat(.{}),

pub fn set_beds(self: *Mixer, specs: []const Bed) void {
    std.debug.assert(specs.len <= bed.max);
    self.beds = specs;
    for (specs, self.bed_state[0..specs.len], 0..) |spec, *st, i| st.* = switch (spec) {
        .noise => .{ .noise = .init(@intCast(i + 1)) },
        .cricket => .{ .cricket = .init(@intCast(i + 1)) },
        .rustle => .{ .rustle = .init(@intCast(i + 1)) },
    };
}

pub fn set_levels(self: *Mixer, levels: []const Level) void {
    for (levels, 0..) |l, i| {
        self.bed_gain[i] = l.gain;
        self.bed_pan[i] = l.pan;
        self.bed_drive[i] = l.drive;
    }
}

// a live call takes a free call voice; with none free it is not heard
pub fn play_call(self: *Mixer, e: call.Event) void {
    for (&self.calls) |*v| if (v.first == null) return v.start(e);
}

pub fn set_room(self: *Mixer, r: Room) void {
    self.room = r;
}

pub fn play(self: *Mixer, samples: []const i16, gain: u8, pan: i8, pitch: i8) void {
    var pick: usize = 0;
    var least: usize = std.math.maxInt(usize);
    for (self.sound, self.pos, 0..) |s, p, i| {
        const left = s.len -| (p >> frac_bits);
        if (left < least) {
            least = left;
            pick = i;
        }
    }
    const p: i32 = std.math.clamp(@as(i32, pan), -side, side);
    self.sound[pick] = samples;
    self.pos[pick] = 0;
    self.speed[pick] = @intCast(pitch_unit + @as(i32, pitch));
    self.gain[pick] = .{
        @divTrunc(@as(i32, gain) * @min(side, side - p), side),
        @divTrunc(@as(i32, gain) * @min(side, side + p), side),
    };
}

// `out` holds left, right pairs
pub fn mix(self: *Mixer, out: []i16) void {
    var at: usize = 0;
    while (at < out.len) {
        const n = @min(block * channels, out.len - at);
        self.mix_block(out[at..][0..n]);
        at += n;
    }
}

fn mix_block(self: *Mixer, out: []i16) void {
    const frames = out.len / channels;
    var dry: [block * channels]i32 = @splat(0);
    for (&self.sound, &self.pos, self.speed, self.gain) |s, *pos, speed, g| {
        for (0..frames) |k| {
            const i = pos.* >> frac_bits;
            if (i >= s.len) break;
            const frac: i32 = @intCast(pos.* & (pitch_unit - 1));
            const a: i32 = s[i];
            const b: i32 = if (i + 1 < s.len) s[i + 1] else 0;
            const v = a + ((b - a) * frac >> frac_bits);
            for (0..channels) |c| dry[k * channels + c] += @divTrunc(v * g[c], full);
            pos.* += speed;
        }
    }
    var send: [block]i32 = @splat(0);
    for (&self.calls) |*v| if (v.first != null) v.add(dry[0..out.len], send[0..frames]);
    var beds: [block * channels]f32 = @splat(0);
    for (self.beds, self.bed_state[0..self.beds.len], 0..) |spec, *st, i| switch (spec) {
        .noise => |n| {
            const g = @as(f32, @floatFromInt(self.bed_gain[i])) / full;
            const p = @as(f32, @floatFromInt(self.bed_pan[i])) / side;
            st.noise.add(n, beds[0..out.len], g, p, self.bed_drive[i]);
        },
        .cricket => |c| {
            const g = self.bed_gain[i];
            st.cricket.add(c, dry[0..out.len], g, self.bed_pan[i], self.bed_drive[i]);
        },
        .rustle => |r| {
            const g = self.bed_gain[i];
            st.rustle.add(r, dry[0..out.len], g, self.bed_pan[i], self.bed_drive[i]);
        },
    };
    const want = self.glide_room(frames);
    const r = self.room_now;
    for (0..frames) |k| {
        for (&self.lp, 0..) |*l, c| {
            l.* += lowpass * (@as(f32, @floatFromInt(dry[k * channels + c])) - l.*);
        }
        self.delay += std.math.clamp(want - self.delay, -delay_glide, delay_glide);
        const delayed = self.echo_tap();
        self.echo_lp += r.damp * (delayed - self.echo_lp);
        const mid = (self.lp[0] + self.lp[1]) / 2 + @as(f32, @floatFromInt(send[k]));
        self.echo[self.echo_at] = mid + r.feedback * self.echo_lp;
        self.echo_at = (self.echo_at + 1) % echo_cap;
        for (self.lp, 0..) |l, c| {
            const y = l + r.wet * delayed + beds[k * channels + c];
            const clamped = std.math.clamp(@round(y), std.math.minInt(i16), std.math.maxInt(i16));
            out[k * channels + c] = @intFromFloat(clamped);
        }
    }
}

// the echo `delay` samples back, linear in between
fn echo_tap(self: *const Mixer) f32 {
    const back = @floor(self.delay);
    const frac = self.delay - back;
    const n: u32 = @intFromFloat(back);
    const i = (self.echo_at + echo_cap - n) % echo_cap;
    const j = (i + echo_cap - 1) % echo_cap;
    return self.echo[i] + (self.echo[j] - self.echo[i]) * frac;
}

// glides the room values a block on, returns the delay the echo glides to
fn glide_room(self: *Mixer, frames: usize) f32 {
    const to = self.room;
    const k = 1 - @exp(-@as(f32, @floatFromInt(frames)) / (room_glide_s * synth.rate));
    const now = &self.room_now;
    now.feedback += (to.feedback - now.feedback) * k;
    now.wet += (to.wet - now.wet) * k;
    now.damp += (to.damp - now.damp) * k;
    return std.math.clamp(to.delay_ms, 1, longest_echo_ms - 1) * synth.rate / 1000;
}

test "mix sums voices on both sides, clamps, and voices end" {
    const t = std.testing;
    var m: Mixer = .{};
    const steady: [400]i16 = @splat(1000);
    const loud: [400]i16 = @splat(30000);
    m.play(&steady, full, 0, 0);
    m.play(&loud, full, 0, 0);
    var out: [800 * channels]i16 = undefined;
    m.mix(&out);
    // the low pass settles on the sum within a few samples
    try t.expectEqual(@as(i16, 31000), out[300 * channels]);
    try t.expectEqual(@as(i16, 31000), out[300 * channels + 1]);
    // both voices ended (the echo is still quiet this early)
    try t.expect(@abs(out[600 * channels]) < 100);
    m.play(&loud, full, 0, 0);
    m.play(&loud, full, 0, 0);
    m.mix(out[0 .. 400 * channels]);
    try t.expectEqual(@as(i16, std.math.maxInt(i16)), out[300 * channels]);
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
    var out: [block * channels]i16 = undefined;
    m.mix(&out);
    for (out) |s| try t.expectEqual(@as(i16, 0), s);
    m.bed_gain[0] = full;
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
    const before = m.delay;
    m.room = .{ .delay_ms = 200, .wet = 0.1 };
    var out: [block * channels]i16 = undefined;
    m.mix(&out);
    try t.expectApproxEqAbs(before + delay_glide * block, m.delay, 1e-3);
    for (0..2000) |_| m.mix(&out);
    try t.expectApproxEqAbs(@as(f32, 200.0 * synth.rate / 1000), m.delay, 1e-3);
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
