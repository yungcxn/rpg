//! a voice that sounds as long as the game says so: a head once, then a loop, bent as it runs, cut

const std = @import("std");
const audio_synth = @import("engine:audio/synth.zig");
const adpcm = @import("engine:audio/adpcm.zig");
const panning = @import("engine:audio/panning.zig");

const Held = @This();

// two for one hold (a body and a crackle whose loops never meet), for two things at once; the last
// two are what the player does not hold
pub const max = 6;
pub const none = std.math.maxInt(u16);
pub const silent: [max]Want = @splat(.{});

/// what a held voice shall do now, stated every tick; one word, so a thread reads it whole
pub const Want = packed struct(u64) {
    // places in the mixer's clips, or `none`: played once, then over and over
    head: u16 = none,
    loop: u16 = none,
    gain: u8 = 0,
    pan: i8 = 0,
    // speed, as a played sound's
    pitch: i8 = 0,
    // another one starts the head anew, though the sounds are the same
    take: u8 = 0,

    fn same_sound(a: Want, b: Want) bool {
        return a.head == b.head and a.loop == b.loop and a.take == b.take;
    }
};

const channels = 2;
const speed_unit = 256;
const full = 255;
// frames a cut takes: under it clicks, a shot never hears it
const cut_frames = audio_synth.rate * 3 / 1000;
// the share of the way gain and speed go in a frame: most of it in 3 ms
const glide = 1.0 / @as(f32, cut_frames);

want: Want = .{},
running: Want = .{},
// the clip that sounds now, `none`: quiet until the want changes
clip: u16 = none,
stream: adpcm.Stream = .{},
// the clip's first sample: what a loop's last one runs into
first: i32 = 0,
// frames into the clip
at: f32 = 0,
speed: f32 = speed_unit,
gain: [channels]f32 = @splat(0),
cut_left: u32 = cut_frames,

/// adds its next frames to `out` (left, right pairs), what of them is wide to `sent`, one a frame
pub fn add(self: *Held, clips: []const adpcm.Clip, out: []i32, sent: []i32) void {
    const speed: f32 = @floatFromInt(speed_unit + @as(i32, self.want.pitch));
    var gain: [channels]f32 = undefined;
    for (&gain, panning.gains(self.want.gain, self.want.pan)) |*side, whole| {
        side.* = @as(f32, @floatFromInt(whole)) / full;
    }

    var frame: usize = 0;
    while (frame < out.len) : (frame += channels) {
        const stays = self.want.same_sound(self.running);
        if (!stays and (self.clip == none or self.cut_left == 0)) {
            self.running = self.want;
            self.cut_left = cut_frames;
            self.speed = speed;
            self.gain = gain;
            const head = self.want.head;
            self.begin(clips, if (head != none) head else self.want.loop);
        }
        if (self.clip == none) return;

        // a voice being cut keeps the gain and speed it had
        if (self.want.same_sound(self.running)) {
            self.speed += (speed - self.speed) * glide;
            for (&self.gain, gain) |*now, to| now.* += (to - now.*) * glide;
            self.cut_left = @min(self.cut_left + 1, cut_frames);
        } else self.cut_left -= 1;
        const share = @as(f32, @floatFromInt(self.cut_left)) / cut_frames;

        const width: i32 = clips[self.clip].width;
        const value = self.next(clips) * share;
        var summed: i32 = 0;
        for (out[frame..][0..channels], self.gain) |*side, side_gain| {
            const own: i32 = @intFromFloat(@round(value * side_gain));
            side.* += own;
            summed += own;
        }
        sent[frame / channels] += (summed >> 1) * width >> 8;
    }
}

fn begin(self: *Held, clips: []const adpcm.Clip, clip: u16) void {
    self.clip = clip;
    self.at = 0;
    if (clip == none) return;
    self.stream = .init(clips[clip]);
    self.first = self.stream.pair(clips[clip].data, 0)[0];
}

// the sample here, and on by `speed`; past the end the loop goes round
fn next(self: *Held, clips: []const adpcm.Clip) f32 {
    const whole: u32 = @intFromFloat(self.at);
    var two = self.stream.pair(clips[self.clip].data, whole);
    const looping = self.clip == self.running.loop;
    if (looping and whole + 1 == self.stream.len) two[1] = self.first;
    const from: f32 = @floatFromInt(two[0]);
    const to: f32 = @floatFromInt(two[1]);
    const value = from + (to - from) * (self.at - @as(f32, @floatFromInt(whole)));

    self.at += self.speed / speed_unit;
    const len: f32 = @floatFromInt(self.stream.len);
    if (self.at >= len) {
        const over = self.at - len;
        self.begin(clips, self.running.loop);
        self.at = over;
    }
    return value;
}

// where the narrow clips of the tests send nothing
var no_width: [4096]i32 = @splat(0);

const Pair = struct {
    head: [500]i16 = @splat(8192),
    loop: [160]i16 = @splat(4096),
    data: [2][adpcm.bytes_of(500)]u8 = undefined,

    fn clips(self: *Pair) [2]adpcm.Clip {
        const loop_bytes = self.data[1][0..adpcm.bytes_of(self.loop.len)];
        adpcm.encode(&self.head, &self.data[0]);
        adpcm.encode(&self.loop, loop_bytes);
        return .{ .init(&self.data[0], self.head.len), .init(loop_bytes, self.loop.len) };
    }
};

const both: Want = .{ .head = 0, .loop = 1, .gain = full };

test "held: the head once, then the loop on and on, no gap between its rounds" {
    var pair: Pair = .{};
    const clips = pair.clips();
    var held: Held = .{ .want = both };
    var out: [3000 * channels]i32 = @splat(0);
    held.add(&clips, &out, &no_width);
    try std.testing.expectEqual(8192, out[100 * channels]);
    for (520..3000) |frame| try std.testing.expectEqual(4096, out[frame * channels]);
}

test "held: a cut is silent within 3 ms and never jumps, a new take starts the head again" {
    var pair: Pair = .{};
    const clips = pair.clips();
    var held: Held = .{ .want = both };
    var out: [1000 * channels]i32 = @splat(0);
    held.add(&clips, &out, &no_width);

    held.want.take = 1;
    @memset(&out, 0);
    held.add(&clips, &out, &no_width);
    try std.testing.expectEqual(8192, out[(cut_frames + 50) * channels]);

    held.want = .{};
    @memset(&out, 0);
    held.add(&clips, &out, &no_width);
    for (0..cut_frames) |frame| {
        const step = out[frame * channels] - out[(frame + 1) * channels];
        try std.testing.expect(step >= 0 and step <= 8192 / cut_frames + 1);
    }
    for (out[(cut_frames + 1) * channels ..]) |side| try std.testing.expectEqual(0, side);
}

test "held: gain, side and speed glide while it runs, however the frames are cut into pieces" {
    var ramp: [320]i16 = undefined;
    for (&ramp, 0..) |*sample, i| {
        sample.* = @intFromFloat(9000 * @sin(std.math.tau * @as(f32, @floatFromInt(i)) / 80));
    }
    var data: [adpcm.bytes_of(ramp.len)]u8 = undefined;
    adpcm.encode(&ramp, &data);
    const clips = [_]adpcm.Clip{.init(&data, ramp.len)};
    const start: Want = .{ .loop = 0, .gain = 100 };
    const bent: Want = .{ .loop = 0, .gain = full, .pan = -panning.side, .pitch = 127 };

    var whole: [2000 * channels]i32 = @splat(0);
    var pieces: [2000 * channels]i32 = @splat(0);
    var a: Held = .{ .want = start };
    var b: Held = .{ .want = start };
    a.add(&clips, whole[0 .. 1000 * channels], &no_width);
    a.want = bent;
    a.add(&clips, whole[1000 * channels ..], &no_width);
    b.add(&clips, pieces[0 .. 1000 * channels], &no_width);
    b.want = bent;
    var from: usize = 1000 * channels;
    while (from < pieces.len) : (from += 50 * channels) {
        b.add(&clips, pieces[from..][0 .. 50 * channels], &no_width);
    }
    try std.testing.expectEqualSlices(i32, &whole, &pieces);

    var loudest: u32 = 0;
    for (0..1999) |frame| {
        const step = whole[(frame + 1) * channels] - whole[frame * channels];
        // the sine's own steepest step at one and a half speed is 1060
        try std.testing.expect(@abs(step) < 1200);
        if (frame > 1500) loudest = @max(loudest, @abs(whole[frame * channels]));
    }
    try std.testing.expect(loudest > 8000);
    for (1900..2000) |frame| try std.testing.expect(@abs(whole[frame * channels + 1]) <= 2);
}
