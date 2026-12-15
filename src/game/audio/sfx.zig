//! the sound effects: chip voices rendered at build time into one embedded file

const std = @import("std");
const recipes = @import("recipes");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const engine_audio_adpcm = @import("engine:audio/adpcm.zig");
const engine_audio_panning = @import("engine:audio/panning.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");

pub const Set = std.EnumSet(recipes.Id);
// a sound's volume as rendered (far sources are quieter)
// pan runs -`side` hard left to `side` hard right; pitch in 1/`pitch_unit` of the speed
// a world px offset this far to the side pans as far as sounds go (`widest`)
const pan_px = 140.0;
pub const widest = 0.8;
// the whole mix together, about 3 db down (the user 2026-12-12: "the game overall is really loud")
pub const volume = 0.7;

// pan of a source `dx` world px right of the listener
pub fn pan_of(dx: f32) i8 {
    const pan = std.math.clamp(dx / pan_px, -1, 1) * widest * engine_audio_panning.side;
    return @intFromFloat(@round(pan));
}

// a source this near sounds full, past `hear_px` it is gone (a squared fall between)
const near_px = 96.0;
pub const hear_px = 288.0;

// gain of a source `d` world px from the listener
pub fn gain_of(distance: f32) u8 {
    const nearness = std.math.clamp((hear_px - distance) / (hear_px - near_px), 0, 1);
    return @intFromFloat(@round(nearness * nearness * EngineAudioMixer.full));
}

test "gain: full up close, falling with the distance, gone past hear_px" {
    try std.testing.expectEqual(@as(u8, EngineAudioMixer.full), gain_of(0));
    try std.testing.expectEqual(@as(u8, EngineAudioMixer.full), gain_of(near_px));
    try std.testing.expect(gain_of(150) > gain_of(200) and gain_of(200) > 0);
    try std.testing.expectEqual(@as(u8, 0), gain_of(hear_px));
}

test "pan: middle at the listener, sides grow with the offset, capped" {
    try std.testing.expectEqual(@as(i8, 0), pan_of(0));
    try std.testing.expect(pan_of(-40) < 0 and pan_of(40) > 0);
    try std.testing.expectEqual(pan_of(1000), -pan_of(-1000));
    try std.testing.expectEqual(
        @as(i8, @intFromFloat(@round(widest * engine_audio_panning.side))),
        pan_of(1000),
    );
}

const data = @embedFile("sfx_adpcm");
// where each sound's bytes start in `data`, one past the end last
const starts = blk: {
    @setEvalBranchQuota(10_000);
    var out: [recipes.offsets.len]usize = undefined;
    out[0] = 0;
    const offsets = recipes.offsets;
    for (out[1..], offsets[0 .. out.len - 1], offsets[1..], 0..) |*next, start, end, i| {
        next.* = out[i] + engine_audio_adpcm.bytes_of(end - start);
    }
    break :blk out;
};
comptime {
    if (data.len != starts[starts.len - 1]) @compileError("sfx_adpcm is stale: rebuild");
}

pub fn clip(sound: recipes.Id) engine_audio_adpcm.Clip {
    const index = @backingInt(sound);
    const len: u32 = @intCast(recipes.offsets[index + 1] - recipes.offsets[index]);
    return .init(data[starts[index]..starts[index + 1]], len);
}

/// every sound by id, the table the mixer plays sounds from
pub const clips = blk: {
    @setEvalBranchQuota(100_000);
    var out: [recipes.offsets.len - 1]engine_audio_adpcm.Clip = undefined;
    for (std.enums.values(recipes.Id)) |s| out[@backingInt(s)] = clip(s);
    break :blk out;
};

// every sound decoded once, on the first call, for the tests and tools that read samples
var all_decoded: [recipes.total]i16 = undefined;
var decoded_yet = false;

pub fn decoded(sound: recipes.Id) []const i16 {
    if (!decoded_yet) for (std.enums.values(recipes.Id)) |each| {
        const index = @backingInt(each);
        engine_audio_adpcm.decode_all(
            clip(each).data,
            all_decoded[recipes.offsets[index]..recipes.offsets[index + 1]],
        );
    };
    decoded_yet = true;
    const index = @backingInt(sound);
    return all_decoded[recipes.offsets[index]..recipes.offsets[index + 1]];
}

test "every sound has samples, all short but thunder and the tripod's wake" {
    for (std.enums.values(recipes.Id)) |sound| {
        const count = decoded(sound).len;
        const long = switch (sound) {
            .thunder, .thunder_near, .tripod_wake, .lightning_strike => true,
            else => false,
        };
        const most: usize =
            if (long) engine_audio_synth.rate * 3 else engine_audio_synth.rate * 11 / 10;
        try std.testing.expect(count > 0 and count < most);
    }
}

test "tremolo keeps the length and swings the volume" {
    const base: recipes.Seg = .{
        .wave = .pulse,
        .dur = 0.5,
        .freq = 4000,
        .vol = 0.06,
        .vol_end = 0.06,
    };
    const pieces = comptime recipes.tremolo(base, 40, 0.5);
    var dur: f32 = 0;
    for (pieces) |piece| dur += piece.dur;
    try std.testing.expectApproxEqAbs(base.dur, dur, 0.0001);
    try std.testing.expectEqual(@as(f32, 0.06), pieces[0].vol);
    try std.testing.expectApproxEqAbs(@as(f32, 0.03), pieces[0].vol_end, 0.0001);
}

test "tremolo carries a duty sweep through its pieces, no restart at a seam" {
    const base: recipes.Seg = .{
        .wave = .pulse,
        .dur = 0.5,
        .freq = 100,
        .duty = 0.5,
        .duty_end = 0.25,
        .vol = 0.1,
        .vol_end = 0.1,
    };
    const pieces = comptime recipes.tremolo(base, 20, 0.5);
    try std.testing.expectEqual(@as(f32, 0.5), pieces[0].duty);
    for (pieces[0 .. pieces.len - 1], pieces[1..]) |piece, next| {
        try std.testing.expectEqual(piece.duty_end.?, next.duty);
    }
    try std.testing.expectApproxEqAbs(@as(f32, 0.25), pieces[pieces.len - 1].duty_end.?, 0.0001);
}

// goertzel power at `hz` over the louder semitone neighbor
fn pitch_margin(part: []const i16, hz: f64) f64 {
    const EngineDevMeter = @import("engine:dev/Meter.zig");
    const semitone = std.math.pow(f64, 2, 1.0 / 12.0);
    const up = EngineDevMeter.tone_power(part, hz * semitone, engine_audio_synth.rate);
    const down = EngineDevMeter.tone_power(part, hz / semitone, engine_audio_synth.rate);
    return EngineDevMeter.tone_power(part, hz, engine_audio_synth.rate) / @max(up, down);
}

test "held notes play at their pitch: goertzel power beats a semitone either side" {
    const Note = struct { sound: recipes.Id, from: f32, to: f32, hz: f32 };
    const notes = [_]Note{
        .{ .sound = .pickup, .from = 0.06, .to = 0.3, .hz = recipes.c6 * 1.335 },
        .{ .sound = .bag_open, .from = 0, .to = 0.04, .hz = recipes.a5 },
        .{ .sound = .bag_open, .from = 0.04, .to = 0.11, .hz = recipes.e6 },
        .{ .sound = .bag_close, .from = 0, .to = 0.04, .hz = recipes.e6 },
        .{ .sound = .bag_close, .from = 0.04, .to = 0.11, .hz = recipes.a5 },
        .{ .sound = .respawn, .from = 0, .to = 0.08, .hz = 660 },
        .{ .sound = .respawn, .from = 0.08, .to = 0.16, .hz = 440 },
        .{ .sound = .respawn, .from = 0.24, .to = 0.44, .hz = 880 },
        .{ .sound = .drip, .from = 0.03, .to = 0.05, .hz = 3000 },
        .{ .sound = .crab_clink, .from = 0.02, .to = 0.2, .hz = 1175 },
        .{ .sound = .cyborg_charge, .from = 0.39, .to = 0.5, .hz = 784 },
        .{ .sound = .cyborg_saber_1, .from = 0.13, .to = 0.24, .hz = 176 },
        .{ .sound = .cyborg_saber_3, .from = 0.4, .to = 0.6, .hz = 109 },
        .{ .sound = .cyborg_punch_2, .from = 0.09, .to = 0.15, .hz = 760 },
        .{ .sound = .cyborg_punch_3, .from = 0.41, .to = 0.55, .hz = 520 },
        .{ .sound = .cyborg_punch_5, .from = 0.92, .to = 1.05, .hz = 330 },
    };
    // the shortest note (drip, 20 ms) still clears it
    const least = 8;
    for (notes) |note| {
        const from: usize = @intFromFloat(note.from * engine_audio_synth.rate);
        const to: usize = @intFromFloat(note.to * engine_audio_synth.rate);
        try std.testing.expect(pitch_margin(decoded(note.sound)[from..to], note.hz) > least);
    }
}

test "every sound is click free by the meter, its tail into silence too, the crackle capped" {
    const EngineDevMeter = @import("engine:dev/Meter.zig");
    const silence: [engine_audio_synth.rate / 50]i16 = @splat(0);
    var clicking: usize = 0;
    for (std.enums.values(recipes.Id)) |sound| {
        // low clocked noise steps (the change, rumble) read as clicks to the meter: lone steps,
        // not pulses; the user wants the crackle (2026-12-03), so those read at most its count
        // as decoded (2026-12-06) and one more click there fails like anywhere else
        const crackle: u64 = switch (sound) {
            .morph_in => 5,
            .thunder => 3,
            .thunder_near => 18,
            else => 0,
        };
        var meter: EngineDevMeter = .init(engine_audio_synth.rate, 1);
        meter.add(&silence);
        meter.add(decoded(sound));
        meter.add(&silence);
        const clicks = meter.result().clicks;
        if (clicks <= crackle) continue;
        std.debug.print("{t}: {d} clicks\n", .{ sound, clicks });
        clicking += 1;
    }
    try std.testing.expectEqual(0, clicking);
}

const snr_floor_db = 21.0;

test "every sound survives the codec: snr against its render above the floor" {
    const gpa = std.testing.allocator;
    var worst: f64 = std.math.inf(f64);
    for (std.enums.values(recipes.Id)) |sound| {
        const segs = recipes.segments.get(sound);
        const pcm = try gpa.alloc(i16, engine_audio_synth.samples_of(segs));
        defer gpa.free(pcm);
        engine_audio_synth.render(segs, pcm);
        var signal: f64 = 0;
        var noise: f64 = 0;
        for (pcm, decoded(sound)) |rendered, coded| {
            const sample: f64 = @floatFromInt(rendered);
            const err = sample - @as(f64, @floatFromInt(coded));
            signal += sample * sample;
            noise += err * err;
        }
        const snr = 10 * std.math.log10(signal / @max(noise, 1));
        if (snr <= snr_floor_db) std.debug.print("{t}: snr {d:.1} db\n", .{ sound, snr });
        worst = @min(worst, snr);
    }
    try std.testing.expect(worst > snr_floor_db);
}

test {
    _ = @import("test_mix.zig");
}
