//! the sound effects: chip voices rendered at build time into one embedded file

const std = @import("std");
const recipes = @import("recipes");
const engine = @import("engine");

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
    const p = std.math.clamp(dx / pan_px, -1, 1) * widest * engine.pan.side;
    return @intFromFloat(@round(p));
}

// a source this near sounds full, past `hear_px` it is gone (a squared fall between)
const near_px = 96.0;
pub const hear_px = 288.0;

// gain of a source `d` world px from the listener
pub fn gain_of(d: f32) u8 {
    const t = std.math.clamp((hear_px - d) / (hear_px - near_px), 0, 1);
    return @intFromFloat(@round(t * t * engine.Mixer.full));
}

test "gain: full up close, falling with the distance, gone past hear_px" {
    try std.testing.expectEqual(@as(u8, engine.Mixer.full), gain_of(0));
    try std.testing.expectEqual(@as(u8, engine.Mixer.full), gain_of(near_px));
    try std.testing.expect(gain_of(150) > gain_of(200) and gain_of(200) > 0);
    try std.testing.expectEqual(@as(u8, 0), gain_of(hear_px));
}

test "pan: middle at the listener, sides grow with the offset, capped" {
    try std.testing.expectEqual(@as(i8, 0), pan_of(0));
    try std.testing.expect(pan_of(-40) < 0 and pan_of(40) > 0);
    try std.testing.expectEqual(pan_of(1000), -pan_of(-1000));
    try std.testing.expectEqual(
        @as(i8, @intFromFloat(@round(widest * engine.pan.side))),
        pan_of(1000),
    );
}

const data = @embedFile("sfx_adpcm");
// where each sound's bytes start in `data`, one past the end last
const starts = blk: {
    @setEvalBranchQuota(10_000);
    var o: [recipes.offsets.len]usize = undefined;
    o[0] = 0;
    for (o[1..], recipes.offsets[0 .. o.len - 1], recipes.offsets[1..], 0..) |*next, a, b, i| {
        next.* = o[i] + engine.adpcm.bytes_of(b - a);
    }
    break :blk o;
};
comptime {
    if (data.len != starts[starts.len - 1]) @compileError("sfx_adpcm is stale: rebuild");
}

pub fn clip(s: recipes.Id) engine.adpcm.Clip {
    const i = @backingInt(s);
    const len: u32 = @intCast(recipes.offsets[i + 1] - recipes.offsets[i]);
    return .init(data[starts[i]..starts[i + 1]], len);
}

/// every sound by id, the table the mixer plays sounds from
pub const clips = blk: {
    @setEvalBranchQuota(100_000);
    var out: [recipes.offsets.len - 1]engine.adpcm.Clip = undefined;
    for (std.enums.values(recipes.Id)) |s| out[@backingInt(s)] = clip(s);
    break :blk out;
};

// every sound decoded once, on the first call, for the tests and tools that read samples
var all_decoded: [recipes.total]i16 = undefined;
var decoded_yet = false;

pub fn decoded(s: recipes.Id) []const i16 {
    if (!decoded_yet) for (std.enums.values(recipes.Id)) |each| {
        const i = @backingInt(each);
        engine.adpcm.decode_all(
            clip(each).data,
            all_decoded[recipes.offsets[i]..recipes.offsets[i + 1]],
        );
    };
    decoded_yet = true;
    const i = @backingInt(s);
    return all_decoded[recipes.offsets[i]..recipes.offsets[i + 1]];
}

test "every sound has samples, all short but thunder and the tripod's wake" {
    for (std.enums.values(recipes.Id)) |s| {
        const n = decoded(s).len;
        const long = switch (s) {
            .thunder, .thunder_near, .tripod_wake, .lightning_strike => true,
            else => false,
        };
        const most: usize = if (long) engine.synth.rate * 3 else engine.synth.rate * 11 / 10;
        try std.testing.expect(n > 0 and n < most);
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
    const t = comptime recipes.tremolo(base, 40, 0.5);
    var dur: f32 = 0;
    for (t) |s| dur += s.dur;
    try std.testing.expectApproxEqAbs(base.dur, dur, 0.0001);
    try std.testing.expectEqual(@as(f32, 0.06), t[0].vol);
    try std.testing.expectApproxEqAbs(@as(f32, 0.03), t[0].vol_end, 0.0001);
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
    const t = comptime recipes.tremolo(base, 20, 0.5);
    try std.testing.expectEqual(@as(f32, 0.5), t[0].duty);
    for (t[0 .. t.len - 1], t[1..]) |a, b| try std.testing.expectEqual(a.duty_end.?, b.duty);
    try std.testing.expectApproxEqAbs(@as(f32, 0.25), t[t.len - 1].duty_end.?, 0.0001);
}

// goertzel power at `hz` over the louder semitone neighbor
fn pitch_margin(part: []const i16, hz: f64) f64 {
    const Meter = @import("engine").Meter;
    const semitone = std.math.pow(f64, 2, 1.0 / 12.0);
    const up = Meter.tone_power(part, hz * semitone, engine.synth.rate);
    const down = Meter.tone_power(part, hz / semitone, engine.synth.rate);
    return Meter.tone_power(part, hz, engine.synth.rate) / @max(up, down);
}

test "held notes play at their pitch: goertzel power beats a semitone either side" {
    const Note = struct { s: recipes.Id, from: f32, to: f32, hz: f32 };
    const notes = [_]Note{
        .{ .s = .pickup, .from = 0.06, .to = 0.3, .hz = recipes.c6 * 1.335 },
        .{ .s = .bag_open, .from = 0, .to = 0.04, .hz = recipes.a5 },
        .{ .s = .bag_open, .from = 0.04, .to = 0.11, .hz = recipes.e6 },
        .{ .s = .bag_close, .from = 0, .to = 0.04, .hz = recipes.e6 },
        .{ .s = .bag_close, .from = 0.04, .to = 0.11, .hz = recipes.a5 },
        .{ .s = .respawn, .from = 0, .to = 0.08, .hz = 660 },
        .{ .s = .respawn, .from = 0.08, .to = 0.16, .hz = 440 },
        .{ .s = .respawn, .from = 0.24, .to = 0.44, .hz = 880 },
        .{ .s = .drip, .from = 0.03, .to = 0.05, .hz = 3000 },
        .{ .s = .crab_clink, .from = 0.02, .to = 0.2, .hz = 1175 },
        .{ .s = .cyborg_charge, .from = 0.39, .to = 0.5, .hz = 784 },
        .{ .s = .cyborg_saber_1, .from = 0.13, .to = 0.24, .hz = 176 },
        .{ .s = .cyborg_saber_3, .from = 0.4, .to = 0.6, .hz = 109 },
        .{ .s = .cyborg_punch_2, .from = 0.09, .to = 0.15, .hz = 760 },
        .{ .s = .cyborg_punch_3, .from = 0.41, .to = 0.55, .hz = 520 },
        .{ .s = .cyborg_punch_5, .from = 0.92, .to = 1.05, .hz = 330 },
    };
    // the shortest note (drip, 20 ms) still clears it
    const least = 8;
    for (notes) |n| {
        const from: usize = @intFromFloat(n.from * engine.synth.rate);
        const to: usize = @intFromFloat(n.to * engine.synth.rate);
        try std.testing.expect(pitch_margin(decoded(n.s)[from..to], n.hz) > least);
    }
}

test "every sound is click free by the meter, its tail into silence too, the crackle capped" {
    const Meter = @import("engine").Meter;
    const silence: [engine.synth.rate / 50]i16 = @splat(0);
    var clicking: usize = 0;
    for (std.enums.values(recipes.Id)) |s| {
        // low clocked noise steps (the change, rumble) read as clicks to the meter: lone steps,
        // not pulses; the user wants the crackle (2026-12-03), so those read at most its count
        // as decoded (2026-12-06) and one more click there fails like anywhere else
        const crackle: u64 = switch (s) {
            .morph_in => 5,
            .thunder => 3,
            .thunder_near => 18,
            else => 0,
        };
        var m: Meter = .init(engine.synth.rate, 1);
        m.add(&silence);
        m.add(decoded(s));
        m.add(&silence);
        const clicks = m.result().clicks;
        if (clicks <= crackle) continue;
        std.debug.print("{t}: {d} clicks\n", .{ s, clicks });
        clicking += 1;
    }
    try std.testing.expectEqual(0, clicking);
}

const snr_floor_db = 21.0;

test "every sound survives the codec: snr against its render above the floor" {
    const gpa = std.testing.allocator;
    var worst: f64 = std.math.inf(f64);
    for (std.enums.values(recipes.Id)) |s| {
        const segs = recipes.segments.get(s);
        const pcm = try gpa.alloc(i16, engine.synth.samples_of(segs));
        defer gpa.free(pcm);
        engine.synth.render(segs, pcm);
        var signal: f64 = 0;
        var noise: f64 = 0;
        for (pcm, decoded(s)) |a, b| {
            const x: f64 = @floatFromInt(a);
            const d = x - @as(f64, @floatFromInt(b));
            signal += x * x;
            noise += d * d;
        }
        const snr = 10 * std.math.log10(signal / @max(noise, 1));
        if (snr <= snr_floor_db) std.debug.print("{t}: snr {d:.1} db\n", .{ s, snr });
        worst = @min(worst, snr);
    }
    try std.testing.expect(worst > snr_floor_db);
}

test {
    _ = @import("test_mix.zig");
}
