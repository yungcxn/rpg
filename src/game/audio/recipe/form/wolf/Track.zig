//! one sound of a weapon of his put together: parts laid over each other, each in its own loudness

const Track = @This();

gpa: Gpa,
out: Samples,

const std = @import("std");
const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");

pub const Gpa = std.mem.Allocator;
pub const Samples = signal.Samples;
pub const Error = layered.Made.Error;
/// what the parts of all his weapons are balanced against
const full = 0.95;

pub fn init(gpa: Gpa, seconds: f32) !Track {
    return .{ .gpa = gpa, .out = try signal.silence(gpa, seconds) };
}

/// wood, bone, hide, stone: `share` 0 to 1, `semitones` -12 to 7
pub fn play(self: Track, part: Samples, at: f32, share: f32, semitones: f32) !void {
    try self.lay(try finish(self.gpa, part), at, share, semitones);
}

/// a voice, or air: as it is, only its peaks a little rounded, `play` makes hiss of it
pub fn speak(self: Track, part: Samples, at: f32, share: f32, semitones: f32) !void {
    const round = 1.3;
    const peak = peak_of(part);
    const out = try self.gpa.dupe(f32, part);
    for (out) |*sample| sample.* = bent(sample.* / peak, round) * @min(peak, 1);
    try self.lay(out, at, share, semitones);
}

fn lay(self: Track, part: Samples, at: f32, share: f32, semitones: f32) !void {
    const pitched = if (semitones == 0) part else try signal.pitched(self.gpa, part, semitones);
    const from = signal.samples_in(at);
    if (from >= self.out.len) return;
    const room = self.out[from..];
    for (pitched[0..@min(pitched.len, room.len)], room[0..@min(pitched.len, room.len)]) |in, *to| {
        to.* += std.math.clamp(in, -1, 1) * share;
    }
}

/// what was laid down, its peaks bent where parts pile up over full
pub fn done(self: Track) Samples {
    const knee = 0.8;
    for (self.out) |*sample| {
        const loud = @abs(sample.*);
        if (loud <= knee) continue;
        const over = std.math.tanh((loud - knee) / (full - knee));
        sample.* = std.math.sign(sample.*) * (knee + (full - knee) * over);
    }
    return self.out;
}

// less under 190 hz (a small speaker), what lies over 0.9 and 2.4 khz once more, and the tail
// lifted: the loudness to the power of 0.7, its front seen from behind too, else it clicks
fn finish(gpa: Gpa, part: []const f32) !Samples {
    const out = try gpa.dupe(f32, part);
    var under: signal.Filter = .{};
    var middle: signal.Filter = .{};
    var bright: signal.Filter = .{};
    for (out) |*sample| {
        const was = sample.*;
        sample.* = was - 0.45 * under.next(was, 190, 0.7).low +
            0.9 * middle.next(was, 900, 0.7).high + 2.2 * bright.next(was, 2400, 0.7).high;
    }
    try lift(gpa, out);
    const before = peak_of(part);
    const peak = peak_of(out);
    // dry cracks are as loud as they look, not only as high
    const round = 2.4;
    for (out) |*sample| sample.* = bent(sample.* / peak, round) * before;
    return out;
}

fn lift(gpa: Gpa, out: Samples) !void {
    const quietest = 0.02;
    const envelope = try gpa.alloc(f32, out.len);
    const fall = 1 - 1.0 / (0.02 * @as(f32, signal.rate));
    var held: f32 = 0;
    for (out, envelope) |sample, *level| {
        held = @max(@abs(sample), held * fall);
        level.* = held;
    }
    const rise = 1 - 1.0 / (0.003 * @as(f32, signal.rate));
    held = 0;
    var top: f32 = 1e-6;
    var back = out.len;
    while (back > 0) {
        back -= 1;
        held = @max(envelope[back], held * rise);
        envelope[back] = held;
        top = @max(top, held);
    }
    for (out, envelope) |*sample, level| {
        sample.* *= std.math.pow(f32, @max(level / top, quietest), -0.3);
    }
}

fn bent(value: f32, round: f32) f32 {
    return std.math.tanh(round * value) / std.math.tanh(round);
}

fn peak_of(samples: []const f32) f32 {
    var peak: f32 = 1e-6;
    for (samples) |sample| peak = @max(peak, @abs(sample));
    return peak;
}
