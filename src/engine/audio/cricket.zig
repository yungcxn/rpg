// one field cricket, live and integer: chirps of a few syllables on its own carrier, at a pace
// the bed's drive sets (chirps a minute, from the warmth: Dolbear's law, the game's side),
// its own share off that pace and drifting chirp by chirp. hushed (gain 0) it finishes its
// chirp and falls silent; let sing again it waits its own while first, so a chorus comes
// back one by one.
const std = @import("std");
const synth = @import("synth");
const Rng = @import("../util/rng.zig");

const rate = synth.rate;
const pan_split = @import("pan.zig");
const side = pan_split.side;
const block_frames = @import("Mixer.zig").block_frames;
// each syllable rises and falls over this many samples (against clicks)
const ramp = 96;
// the pace drifts by up to `drift_step`/256 a chirp, `drift_most`/256 at most; each chirp
// is up to `wobble`/256 off on top
const drift_step = 3;
const drift_most = 24;
const wobble = 8;
// back after a hush: a wait of this many ms, drawn
const back_ms = [2]u32{ 3000, 30000 };

pub const Spec = struct {
    // carrier in hz
    hz: u16,
    syllables: u8 = 4,
    // a syllable sounds `on_ms`, the next one starts `every_ms` after it began
    on_ms: u8 = 16,
    every_ms: u8 = 34,
    // this cricket's pace off the chorus's, in 1/256
    pace: i8 = 0,
    // loudness at full gain, of full scale (1/255)
    level: u8,
};

pub const State = struct {
    rng: Rng,
    phase: u32 = 0,
    // samples to the next chirp; while sounding, the syllable and the sample in it
    until: u32 = 0,
    syllable: u8 = 0,
    at: u16 = 0,
    sounding: bool = false,
    hushed: bool = true,
    drift: i16 = 0,
    // this chirp's gain per side (1/65536 of the carrier)
    gain: [2]i32 = .{ 0, 0 },

    pub fn init(seed: u32) State {
        return .{ .rng = .init(seed) };
    }

    fn between(st: *State, r: [2]u32) u32 {
        return r[0] + st.rng.next() % (r[1] - r[0] + 1);
    }

    // samples from one chirp's start to the next at `per_minute`
    fn period(st: *State, spec: Spec, per_minute: u8) u32 {
        const step: i16 = @intCast(st.rng.next() % (2 * drift_step + 1));
        st.drift = std.math.clamp(st.drift + step - drift_step, -drift_most, drift_most);
        const off: i32 = @as(i32, @intCast(st.rng.next() % (2 * wobble + 1))) - wobble;
        const share: u32 = @intCast(256 + @as(i32, spec.pace) + st.drift + off);
        return rate * 60 / @as(u32, per_minute) * share / 256;
    }

    // adds the cricket to `dry` (left, right pairs): `gain` 0 hushes it, `per_minute` its pace
    pub fn add(st: *State, spec: Spec, dry: []i32, gain: u8, pan: i8, per_minute: u8) void {
        if (gain == 0 or per_minute == 0) {
            st.hushed = true;
        } else if (st.hushed) {
            st.hushed = false;
            st.until = st.between(back_ms) * (rate / 1000);
        }
        const on: u16 = @intCast(@as(u32, spec.on_ms) * rate / 1000);
        const every: u16 = @intCast(@as(u32, spec.every_ms) * rate / 1000);
        const chirp: u32 = @as(u32, spec.syllables - 1) * every + on;
        const inc: u32 = @intCast((@as(u64, spec.hz) << 32) / rate);
        const frames: u32 = @intCast(dry.len / 2);
        var k: u32 = 0;
        while (k < frames) {
            if (!st.sounding) {
                if (st.hushed) return;
                const skip = @min(st.until, frames - k);
                st.until -= skip;
                k += skip;
                if (st.until > 0) continue;
                const vol: i32 = @as(i32, spec.level) * gain;
                const shares = pan_split.sides(pan);
                st.gain = .{
                    @divTrunc(vol * shares[0], side),
                    @divTrunc(vol * shares[1], side),
                };
                st.sounding = true;
                st.syllable = 0;
                st.at = 0;
                st.until = st.period(spec, per_minute) -| chirp;
                continue;
            }
            const s = st.sine(inc, on);
            dry[2 * k] += s * st.gain[0] >> 16;
            dry[2 * k + 1] += s * st.gain[1] >> 16;
            st.at += 1;
            if (st.at == every) {
                st.at = 0;
                st.syllable += 1;
            }
            if (st.syllable == spec.syllables - 1 and st.at == on) st.sounding = false;
            k += 1;
        }
    }

    // the carrier under this sample's syllable shape: a ramp up, held, a ramp down
    fn sine(st: *State, inc: u32, on: u16) i32 {
        st.phase +%= inc;
        if (st.at >= on) return 0;
        const edge: i32 = @min(st.at, on - 1 - st.at, ramp);
        return @divTrunc(@as(i32, synth.sine[st.phase >> 24]) * edge, ramp);
    }
};

const test_spec: Spec = .{ .hz = 4800, .level = 40 };

// seconds of one cricket in blocks of 256 frames: the chirps it began, the frame each began
fn sing(st: *State, seconds: u32, gain: u8, per_minute: u8, starts: ?[]u32) u32 {
    var dry: [2 * block_frames]i32 = undefined;
    var chirps: u32 = 0;
    var frame: u32 = 0;
    while (frame < seconds * rate) : (frame += block_frames) {
        const was = st.sounding;
        @memset(&dry, 0);
        st.add(test_spec, &dry, gain, 0, per_minute);
        if (!was and st.sounding) {
            if (starts) |s| if (chirps < s.len) {
                s[chirps] = frame;
            };
            chirps += 1;
        }
    }
    return chirps;
}

test "a cricket chirps at its pace, faster when warm" {
    var cool: State = .init(1);
    var warm: State = .init(1);
    const slow = sing(&cool, 60, 255, 60, null);
    const fast = sing(&warm, 60, 255, 150, null);
    // a minute less the wait before the first chirp
    try std.testing.expect(slow >= 30 and slow <= 66);
    try std.testing.expect(fast > 2 * slow);
}

test "hushed it falls silent; let sing again each waits its own while: one by one" {
    const t = std.testing;
    var firsts: [5]u32 = undefined;
    for (&firsts, 0..) |*f, i| {
        var st: State = .init(@intCast(i + 1));
        _ = sing(&st, 20, 255, 120, null);
        try t.expectEqual(@as(u32, 0), sing(&st, 5, 0, 120, null));
        var at: [1]u32 = .{0};
        _ = sing(&st, 40, 255, 120, &at);
        f.* = at[0];
        try t.expect(f.* >= rate * back_ms[0] / 1000 - 256);
    }
    std.mem.sort(u32, &firsts, {}, std.sort.asc(u32));
    for (firsts[0..4], firsts[1..]) |a, b| try t.expect(b > a);
    try t.expect(firsts[4] - firsts[0] > 3 * rate);
}

test "a cricket chorus is click free, its pace drifts" {
    const Meter = @import("meter.zig");
    var st: State = .init(7);
    var meter: Meter = .init(rate, 2);
    var dry: [2 * block_frames]i32 = undefined;
    var out: [2 * block_frames]i16 = undefined;
    var periods: std.AutoHashMapUnmanaged(i16, void) = .empty;
    defer periods.deinit(std.testing.allocator);
    for (0..30 * rate / block_frames) |_| {
        @memset(&dry, 0);
        st.add(test_spec, &dry, 255, 30, 100);
        for (&out, dry) |*o, d| o.* = @intCast(d);
        meter.add(&out);
        try periods.put(std.testing.allocator, st.drift, {});
    }
    try std.testing.expectEqual(@as(u64, 0), meter.result().clicks);
    try std.testing.expect(periods.count() >= 5);
}
