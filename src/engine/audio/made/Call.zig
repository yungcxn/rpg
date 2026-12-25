//! a beast that calls: a clear pitch line first, breath far under it

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");

const Call = @This();

seconds: f32,
hz: Throat.Curve,
// metres from the folds to the lips
length: f32,
seed: usize,
// 0 a clean call, 1 a torn one: folds beating unevenly, a little of the octave under it, breath
rough: f32 = 0.3,
// the mouth: 0.1 shut teeth, 1 torn open
open: f32 = 0.9,
// seconds until it is there
start: f32 = 0.012,
// hz over which nothing is heard: a far one is dull
dull: f32 = 5500,

/// no flutter in it: a loudness that shakes is heard as a motor
pub fn render(self: Call, gpa: std.mem.Allocator) !signal.Samples {
    const long = self.seconds;
    const rough = self.rough;
    const voice: Throat = .{
        .seconds = long,
        .length = self.length,
        .seed = @truncate(self.seed *% 13 +% 7),
        .hz = self.hz,
        .vol = &.{ .{ 0, 0 }, .{ self.start, 1 }, .{ long * 0.55, 0.8 }, .{ long, 0 } },
        .press = &.{.{ 0, 0.45 + 0.4 * rough }},
        .open = &.{
            .{ 0, self.open * 0.5 },
            .{ long * 0.2, self.open },
            .{ long, self.open * 0.35 },
        },
        .hump = &.{ .{ 0, 0.3 }, .{ long * 0.5, 0.5 }, .{ long, 0.35 } },
        .tight = &.{.{ 0, 0.4 }},
        .breath = &.{.{ 0, 0.02 + 0.07 * rough }},
        .jet = &.{ .{ 0, 0.03 * rough }, .{ long * 0.2, 0 } },
        .wild = &.{ .{ 0, 0.2 * rough }, .{ long * 0.3, 0.05 * rough }, .{ long, 0.25 * rough } },
        .sub = &.{ .{ 0, 0.35 * rough }, .{ long * 0.3, 0.08 * rough }, .{ long, 0.4 * rough } },
        .chest = 0.4,
        .drive = 0.3 * rough,
        .bright = 3600,
    };
    const out = try voice.render(gpa);
    matter.muffle(out, &.{.{ 0, self.dull }});
    signal.level(out, 0.9);
    return out;
}

test "a call beats at its line's hz, a dull one has lost what lies over it" {
    const Meter = @import("engine:dev/Meter.zig");
    const t = std.testing;
    const near: Call = .{
        .seconds = 0.4,
        .hz = &.{.{ 0, 200 }},
        .length = 0.3,
        .seed = 1,
        .rough = 0,
    };
    var far = near;
    far.dull = 300;
    var tones: [2][2]f64 = undefined;
    for ([_]Call{ near, far }, &tones) |call, *tone| {
        const out = try call.render(t.allocator);
        defer t.allocator.free(out);
        try t.expectEqual(signal.samples_in(0.4), out.len);
        var pcm: [signal.samples_in(0.4)]i16 = undefined;
        for (&pcm, out) |*sample, value| sample.* = @intFromFloat(value * 32767);
        const beside = Meter.tone_power(&pcm, 300, signal.rate);
        tone.* = .{
            Meter.tone_power(&pcm, 200, signal.rate) + Meter.tone_power(&pcm, 400, signal.rate),
            Meter.tone_power(&pcm, 1200, signal.rate) + Meter.tone_power(&pcm, 1400, signal.rate),
        };
        try t.expect(tone[0] > 20 * beside);
    }
    try t.expect(tones[1][1] / tones[1][0] * 20 < tones[0][1] / tones[0][0]);
}
