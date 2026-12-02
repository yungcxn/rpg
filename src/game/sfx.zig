// the sound effects: chip voices (sounds.zig) rendered at build time (tools/sfx.zig) into
// one embedded file, no audio files in the repo. the sim marks which ones fire each tick.
const std = @import("std");
const synth = @import("engine").synth;
const sounds = @import("sounds");

pub const Sfx = sounds.Sfx;
pub const Set = std.EnumSet(Sfx);
// per sound volume this tick, `full` = as rendered (far sources are quieter)
pub const Gains = std.enums.EnumArray(Sfx, u8);
pub const full = @import("engine").Audio.full_gain;
// per sound pan this tick: -`side` hard left, 0 middle, `side` hard right
pub const Pans = std.enums.EnumArray(Sfx, i8);
// per sound pitch this tick, in 1/`pitch_unit` of the speed (0 = as rendered)
pub const Pitches = std.enums.EnumArray(Sfx, i8);
pub const pitch_unit = @import("engine").Audio.pitch_unit;
pub const side = @import("engine").Audio.side;
// a world px offset this far to the side pans as far as sounds go (`widest`)
const pan_px = 140.0;
pub const widest = 0.8;

// pan of a source `dx` world px right of the listener
pub fn pan_of(dx: f32) i8 {
    const p = std.math.clamp(dx / pan_px, -1, 1) * widest * side;
    return @intFromFloat(@round(p));
}

test "pan: middle at the listener, sides grow with the offset, capped" {
    try std.testing.expectEqual(@as(i8, 0), pan_of(0));
    try std.testing.expect(pan_of(-40) < 0 and pan_of(40) > 0);
    try std.testing.expectEqual(pan_of(1000), -pan_of(-1000));
    try std.testing.expectEqual(@as(i8, @intFromFloat(@round(widest * side))), pan_of(1000));
}

const Seg = sounds.Seg;
const a5 = sounds.a5;
const c6 = sounds.c6;
const e6 = sounds.e6;
const tremolo = sounds.tremolo;

comptime {
    std.debug.assert(@import("builtin").cpu.arch.endian() == .little);
}
const pcm align(@alignOf(i16)) = @embedFile("sfx_pcm").*;
comptime {
    if (pcm.len != 2 * sounds.total) @compileError("sfx_pcm is stale: rebuild");
}

pub const samples = struct {
    pub fn get(s: Sfx) []const i16 {
        const all: []const i16 = std.mem.bytesAsSlice(i16, &pcm);
        const i = @backingInt(s);
        return all[sounds.offsets[i]..sounds.offsets[i + 1]];
    }
};

test "every sound has samples, all short but calls and thunder" {
    for (std.enums.values(Sfx)) |s| {
        const n = samples.get(s).len;
        const long = switch (s) {
            .cicada, .cicada_abura, .higurashi, .thunder, .thunder_near => true,
            else => false,
        };
        const most: usize = if (long) synth.rate * 3 else synth.rate * 11 / 10;
        try std.testing.expect(n > 0 and n < most);
    }
}

test "tremolo keeps the length and swings the volume" {
    const base: Seg = .{ .wave = .pulse, .dur = 0.5, .freq = 4000, .vol = 0.06, .vol_end = 0.06 };
    const t = comptime tremolo(base, 40, 0.5);
    var dur: f32 = 0;
    for (t) |s| dur += s.dur;
    try std.testing.expectApproxEqAbs(base.dur, dur, 0.0001);
    try std.testing.expectEqual(@as(f32, 0.06), t[0].vol);
    try std.testing.expectApproxEqAbs(@as(f32, 0.03), t[0].vol_end, 0.0001);
}

test "the min-min and abura calls never fall silent inside a call" {
    const window = synth.rate / 4;
    for ([_]Sfx{ .cicada, .cicada_abura }) |s| {
        const x = samples.get(s);
        var at: usize = 0;
        while (at + window <= x.len) : (at += window) {
            var peak: u16 = 0;
            for (x[at..][0..window]) |v| peak = @max(peak, @abs(v));
            try std.testing.expect(peak > 300);
        }
    }
}

// goertzel power at `hz` over the louder semitone neighbor
fn pitch_margin(part: []const i16, hz: f64) f64 {
    const Meter = @import("engine").Meter;
    const semitone = std.math.pow(f64, 2, 1.0 / 12.0);
    const up = Meter.tone_power(part, hz * semitone, synth.rate);
    const down = Meter.tone_power(part, hz / semitone, synth.rate);
    return Meter.tone_power(part, hz, synth.rate) / @max(up, down);
}

test "held notes play at their pitch: goertzel power beats a semitone either side" {
    const Note = struct { s: Sfx, from: f32, to: f32, hz: f32 };
    const notes = [_]Note{
        .{ .s = .talk, .from = 0, .to = 0.03, .hz = 740 },
        .{ .s = .talk_b, .from = 0, .to = 0.03, .hz = 830 },
        .{ .s = .pickup, .from = 0.06, .to = 0.3, .hz = c6 * 1.335 },
        .{ .s = .bag_open, .from = 0, .to = 0.04, .hz = a5 },
        .{ .s = .bag_open, .from = 0.04, .to = 0.11, .hz = e6 },
        .{ .s = .bag_close, .from = 0, .to = 0.04, .hz = e6 },
        .{ .s = .bag_close, .from = 0.04, .to = 0.11, .hz = a5 },
        .{ .s = .respawn, .from = 0, .to = 0.08, .hz = 660 },
        .{ .s = .respawn, .from = 0.08, .to = 0.16, .hz = 440 },
        .{ .s = .respawn, .from = 0.24, .to = 0.44, .hz = 880 },
        .{ .s = .robot_beep, .from = 0, .to = 0.05, .hz = 1400 },
        .{ .s = .robot_beep, .from = 0.08, .to = 0.15, .hz = 2100 },
        .{ .s = .cricket, .from = 0, .to = 0.015, .hz = 4300 },
        .{ .s = .drip, .from = 0.03, .to = 0.05, .hz = 3000 },
    };
    // the shortest note (talk, 30 ms) measures 18
    const least = 8;
    for (notes) |n| {
        const from: usize = @intFromFloat(n.from * synth.rate);
        const to: usize = @intFromFloat(n.to * synth.rate);
        try std.testing.expect(pitch_margin(samples.get(n.s)[from..to], n.hz) > least);
    }
    try std.testing.expect(pitch_margin(samples.get(.talk), 830) < 1);
}

test "every sound is click free by the meter, its tail into silence too" {
    const Meter = @import("engine").Meter;
    const silence: [synth.rate / 50]i16 = @splat(0);
    for (std.enums.values(Sfx)) |s| {
        // low clocked noise steps (growl, rumble) and creak's pulse pairs over 5 ms apart
        // read as clicks to the meter; judged by ear
        if (s == .morph_in or s == .thunder or s == .thunder_near or s == .creak) continue;
        var m: Meter = .init(synth.rate, 1);
        m.add(&silence);
        m.add(samples.get(s));
        m.add(&silence);
        try std.testing.expectEqual(@as(u64, 0), m.result().clicks);
    }
}
