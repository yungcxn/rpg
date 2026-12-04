// leaves rustling in the wind, live and integer: short noise grains (`short_ms`..`long_ms`)
// in the leaves' band (`lo_hz`..`hi_hz`), each its own pitch, loudness and side, starting at
// random samples (poisson) at the rate the bed's drive sets (`most` grains a second at 255).
// the rate jumps up at once and eases down over about half a second, so a drive spike for a
// tick (a crown tipping in a gust) swells it for a moment. no drive, no grains: still air is
// silent. a grain is xorshift noise through its own q15 state variable band pass.
const std = @import("std");
const synth = @import("synth");
const Rng = @import("../util/rng.zig");

const rate = synth.rate;
const pan_split = @import("pan.zig");
const side = pan_split.side;
pub const grains = 6;
// a grain rises over `attack` samples, then falls to 0 at its end (against clicks)
const attack = 32;
// the pace eases down by frames/2^`ease_shift` of the gap a call (a 0.26 s time constant)
const ease_shift = 13;
// a grain sits up to `spread` off the bed's side
const spread = 80;
// band pass damping (1/q) in q15: q 1.5, wide enough to rustle, not ring
const damp = 21845;
// grain noise in +-2^`noise_bits`, so the filter stays in i32
const noise_bits = 12;

pub const Spec = struct {
    lo_hz: u16 = 2500,
    hi_hz: u16 = 6000,
    short_ms: u8 = 5,
    long_ms: u8 = 30,
    // grains a second at full drive
    most: u16,
    // loudness of the loudest grain at full gain, 1/255 of a full scale band
    level: u8,
};

pub const State = struct {
    rng: Rng,
    // the start rate now, in drive units times 256 (eases down toward the drive)
    pace: u16 = 0,
    left: [grains]u16 = @splat(0),
    age: [grains]u8 = @splat(0),
    // q16 of the envelope a sample left in the fall
    fall: [grains]u16 = @splat(0),
    // the filter's tune (2 sin(pi fc / rate), q15) and memory
    tune: [grains]u16 = @splat(0),
    low: [grains]i32 = @splat(0),
    band: [grains]i32 = @splat(0),
    // per side, of 255 * 255
    gain: [grains][2]u16 = @splat(.{ 0, 0 }),

    pub fn init(seed: u32) State {
        return .{ .rng = .init(seed) };
    }

    // adds the rustle to `dry` (left, right pairs) at `gain`, centered at `pan`, starting
    // grains at the rate `drive` sets
    pub fn add(st: *State, spec: Spec, dry: []i32, gain: u8, pan: i8, drive: u8) void {
        const frames: u32 = @intCast(dry.len / 2);
        const want: u32 = @as(u32, drive) << 8;
        if (want >= st.pace) st.pace = @intCast(want) else {
            const gap = (st.pace - want) * frames >> ease_shift;
            st.pace -= @intCast(@max(gap, 1));
        }
        const busy = for (st.left) |l| {
            if (l > 0) break true;
        } else false;
        if (!busy and (st.pace == 0 or gain == 0)) return;
        // a start a sample with this chance in 2^32
        const per_s = @as(u64, st.pace) * spec.most;
        const chance: u32 = @intCast((per_s << 32) / (255 * 256 * @as(u64, rate)));
        for (0..frames) |k| {
            if (gain > 0 and st.rng.next() < chance) st.start(spec, gain, pan);
            for (0..grains) |g| if (st.left[g] > 0) {
                const v = st.sample(g);
                dry[2 * k] += v * st.gain[g][0] >> 16;
                dry[2 * k + 1] += v * st.gain[g][1] >> 16;
            };
        }
    }

    fn start(st: *State, spec: Spec, gain: u8, pan: i8) void {
        const g = for (st.left, 0..) |l, i| {
            if (l == 0) break i;
        } else return;
        const r = st.rng.next();
        const short = @as(u32, spec.short_ms) * rate / 1000;
        const long = @as(u32, spec.long_ms) * rate / 1000;
        const len = short + r % (long - short + 1);
        st.left[g] = @intCast(len);
        st.age[g] = 0;
        st.fall[g] = @intCast((1 << 16) / (len - attack));
        // the sine table's step for the band: 2 sin(pi fc / rate) is 2 sine[128 fc / rate]
        const lo = @as(u32, spec.lo_hz) * 128 / rate;
        const hi = @as(u32, spec.hi_hz) * 128 / rate;
        const step = lo + (r >> 10) % (hi - lo + 1);
        st.tune[g] = @intCast(2 * @as(i32, synth.sine[step]));
        st.low[g] = 0;
        st.band[g] = 0;
        // most grains quiet, a few loud (near leaves)
        const loud: u32 = r >> 16 & 255;
        const vol = @as(u32, spec.level) * gain / 255 * (32 + (loud * loud >> 8) * 223 / 255);
        const side_off: i32 = @intCast((r >> 24 & 255) * 2 * spread / 255);
        const spread_pan = std.math.clamp(@as(i32, pan) + side_off - spread, -side, side);
        const shares = pan_split.sides(@intCast(spread_pan));
        st.gain[g] = .{
            @intCast(vol * @as(u32, @intCast(shares[0])) / side),
            @intCast(vol * @as(u32, @intCast(shares[1])) / side),
        };
    }

    // the next sample of grain `g`: its noise through its band pass, under its envelope
    fn sample(st: *State, g: usize) i32 {
        const drawn: u32 = st.rng.next();
        const noise: i32 = @as(i32, @intCast(drawn >> (31 - noise_bits))) - (1 << noise_bits);
        const f: i32 = st.tune[g];
        st.low[g] += f * st.band[g] >> 15;
        const high = noise - st.low[g] - (damp * st.band[g] >> 15);
        st.band[g] += f * high >> 15;
        st.left[g] -= 1;
        const env: i32 = if (st.age[g] < attack) blk: {
            st.age[g] += 1;
            break :blk @as(i32, st.age[g]) * ((1 << 16) / attack);
        } else @min(1 << 16, @as(i32, st.left[g]) * st.fall[g]);
        return st.band[g] * env >> 16;
    }
};

const test_spec: Spec = .{ .most = 200, .level = 160 };

// `seconds` at `drive` in calls of 32 frames (a grain outlasts one): the grains started, the
// shortest and longest gap between starts in frames
const Run = struct { grains: u32 = 0, shortest: u32 = std.math.maxInt(u32), longest: u32 = 0 };

fn run(st: *State, seconds: f32, drive: u8, out: ?[]i32) Run {
    var r: Run = .{};
    var dry: [2 * 32]i32 = undefined;
    var last: ?u32 = null;
    const calls: u32 = @intFromFloat(seconds * rate / 32);
    for (0..calls) |c| {
        const before = st.left;
        @memset(&dry, 0);
        st.add(test_spec, &dry, 255, 0, drive);
        if (out) |o| @memcpy(o[c * 64 ..][0..64], &dry);
        for (before, st.left) |b, a| if (a > b) {
            const at: u32 = @intCast(c * 32);
            if (last) |l| {
                r.shortest = @min(r.shortest, at - l);
                r.longest = @max(r.longest, at - l);
            }
            last = at;
            r.grains += 1;
        };
    }
    return r;
}

test "no drive, no grains: still air is silent" {
    var st: State = .init(1);
    var dry: [2 * 256]i32 = @splat(0);
    for (0..500) |_| st.add(test_spec, &dry, 255, 0, 0);
    for (dry) |s| try std.testing.expectEqual(@as(i32, 0), s);
    try std.testing.expectEqual(@as(u32, 0), run(&st, 5, 0, null).grains);
}

test "grains start at random samples, at the rate the drive sets" {
    const t = std.testing;
    var full: State = .init(2);
    const a = run(&full, 10, 255, null);
    // the pool of six drops a few in the busiest moments
    try t.expect(a.grains > 10 * test_spec.most * 8 / 10 and a.grains <= 10 * test_spec.most);
    var quarter: State = .init(3);
    const b = run(&quarter, 10, 64, null);
    const want = 10 * test_spec.most / 4;
    try t.expect(b.grains > want * 85 / 100 and b.grains < want * 115 / 100);
    // poisson: gaps of any length around the mean
    const mean = 10 * rate / b.grains;
    try t.expect(b.shortest < mean / 4 and b.longest > 3 * mean);
}

test "a spike of drive swells the rustle for a moment, then it dies away" {
    var st: State = .init(4);
    _ = run(&st, 1.0 / 60.0, 255, null);
    const after = run(&st, 0.3, 0, null);
    const late = run(&st, 2, 0, null);
    try std.testing.expect(after.grains >= 10);
    try std.testing.expectEqual(@as(u32, 0), run(&st, 1, 0, null).grains);
    try std.testing.expect(late.grains < after.grains * 4);
}

test "click free and bounded, even with every grain at the band's top" {
    const Meter = @import("meter.zig");
    var st: State = .init(5);
    const seconds = 20;
    const pcm = try std.testing.allocator.alloc(i32, seconds * rate * 2);
    defer std.testing.allocator.free(pcm);
    _ = run(&st, seconds, 255, pcm);
    var out: [2 * 32]i16 = undefined;
    var meter: Meter = .init(rate, 2);
    var i: usize = 0;
    while (i + out.len <= pcm.len) : (i += out.len) {
        for (&out, pcm[i..][0..out.len]) |*o, d| o.* = @intCast(d);
        meter.add(&out);
    }
    const r = meter.result();
    try std.testing.expectEqual(@as(u64, 0), r.clicks);
    try std.testing.expect(r.peak_db < -3 and r.rms_db > -40);
    var top: State = .init(6);
    var dry: [2 * 256]i32 = undefined;
    const sharp: Spec = .{ .lo_hz = 6000, .most = 900, .level = 255 };
    for (0..2000) |_| {
        @memset(&dry, 0);
        top.add(sharp, &dry, 255, 0, 255);
        for (dry) |s| try std.testing.expect(@abs(s) < 32767);
    }
}
