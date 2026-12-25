//! a throat that really tears: two folds of unlike tension push each other, false folds over them

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");

const Gorge = @This();
const Curve = Throat.Curve;

seconds: f32,
// metres from the folds to the lips
length: f32,
seed: usize = 1,
hz: Curve,
vol: Curve,
// how hard the lungs push: 1 speaks, 3 screams
lungs: Curve = &.{.{ 0, 1.6 }},
// how tense the second fold is beside the first: 1 a clean voice, 0.55 the octave under, 0.4 chaos
even: Curve = &.{.{ 0, 0.55 }},
open: Curve = &.{.{ 0, 0.8 }},
hump: Curve = &.{.{ 0, 0.5 }},
tight: Curve = &.{.{ 0, 0.4 }},
breath: Curve = &.{.{ 0, 0.05 }},
// how much the tension jumps about, 60 to 150 times a second: 0.3 has no line left
wild: Curve = &.{.{ 0, 0.05 }},
// the false folds: slaps a second, and how far they shut
slap_hz: Curve = &.{.{ 0, 70 }},
slap: Curve = &.{.{ 0, 0 }},
// blood in it: bubbles that stop the air for a moment
wet: Curve = &.{.{ 0, 0 }},
// what comes through the ribs, under the voice
chest: f32 = 0.12,
drive: f32 = 0.5,
bright: f32 = 3000,

const speed_of_sound = 350.0;
const most_sections = 160;
const shape_every = 32;
const flesh_loss = 0.996;
// each centimetre of wet flesh swallows some of what is high
const flesh_soft = 0.955;

// two masses a fold, as steinecke and herzel 1995 (cm, g, ms): octaves under it, two pitches at
// once and chaos come of themselves
const Folds = struct {
    sides: [2]Fold = .{ .{ .x = .{ 0.02, 0.018 } }, .{ .x = .{ 0.013, 0.01 } } },

    const Fold = struct { x: [2]f32, v: [2]f32 = .{ 0, 0 } };

    const own_hz = 127.0;
    const rest_area = 0.05;
    const long = 1.4;
    const thick = 0.25;
    const spring = [2]f32{ 0.08, 0.008 };
    const mass = [2]f32{ 0.125, 0.025 };
    const joined = 0.025;
    const loss = 0.02;
    const rho = 0.00113;
    const speech_push = 0.008;

    fn step(self: *Folds, dt: f32, push: f32, even: f32) f32 {
        var area: [2]f32 = undefined;
        for (&area, 0..) |*one, k| {
            one.* = rest_area + long * (self.sides[0].x[k] + self.sides[1].x[k]);
        }
        const narrow = @min(area[0], area[1]);
        const shut = area[0] <= 0 or narrow <= 0;
        const under: f32 = if (shut) 1 else 1 - (narrow / area[0]) * (narrow / area[0]);
        const lifted = push * under;
        for (&self.sides, [2]f32{ 1, even }) |*side, tense| {
            for (0..2) |k| {
                const held = -loss * side.v[k] - tense * spring[k] * side.x[k] -
                    tense * joined * (side.x[k] - side.x[1 - k]);
                const hit: f32 = if (area[k] < 0)
                    -tense * 3 * spring[k] * area[k] / (2 * long)
                else
                    0;
                const lift: f32 = if (k == 0) long * thick * lifted else 0;
                side.v[k] += dt * tense * (held + hit + lift) / mass[k];
            }
            for (&side.x, side.v) |*x, v| x.* = std.math.clamp(x.* + dt * v, -1, 1);
        }
        return if (narrow <= 0) 0 else narrow * @sqrt(2 * push / rho);
    }
};

// the neck widens slowly: with a step in it the first piece of the tube whistles by itself
fn shape(areas: []f32, open: f32, hump: f32, tight: f32) void {
    Throat.shape(areas, open, hump, tight);
    const last: f32 = @floatFromInt(areas.len - 1);
    for (areas, 0..) |*area, i| {
        const x = @as(f32, @floatFromInt(i)) / last;
        const share = @min(1, x / 0.24);
        const wide = 0.3 + 0.7 * share * share * (3 - 2 * share);
        area.* *= if (x < 0.1) wide / 0.3 else wide;
    }
}

pub fn render(self: Gorge, gpa: std.mem.Allocator) !signal.Samples {
    const at = Throat.at;
    const out = try signal.silence(gpa, self.seconds);
    const count = @min(signal.samples_in(self.length / speed_of_sound), most_sections);
    var right: [most_sections]f32 = @splat(0);
    var left: [most_sections]f32 = @splat(0);
    var areas: [most_sections]f32 = undefined;
    var aims: [most_sections]f32 = undefined;
    var rng: Rng = .init(@as(u32, @truncate(self.seed)) *% 104729 +% 5);
    var folds: Folds = .{};
    folds.sides[1].x[0] += 0.01 * signal.chance(&rng);
    var airy: signal.Filter = .{};
    var ribs: signal.Filter = .{};
    var hide: signal.Filter = .{};
    var restless: [2]signal.Filter = @splat(.{});
    var before: f32 = 0;
    var lips_dull: f32 = 0;
    var back_dull: f32 = 0;
    var spoken: f32 = 0;
    var slapping: f32 = 0;
    var slapped: f32 = 1;
    var slap_long: f32 = 1;
    var gate: f32 = 1;
    var bubble: f32 = 0;
    var wander: f32 = 0;
    var soft: f32 = 0;
    shape(areas[0..count], at(self.open, 0), at(self.hump, 0), at(self.tight, 0));

    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (i % shape_every == 0) {
            shape(aims[0..count], at(self.open, now), at(self.hump, now), at(self.tight, now));
        }
        for (areas[0..count], aims[0..count]) |*area, aim| area.* += (aim - area.*) * 0.01;

        const hz = at(self.hz, now);
        const wild = at(self.wild, now);
        // no muscle holds still
        wander += (signal.white(&rng) * 0.9 - wander) * 0.002;
        const jumps = 9 * wild * restless[0].next(signal.white(&rng), 90, 0.7).low;
        const speed = hz / Folds.own_hz * std.math.clamp(1 + wander + jumps, 0.35, 2.2);
        const whole = 1000.0 / @as(f32, signal.rate) * speed;
        const steps: usize = @intFromFloat(@ceil(whole / 0.03));
        // the air in the tube pushes back on them
        const pushed = at(self.lungs, now) * (1 - 0.25 * std.math.clamp(left[0], -1, 1));
        const push = Folds.speech_push * @max(pushed, 0.05);
        const slips = 4 * wild * restless[1].next(signal.white(&rng), 40, 0.7).low;
        const even = std.math.clamp(at(self.even, now) + slips, 0.3, 1.2);
        var flow: f32 = 0;
        for (0..steps) |_| flow = folds.step(whole / @as(f32, @floatFromInt(steps)), push, even);

        slapping += at(self.slap_hz, now) / signal.rate / slap_long;
        if (slapping >= 1) {
            slapping -= 1;
            slapped = 0.55 + 0.45 * signal.chance(&rng);
            slap_long = 0.8 + 0.4 * signal.chance(&rng);
        }
        const shut = at(self.slap, now) * slapped * @exp(-3.2 * slapping);
        const wet = at(self.wet, now);
        if (signal.chance(&rng) < wet * 60.0 / signal.rate) bubble = 1;
        bubble *= 0.9975;
        const stopped = @min(1, 1.6 * bubble * @min(1, wet));
        gate += (@max(0, (1 - shut) * (1 - stopped)) - gate) * 0.12;
        soft += (flow * gate - soft) * 0.45;
        flow = soft;

        const jerk = (flow - before) * signal.rate / hz * 0.16;
        before = flow;
        const rush = airy.next(signal.white(&rng), 900, 0.6);
        const source = jerk + (rush.band + rush.low) * at(self.breath, now) * (0.2 + 2 * flow);

        // flesh gives nothing high back up there, else the neck of the tube whistles
        back_dull += (left[0] - back_dull) * 0.35;
        const gone = right[count - 1];
        var carried = source + back_dull * 0.78;
        for (1..count) |k| {
            const turned = (areas[k - 1] - areas[k]) / (areas[k - 1] + areas[k]) *
                (right[k - 1] + left[k]);
            const onward = right[k - 1] - turned;
            left[k - 1] += ((left[k] + turned) * flesh_loss - left[k - 1]) * flesh_soft;
            right[k - 1] += (carried * flesh_loss - right[k - 1]) * flesh_soft;
            carried = onward;
        }
        right[count - 1] = carried * flesh_loss;
        lips_dull += (gone - lips_dull) * 0.45;
        left[count - 1] = -0.82 * lips_dull;

        const spread = gone - 0.62 * spoken;
        spoken = gone;
        const mouth = hide.next(spread, self.bright, 0.7).low;
        const body = ribs.next(jerk, 1.4 * hz + 60, 0.8).low;
        sample.* = (mouth + body * self.chest) * at(self.vol, now);
    }
    signal.no_offset(out);
    signal.level(out, 1);
    if (self.drive > 0) for (out) |*sample| {
        const push = 1 + 3 * self.drive;
        sample.* = std.math.tanh(sample.* * push) / std.math.tanh(push);
    };
    signal.level(out, 0.9);
    signal.ends(out, 0.002, 0.012);
    return out;
}

test "even folds sing the line's hz, one slacker than the other tears it, and both ends fade" {
    const Meter = @import("engine:dev/Meter.zig");
    const t = std.testing;
    const clean: Gorge = .{
        .seconds = 0.5,
        .length = 0.3,
        .hz = &.{.{ 0, 200 }},
        .vol = &.{.{ 0, 1 }},
        .even = &.{.{ 0, 1 }},
        .wild = &.{.{ 0, 0 }},
        .breath = &.{.{ 0, 0 }},
    };
    var torn = clean;
    torn.even = &.{.{ 0, 0.45 }};
    torn.wild = &.{.{ 0, 0.3 }};
    var on_line: [2]f64 = undefined;
    for ([_]Gorge{ clean, torn }, &on_line) |voice, *share| {
        const out = try voice.render(t.allocator);
        defer t.allocator.free(out);
        try t.expectEqual(signal.samples_in(0.5), out.len);
        try t.expectEqual(0, out[0]);
        try t.expectEqual(0, out[out.len - 1]);
        var pcm: [signal.samples_in(0.5)]i16 = undefined;
        for (&pcm, out) |*sample, value| sample.* = @intFromFloat(value * 32767);
        var strongest: f64 = 0;
        var all: f64 = 0;
        var hz: f32 = 100;
        while (hz < 900) : (hz += 5) {
            const power = Meter.tone_power(&pcm, hz, signal.rate);
            strongest = @max(strongest, power);
            all += power;
        }
        share.* = strongest / all;
    }
    try t.expect(on_line[0] > 2 * on_line[1]);
}
