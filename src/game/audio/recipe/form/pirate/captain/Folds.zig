//! the folds in a shouting man's throat: air let through beat by beat, no beat like the last

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");

const Folds = @This();

/// the throat is walked at twice the rate: a man of 15 cm and one of 15.5 are two men
pub const rate = signal.rate * 2;

rng: Rng,
phase: f32 = 0,
period: f32 = 1,
loud: f32 = 1,
second: bool = false,
chaos: f32 = 0.37,
// a raw voice breaks into its octave for a while and comes back
broken: f32 = 0,
before: f32 = 0,

pub const Beat = struct { flow: f32, push: f32 };

/// `effort` 0 he mutters, 1 he gives all he has; `rasp` 0 a clear voice, 1 a throat raw from rum
/// and salt
pub fn next(self: *Folds, hz: f32, effort: f32, rasp: f32) Beat {
    // the share of a beat they stand open, and that in which they still open
    const opened = 0.74 - 0.26 * effort;
    const top = opened * (0.66 + 0.2 * effort);
    self.phase += hz / rate / self.period;
    if (self.phase >= 1) self.shut(rasp);
    const opens = 0.5 - 0.5 * @cos(std.math.pi * self.phase / top);
    const closes = @cos(std.math.pi / 2.0 * (self.phase - top) / (opened - top));
    const parted = if (self.phase < top) opens else closes;
    const flow = if (self.phase < opened) self.loud * parted else 0;
    const push = (flow - self.before) * rate / hz * 0.1;
    self.before = flow;
    return .{ .flow = flow, .push = push };
}

// a beat is over: how long and how loud the next one is
fn shut(self: *Folds, rasp: f32) void {
    self.phase -= 1;
    self.second = !self.second;
    self.chaos = 3.94 * self.chaos * (1 - self.chaos);
    if (signal.chance(&self.rng) < 0.05) {
        self.broken = if (signal.chance(&self.rng) < rasp * 0.75) rasp else 0.15 * rasp;
    }
    const astray = (self.chaos - 0.5) * (0.03 + 0.42 * rasp * (0.35 + self.broken));
    const late = (if (self.second) self.broken else -self.broken) * 0.07;
    self.period = @max(0.5, 1 + astray + late);
    const shaken = 0.75 * rasp * signal.chance(&self.rng);
    self.loud = 1 - @min(0.85, shaken + (if (self.second) 0.55 * self.broken else 0));
}

test "they let air through in beats of the hz asked for, a raw throat's beats go astray" {
    const t = std.testing;
    for ([_]f32{ 0, 1 }) |rasp| {
        var folds: Folds = .{ .rng = .init(5) };
        var beats: usize = 0;
        var loudest: f32 = 0;
        var was: f32 = 0;
        for (0..rate) |_| {
            const flow = folds.next(200, 1, rasp).flow;
            beats += @intFromBool(was > 0 and flow == 0);
            loudest = @max(loudest, flow);
            was = flow;
        }
        try t.expect(loudest > 0.9 and loudest <= 1);
        try t.expect(beats > 170 and beats < 230);
    }
}
