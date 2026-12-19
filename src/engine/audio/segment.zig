//! comptime shapes over chip segments: tremolo, a changed copy, a gain, a rest

const std = @import("std");
const audio_synth = @import("engine:audio/synth.zig");

/// `base` cut into pieces at `hz`, every other one `depth` quieter; sweeps run on through
pub fn tremolo(
    comptime base: audio_synth.Segment,
    comptime hz: f32,
    comptime depth: f32,
) [pieces_of(base, hz)]audio_synth.Segment {
    const count = pieces_of(base, hz);
    var out: [count]audio_synth.Segment = undefined;
    const freq_last = base.freq_end orelse base.freq;
    const duty_last = base.duty_end orelse base.duty;
    for (&out, 0..) |*piece, i| {
        const start_share = @as(f32, @floatFromInt(i)) / count;
        const end_share = @as(f32, @floatFromInt(i + 1)) / count;
        const low = 1 - depth;
        const volume_scale_start: f32 = if (i % 2 == 0) 1 else low;
        const volume_scale_end: f32 = if (i % 2 == 0) low else 1;
        piece.* = base;
        piece.dur = base.dur / count;
        piece.freq = base.freq + (freq_last - base.freq) * start_share;
        piece.freq_end = base.freq + (freq_last - base.freq) * end_share;
        piece.duty = base.duty + (duty_last - base.duty) * start_share;
        piece.duty_end = base.duty + (duty_last - base.duty) * end_share;
        piece.vol = (base.vol + (base.vol_end - base.vol) * start_share) * volume_scale_start;
        piece.vol_end = (base.vol + (base.vol_end - base.vol) * end_share) * volume_scale_end;
        piece.attack = if (i == 0) base.attack else 0;
    }
    return out;
}

/// `base` struck and left to ring: its volume falls by a constant share each piece (a bell's or
/// a chime's decay, not a straight line) from `vol` to `ring_floor` of it, then out; a beat of
/// `beat_hz` swings every other piece `depth` quieter (0: no beat, `ring_pieces` pieces)
pub fn ring(
    comptime base: audio_synth.Segment,
    comptime beat_hz: f32,
    comptime depth: f32,
) [ring_count(base, beat_hz)]audio_synth.Segment {
    const count = ring_count(base, beat_hz);
    var out: [count]audio_synth.Segment = undefined;
    const freq_last = base.freq_end orelse base.freq;
    for (&out, 0..) |*piece, i| {
        const start_share = @as(f32, @floatFromInt(i)) / count;
        const end_share = @as(f32, @floatFromInt(i + 1)) / count;
        const beat_low: f32 = if (beat_hz > 0) 1 - depth else 1;
        const scale_start: f32 = if (i % 2 == 0) 1 else beat_low;
        const scale_end: f32 = if (i % 2 == 0) beat_low else 1;
        const last = i + 1 == count;
        piece.* = base;
        piece.dur = base.dur / count;
        piece.freq = base.freq + (freq_last - base.freq) * start_share;
        piece.freq_end = base.freq + (freq_last - base.freq) * end_share;
        piece.vol = base.vol * @exp(@log(ring_floor) * start_share) * scale_start;
        piece.vol_end = if (last) 0 else base.vol * @exp(@log(ring_floor) * end_share) *
            scale_end;
        piece.attack = if (i == 0) base.attack else 0;
    }
    return out;
}

const ring_floor = 0.04;
const ring_pieces = 10;

fn ring_count(comptime base: audio_synth.Segment, comptime beat_hz: f32) usize {
    return if (beat_hz > 0) @max(2, pieces_in(base.dur, beat_hz)) else ring_pieces;
}

pub fn pieces_of(comptime base: audio_synth.Segment, comptime hz: f32) usize {
    return pieces_in(base.dur, hz);
}

fn pieces_in(comptime dur: f32, comptime hz: f32) usize {
    return @max(1, @as(usize, @intFromFloat(@round(dur * hz * 2))));
}

pub fn with(comptime base: audio_synth.Segment, comptime changes: anytype) audio_synth.Segment {
    var out = base;
    for (std.meta.fieldNames(@TypeOf(changes))) |name| @field(out, name) = @field(changes, name);
    return out;
}

pub fn at_gain(comptime segments: anytype, comptime gain: f32) [segments.len]audio_synth.Segment {
    var out = segments;
    for (&out) |*each| {
        each.vol *= gain;
        each.vol_end *= gain;
    }
    return out;
}

/// silence for `dur` seconds
pub fn rest(comptime dur: f32) audio_synth.Segment {
    return .{ .wave = .noise, .dur = dur, .freq = 3000, .vol = 0 };
}

test "tremolo keeps the length and swings the volume" {
    const base: audio_synth.Segment = .{
        .wave = .pulse,
        .dur = 0.5,
        .freq = 4000,
        .vol = 0.06,
        .vol_end = 0.06,
    };
    const pieces = comptime tremolo(base, 40, 0.5);
    var dur: f32 = 0;
    for (pieces) |piece| dur += piece.dur;
    try std.testing.expectApproxEqAbs(base.dur, dur, 0.0001);
    try std.testing.expectEqual(@as(f32, 0.06), pieces[0].vol);
    try std.testing.expectApproxEqAbs(@as(f32, 0.03), pieces[0].vol_end, 0.0001);
}

test "tremolo carries a duty sweep through its pieces, no restart at a seam" {
    const base: audio_synth.Segment = .{
        .wave = .pulse,
        .dur = 0.5,
        .freq = 100,
        .duty = 0.5,
        .duty_end = 0.25,
        .vol = 0.1,
        .vol_end = 0.1,
    };
    const pieces = comptime tremolo(base, 20, 0.5);
    try std.testing.expectEqual(@as(f32, 0.5), pieces[0].duty);
    for (pieces[0 .. pieces.len - 1], pieces[1..]) |piece, next| {
        try std.testing.expectEqual(piece.duty_end.?, next.duty);
    }
    try std.testing.expectApproxEqAbs(@as(f32, 0.25), pieces[pieces.len - 1].duty_end.?, 0.0001);
}

test "ring falls by a constant share a piece, out at its end, its length kept" {
    const base: audio_synth.Segment = .{ .wave = .triangle, .dur = 0.5, .freq = 880, .vol = 0.2 };
    const pieces = comptime ring(base, 0, 0);
    var dur: f32 = 0;
    for (pieces) |piece| dur += piece.dur;
    try std.testing.expectApproxEqAbs(base.dur, dur, 0.0001);
    try std.testing.expectEqual(@as(f32, 0.2), pieces[0].vol);
    const first_fall = pieces[1].vol / pieces[0].vol;
    try std.testing.expectApproxEqAbs(first_fall, pieces[2].vol / pieces[1].vol, 0.0001);
    try std.testing.expectEqual(@as(f32, 0), pieces[pieces.len - 1].vol_end);
}
