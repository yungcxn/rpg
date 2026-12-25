//! a beast's voice from its body: folds beating unevenly in a tube, a tongue, a mouth that opens

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");

const Throat = @This();

/// second and value; between two the value runs eased, outside it holds
pub const Curve = []const [2]f32;

seconds: f32,
// metres from the folds to the lips: 0.17 a man, 0.4 a lion, 0.6 a giant
length: f32,
seed: u32 = 1,
hz: Curve,
vol: Curve,
// how hard the folds slam shut: 0 a sigh, 1 a bark
press: Curve = &.{.{ 0, 0.6 }},
// the mouth: 0 shut, 1 torn open
open: Curve = &.{.{ 0, 0.5 }},
// where the tongue narrows the tube, 0 the folds, 1 the lips, and how much
hump: Curve = &.{.{ 0, 0.5 }},
tight: Curve = &.{.{ 0, 0.4 }},
// air that only rushes: at the folds, and at the narrow place
breath: Curve = &.{.{ 0, 0.1 }},
jet: Curve = &.{.{ 0, 0 }},
// every second beat weaker and later: the octave under it
sub: Curve = &.{.{ 0, 0 }},
// beats that go astray
wild: Curve = &.{.{ 0, 0.05 }},
// slack flesh that shakes the loudness
flutter_hz: Curve = &.{.{ 0, 30 }},
flutter: Curve = &.{.{ 0, 0 }},
// what comes through the ribs
chest: f32 = 0.3,
drive: f32 = 0,
// hz above which nothing leaves the mouth: a tiger 3000, a lion 1200
bright: f32 = 2600,

const speed_of_sound = 350.0;
const most_sections = 128;
const flesh_loss = 0.996;
const shape_every = 32;

pub fn at(curve: Curve, now: f32) f32 {
    if (now <= curve[0][0]) return curve[0][1];
    for (curve[1..], curve[0 .. curve.len - 1]) |to, from| {
        if (now > to[0]) continue;
        const share = (now - from[0]) / @max(to[0] - from[0], 1e-6);
        return from[1] + (to[1] - from[1]) * share * share * (3 - 2 * share);
    }
    return curve[curve.len - 1][1];
}

const Folds = struct {
    rng: Rng,
    phase: f32 = 0,
    second: bool = false,
    period: f32 = 1,
    loud: f32 = 1,
    chaos: f32 = 0.37,
    before: f32 = 0,

    const Beat = struct { flow: f32, push: f32 };

    fn next(self: *Folds, hz: f32, press: f32, sub: f32, wild: f32) Beat {
        self.phase += hz / signal.rate / self.period;
        if (self.phase >= 1) {
            self.phase -= 1;
            self.second = !self.second;
            // the logistic map near its full chaos: no two beats alike, yet no plain dice
            self.chaos = 3.94 * self.chaos * (1 - self.chaos);
            const astray = (self.chaos - 0.5) * wild + (signal.chance(&self.rng) - 0.5) * 0.02;
            const late: f32 = if (self.second) sub else -sub;
            self.period = @max(0.4, 1 + astray * 1.3 + late * 0.16);
            const left_out = signal.chance(&self.rng) < wild * 0.35;
            const weaker = (if (self.second) sub * 0.75 else 0) + @abs(astray) * 0.9;
            self.loud = if (left_out) 0.12 else @max(0.05, 1 - weaker);
        }
        const opened = 0.72 - 0.34 * press;
        const top = opened * (0.62 + 0.24 * press);
        const opens = 0.5 - 0.5 * @cos(std.math.pi * self.phase / top);
        const closes = @cos(std.math.pi / 2.0 * (self.phase - top) / (opened - top));
        const parted = if (self.phase < top) opens else closes;
        const flow = if (self.phase < opened) self.loud * parted else 0;
        const push = (flow - self.before) * signal.rate / hz * 0.16;
        self.before = flow;
        return .{ .flow = flow, .push = push };
    }
};

pub fn shape(areas: []f32, open: f32, hump: f32, tight: f32) void {
    const last: f32 = @floatFromInt(areas.len - 1);
    for (areas, 0..) |*area, i| {
        const x = @as(f32, @floatFromInt(i)) / last;
        const off = (x - hump) / 0.13;
        const tongue = 1 - tight * 0.985 * @exp(-off * off);
        const neck: f32 = if (x < 0.1) 0.3 else 1;
        const lips = std.math.clamp((x - 0.8) / 0.2, 0, 1);
        const wide = neck + (0.02 + 2.4 * open - neck) * lips;
        area.* = @max(wide * tongue, 0.004);
    }
}

pub fn render(self: Throat, gpa: std.mem.Allocator) !signal.Samples {
    const out = try signal.silence(gpa, self.seconds);
    const count = @min(signal.samples_in(self.length / speed_of_sound), most_sections);
    var right: [most_sections]f32 = @splat(0);
    var left: [most_sections]f32 = @splat(0);
    var areas: [most_sections]f32 = undefined;
    var aims: [most_sections]f32 = undefined;
    var folds: Folds = .{ .rng = .init(self.seed *% 7919 +% 13) };
    var rng: Rng = .init(self.seed *% 104729 +% 5);
    var airy: signal.Filter = .{};
    var ribs: signal.Filter = .{};
    var hide: signal.Filter = .{};
    var lips_dull: f32 = 0;
    var spoken: f32 = 0;
    var shaking: f32 = 0;
    shape(areas[0..count], at(self.open, 0), at(self.hump, 0), at(self.tight, 0));

    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (i % shape_every == 0) {
            shape(aims[0..count], at(self.open, now), at(self.hump, now), at(self.tight, now));
        }
        for (areas[0..count], aims[0..count]) |*area, aim| area.* += (aim - area.*) * 0.01;

        const hz = at(self.hz, now);
        const beat = folds.next(hz, at(self.press, now), at(self.sub, now), at(self.wild, now));
        const rush = airy.next(signal.white(&rng), 900, 0.6);
        const source = beat.push + (rush.band + rush.low) * at(self.breath, now) *
            (0.25 + beat.flow);

        const along = at(self.hump, now) * @as(f32, @floatFromInt(count - 2));
        const narrow: usize = @intFromFloat(along);
        const spray = signal.white(&rng) * at(self.jet, now);
        right[narrow] += spray;
        left[narrow] += spray;

        // each step a wave goes one section on; where the tube changes some of it turns back
        const back = left[0];
        const gone = right[count - 1];
        var carried = source + back * 0.78;
        for (1..count) |k| {
            const turned = (areas[k - 1] - areas[k]) / (areas[k - 1] + areas[k]) *
                (right[k - 1] + left[k]);
            const onward = right[k - 1] - turned;
            left[k - 1] = (left[k] + turned) * flesh_loss;
            right[k - 1] = carried * flesh_loss;
            carried = onward;
        }
        right[count - 1] = carried * flesh_loss;
        lips_dull += (gone - lips_dull) * 0.6;
        left[count - 1] = -0.82 * lips_dull;

        const spread = gone - 0.62 * spoken;
        spoken = gone;
        const mouth = hide.next(spread, self.bright, 0.7).low;
        const body = ribs.next(beat.push, 1.4 * hz + 60, 0.8).low;
        shaking += at(self.flutter_hz, now) / signal.rate * (0.8 + 0.4 * signal.chance(&rng));
        const shake = 1 - at(self.flutter, now) * (0.5 + 0.5 * @sin(shaking * std.math.tau));
        var value = (mouth + body * self.chest) * shake;
        if (self.drive > 0) {
            const push = 1 + self.drive;
            value = std.math.tanh(value * push) / std.math.tanh(push);
        }
        sample.* = value * at(self.vol, now);
    }
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.002, 0.012);
    return out;
}

test "a voice beats at its folds' hz, lasts as long as said and fades at both ends" {
    const Meter = @import("engine:dev/Meter.zig");
    const t = std.testing;
    const voice: Throat = .{
        .seconds = 0.4,
        .length = 0.4,
        .hz = &.{.{ 0, 100 }},
        .vol = &.{.{ 0, 1 }},
        .wild = &.{.{ 0, 0 }},
        .breath = &.{.{ 0, 0 }},
    };
    const out = try voice.render(t.allocator);
    defer t.allocator.free(out);
    try t.expectEqual(signal.samples_in(0.4), out.len);
    try t.expectEqual(0, out[0]);
    try t.expectEqual(0, out[out.len - 1]);
    var pcm: [signal.samples_in(0.4)]i16 = undefined;
    for (&pcm, out) |*sample, value| sample.* = @intFromFloat(value * 32767);
    const beat = Meter.tone_power(&pcm, 100, signal.rate) +
        Meter.tone_power(&pcm, 200, signal.rate);
    try t.expect(beat > 20 * Meter.tone_power(&pcm, 150, signal.rate));
}
