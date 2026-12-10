//! the sound effects: chip voices rendered at build time into one embedded file

const std = @import("std");
const synth = @import("engine").synth;
const sounds = @import("sounds");

pub const Sfx = sounds.Sfx;
pub const Set = std.EnumSet(Sfx);
// per sound volume this tick, `full` = as rendered (far sources are quieter)
// FIXME: Gains, Pans and Pitches are used nowhere (Game/Sounds.zig keeps each sound's gain, pan
// and pitch in its entries): delete them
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

// a source this near sounds full, past `hear_px` it is gone (a squared fall between)
const near_px = 96.0;
pub const hear_px = 288.0;

// gain of a source `d` world px from the listener
pub fn gain_of(d: f32) u8 {
    const t = std.math.clamp((hear_px - d) / (hear_px - near_px), 0, 1);
    return @intFromFloat(@round(t * t * full));
}

test "gain: full up close, falling with the distance, gone past hear_px" {
    try std.testing.expectEqual(@as(u8, full), gain_of(0));
    try std.testing.expectEqual(@as(u8, full), gain_of(near_px));
    try std.testing.expect(gain_of(150) > gain_of(200) and gain_of(200) > 0);
    try std.testing.expectEqual(@as(u8, 0), gain_of(hear_px));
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

const adpcm = @import("engine").Mixer.adpcm;
pub const Clip = adpcm.Clip;

const data = @embedFile("sfx_adpcm");
// where each sound's bytes start in `data`, one past the end last
const starts = blk: {
    @setEvalBranchQuota(10_000);
    var o: [sounds.offsets.len]usize = undefined;
    o[0] = 0;
    for (o[1..], sounds.offsets[0 .. o.len - 1], sounds.offsets[1..], 0..) |*next, a, b, i| {
        next.* = o[i] + adpcm.bytes_of(b - a);
    }
    break :blk o;
};
comptime {
    if (data.len != starts[starts.len - 1]) @compileError("sfx_adpcm is stale: rebuild");
}

pub fn clip(s: Sfx) Clip {
    const i = @backingInt(s);
    const len: u32 = @intCast(sounds.offsets[i + 1] - sounds.offsets[i]);
    return .init(data[starts[i]..starts[i + 1]], len);
}

// every sound decoded once, on the first call, for the tests and tools that read samples
var all_decoded: [sounds.total]i16 = undefined;
var decoded_yet = false;

pub fn decoded(s: Sfx) []const i16 {
    if (!decoded_yet) for (std.enums.values(Sfx)) |each| {
        const i = @backingInt(each);
        adpcm.decode_all(clip(each).data, all_decoded[sounds.offsets[i]..sounds.offsets[i + 1]]);
    };
    decoded_yet = true;
    const i = @backingInt(s);
    return all_decoded[sounds.offsets[i]..sounds.offsets[i + 1]];
}

test "every sound has samples, all short but thunder and the tripod's wake" {
    for (std.enums.values(Sfx)) |s| {
        const n = decoded(s).len;
        const long = switch (s) {
            .thunder, .thunder_near, .tripod_wake, .lightning_strike => true,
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

test "tremolo carries a duty sweep through its pieces, no restart at a seam" {
    const base: Seg = .{
        .wave = .pulse,
        .dur = 0.5,
        .freq = 100,
        .duty = 0.5,
        .duty_end = 0.25,
        .vol = 0.1,
        .vol_end = 0.1,
    };
    const t = comptime tremolo(base, 20, 0.5);
    try std.testing.expectEqual(@as(f32, 0.5), t[0].duty);
    for (t[0 .. t.len - 1], t[1..]) |a, b| try std.testing.expectEqual(a.duty_end.?, b.duty);
    try std.testing.expectApproxEqAbs(@as(f32, 0.25), t[t.len - 1].duty_end.?, 0.0001);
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
        .{ .s = .pickup, .from = 0.06, .to = 0.3, .hz = c6 * 1.335 },
        .{ .s = .bag_open, .from = 0, .to = 0.04, .hz = a5 },
        .{ .s = .bag_open, .from = 0.04, .to = 0.11, .hz = e6 },
        .{ .s = .bag_close, .from = 0, .to = 0.04, .hz = e6 },
        .{ .s = .bag_close, .from = 0.04, .to = 0.11, .hz = a5 },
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
        const from: usize = @intFromFloat(n.from * synth.rate);
        const to: usize = @intFromFloat(n.to * synth.rate);
        try std.testing.expect(pitch_margin(decoded(n.s)[from..to], n.hz) > least);
    }
}

test "every sound is click free by the meter, its tail into silence too, the crackle capped" {
    const Meter = @import("engine").Meter;
    const silence: [synth.rate / 50]i16 = @splat(0);
    for (std.enums.values(Sfx)) |s| {
        // low clocked noise steps (the change, rumble) read as clicks to the meter: lone steps,
        // not pulses; the user wants the crackle (2026-12-03), so those read at most its count
        // as decoded (2026-12-06) and one more click there fails like anywhere else
        const crackle: u64 = switch (s) {
            .morph_in => 5,
            .thunder => 3,
            .thunder_near => 18,
            else => 0,
        };
        var m: Meter = .init(synth.rate, 1);
        m.add(&silence);
        m.add(decoded(s));
        m.add(&silence);
        const clicks = m.result().clicks;
        if (clicks > crackle) std.debug.print("{t}: {d} clicks\n", .{ s, clicks });
        try std.testing.expect(clicks <= crackle);
    }
}

// how loud a sound is alone: lufs over its 400 ms blocks, a shorter one padded with silence
// to one block (its momentary loudness)
fn lufs_of(s: Sfx) f32 {
    const Meter = @import("engine").Meter;
    const block = synth.rate * 2 / 5;
    const x = decoded(s);
    const silence: [block]i16 = @splat(0);
    var l: Meter.Loudness = .init(synth.rate, 1);
    l.add(x);
    l.add(silence[0..block -| x.len]);
    return l.integrated().?;
}

// a sound pinned `over` lu above the sound it sits beside, within 1 lu
const Pin = struct { s: Sfx, like: Sfx, over: f32 = 0 };
fn pinned(pins: []const Pin) !void {
    var bad = false;
    for (pins) |p| {
        const gap = lufs_of(p.s) - lufs_of(p.like) - p.over;
        if (@abs(gap) >= 1) {
            std.debug.print("{t}: {d:.1} lu off\n", .{ p.s, gap });
            bad = true;
        }
    }
    try std.testing.expect(!bad);
}

// lu over the sound they stand in for: a skitter plays every chase step (6 ticks), four in a
// step's 400 ms; the clamp's second clack and the hubcap's ring a little over
// FIXME: from here a dozen tests judge single families' recipes (crab, annoying, wolf, cyborg
// x7, tripod, collie and banger, voices, level up): each belongs in its sounds/<family>.zig
// beside the recipe it guards; sfx.zig keeps the set wide tests (length, clicks, codec)
test "the crab's sounds sit as loud as the robot sounds they stand in for" {
    try pinned(&.{
        .{ .s = .crab_skitter, .like = .step, .over = -6 },
        .{ .s = .crab_skitter_b, .like = .step, .over = -6 },
        .{ .s = .crab_clack, .like = .robot_lunge },
        .{ .s = .crab_clack_b, .like = .robot_lunge, .over = 1 },
        .{ .s = .crab_whirr, .like = .robot_whine },
        .{ .s = .crab_clink, .like = .clink },
        .{ .s = .crab_ring, .like = .scrap, .over = 1 },
    });
}

// lu by the sounds they echo: two machines clashing as a heavy player blow on one, the swat at
// the bait under its drop
test "the annoying sounds sit by the hits and the drop they echo" {
    try pinned(&.{
        .{ .s = .machine_clash, .like = .clank_heavy },
        .{ .s = .bait_swat, .like = .bait_drop, .over = -3 },
    });
}

// lu against what they ride on or stand in for (kb/morph-detail.txt loudness): a paw layer
// about as loud as the step it rides on (heavy: the user 2026-12-04), the roar over a swipe,
// what stands in for the human's a lu under it, the breath far under a step, the growl under
// the swipe
test "the wolf's sounds sit by the sounds they ride on or stand in for" {
    try pinned(&.{
        .{ .s = .wolf_paw_grass, .like = .step, .over = 0 },
        .{ .s = .wolf_paw_path, .like = .step_path, .over = -1.5 },
        .{ .s = .wolf_paw_sand, .like = .step_sand, .over = 2.5 },
        .{ .s = .wolf_paw_wood, .like = .step_wood, .over = -3.5 },
        .{ .s = .wolf_paw_wet, .like = .step_wet, .over = -1 },
        .{ .s = .wolf_scrabble, .like = .roll, .over = -8 },
        .{ .s = .wolf_roar, .like = .claw, .over = 5 },
        .{ .s = .wolf_growl, .like = .claw, .over = -4 },
        .{ .s = .wolf_scrape, .like = .clink, .over = -1 },
        .{ .s = .wolf_rip, .like = .thwack, .over = -5 },
        .{ .s = .wolf_yelp, .like = .hurt, .over = -2 },
        .{ .s = .wolf_whine, .like = .hurt, .over = -6 },
        .{ .s = .wolf_pant, .like = .tired, .over = -1 },
        .{ .s = .wolf_breath_in, .like = .step, .over = -12 },
        .{ .s = .wolf_breath_out, .like = .step, .over = -12 },
        .{ .s = .wolf_torn, .like = .morph_out, .over = -1 },
    });
}

// lu against the human's: the dash's jet a little over the roll it stands in for (3 db down
// under its servo layer), the servo its low body under it, the landing small, a step's size;
// the charge where the user heard it (round 4 page, option b at -25.4 lufs)
test "the cyborg's sounds sit by the human's they stand in for" {
    try pinned(&.{
        .{ .s = .cyborg_dash, .like = .roll, .over = 1 },
        .{ .s = .cyborg_servo, .like = .roll, .over = -6 },
        .{ .s = .cyborg_land, .like = .step, .over = 1 },
        .{ .s = .cyborg_charge, .like = .roll, .over = -6.7 },
    });
}

// share of a sound's energy under `hz` (its dc taken out first: a pulse's mean is no body)
fn low_share(s: Sfx, hz: f32) f32 {
    const x = decoded(s);
    const dc_pole = 1 - @exp(-std.math.tau * 30 / @as(f32, synth.rate));
    const pole = 1 - @exp(-std.math.tau * hz / @as(f32, synth.rate));
    var dc: f32 = 0;
    var once: f32 = 0;
    var twice: f32 = 0;
    var low: f64 = 0;
    var all: f64 = 0;
    for (x) |v| {
        dc += dc_pole * (@as(f32, @floatFromInt(v)) - dc);
        const f = @as(f32, @floatFromInt(v)) - dc;
        once += pole * (f - once);
        twice += pole * (once - twice);
        low += twice * twice;
        all += f * f;
    }
    return @floatCast(low / all);
}

// the user 2026-12-07: the dash and the charge "quiking" (squeaky); round 3 had too little
// body under 400 hz (dash 0.28, servo 0.01, charge 0.05). The charge ships an octave up (the
// user's pick of round 4): 0.13 under 400 hz, its weight is a narrow tone cap (below)
test "the cyborg's dash, its servo and the charge carry their weight under 400 hz" {
    const floors = [_]struct { s: Sfx, least: f32 }{
        .{ .s = .cyborg_dash, .least = 0.34 },
        .{ .s = .cyborg_servo, .least = 0.5 },
        .{ .s = .cyborg_charge, .least = 0.1 },
    };
    for (floors) |f| {
        if (low_share(f.s, 400) >= f.least) continue;
        std.debug.print("{t}: {d:.2} under 400 hz\n", .{ f.s, low_share(f.s, 400) });
        return error.TestUnexpectedResult;
    }
}

// the share of a sound's energy in one narrow tone over 700 hz, frame by frame (1024 samples,
// hann, half overlap): what the user heard as a squeak (round 3's charge ping 0.51)
fn narrow_tone(s: Sfx) f32 {
    const n = 1024;
    const x = decoded(s);
    var re: [n]f32 = undefined;
    var im: [n]f32 = undefined;
    var tone: f32 = 0;
    var all: f32 = 0;
    var at: usize = 0;
    while (at + n / 2 < x.len) : (at += n / 2) {
        for (&re, &im, 0..) |*r, *i, k| {
            const v: f32 = if (at + k < x.len) @floatFromInt(x[at + k]) else 0;
            const w = 0.5 - 0.5 * @cos(std.math.tau * @as(f32, @floatFromInt(k)) / n);
            r.* = v * w;
            i.* = 0;
        }
        fft(&re, &im);
        var best: usize = 3;
        var e: f32 = 0;
        for (3..n / 2) |k| {
            e += re[k] * re[k] + im[k] * im[k];
            if (re[k] * re[k] + im[k] * im[k] > re[best] * re[best] + im[best] * im[best]) best = k;
        }
        var near: f32 = 0;
        for (best - 1..@min(best + 2, n / 2)) |k| near += re[k] * re[k] + im[k] * im[k];
        const hz = @as(f32, @floatFromInt(best)) * synth.rate / n;
        if (hz > 700 and hz < 5000) tone += near;
        all += e;
    }
    return tone / @max(all, 1);
}

// in place radix 2, `re.len` a power of two
fn fft(re: []f32, im: []f32) void {
    const n = re.len;
    var j: usize = 0;
    for (1..n) |i| {
        var bit = n >> 1;
        while (j & bit != 0) : (bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) {
            std.mem.swap(f32, &re[i], &re[j]);
            std.mem.swap(f32, &im[i], &im[j]);
        }
    }
    var len: usize = 2;
    while (len <= n) : (len <<= 1) {
        const turn = -std.math.tau / @as(f32, @floatFromInt(len));
        var i: usize = 0;
        while (i < n) : (i += len) {
            for (0..len / 2) |k| {
                const wr = @cos(turn * @as(f32, @floatFromInt(k)));
                const wi = @sin(turn * @as(f32, @floatFromInt(k)));
                const h = i + k + len / 2;
                const vr = re[h] * wr - im[h] * wi;
                const vi = re[h] * wi + im[h] * wr;
                re[h] = re[i + k] - vr;
                im[h] = im[i + k] - vi;
                re[i + k] += vr;
                im[i + k] += vi;
            }
        }
    }
}

// the charge an octave up keeps the squeak out: round 4's b measured 0.12, round 3 0.51
test "the cyborg's charge holds no narrow high tone" {
    if (narrow_tone(.cyborg_charge) < 0.2) return;
    std.debug.print("charge: {d:.2} in a narrow high tone\n", .{narrow_tone(.cyborg_charge)});
    return error.TestUnexpectedResult;
}

// the crushed cracks a sound strikes (5 ms frames of step energy over half the loudest, apart
// by a fall under a fifth of it) and when the first one lands, in seconds
const Strikes = struct { n: usize, first: f32 };
fn strikes(s: Sfx) Strikes {
    const frame = synth.rate / 200;
    const x = decoded(s);
    var steps: [synth.rate * 11 / 10 / frame]f32 = undefined;
    const frames = x.len / frame;
    var top: f32 = 0;
    for (steps[0..frames], 0..) |*e, f| {
        e.* = 0;
        for (@max(f * frame, 1)..(f + 1) * frame) |i| {
            const d: f32 = @floatFromInt(@as(i32, x[i]) - x[i - 1]);
            e.* += d * d;
        }
        top = @max(top, e.*);
    }
    var out: Strikes = .{ .n = 0, .first = 0 };
    var quiet = true;
    for (steps[0..frames], 0..) |e, f| {
        if (quiet and e > top / 2) {
            if (out.n == 0) out.first = @as(f32, @floatFromInt(f * frame)) / synth.rate;
            out.n += 1;
            quiet = false;
        } else if (e < top / 5) quiet = true;
    }
    return out;
}

// the charged arm moves grow with the level (the user 2026-12-04: each level changes
// everything, level 5 extremely satisfying): every level at least 1 lu over the one before
// (built 1.4 to 2), level 1 at most a few lu over the human's bolt and blow
test "the cyborg's cannon and punch grow louder each level" {
    const t = std.testing;
    for ([2][5]Sfx{ cannon_levels, punch_levels }, [2]Sfx{ .bolt, .thwack }) |levels, like| {
        const over = lufs_of(levels[0]) - lufs_of(like);
        try t.expect(over > -4 and over < 7);
        for (levels[0..4], levels[1..]) |a, b| {
            if (lufs_of(b) <= lufs_of(a) + 1) std.debug.print("{t} not over {t}\n", .{ b, a });
            try t.expect(lufs_of(b) > lufs_of(a) + 1);
        }
    }
}
const cannon_levels = [5]Sfx{
    .cyborg_cannon_1, .cyborg_cannon_2, .cyborg_cannon_3, .cyborg_cannon_4, .cyborg_cannon_5,
};
const punch_levels = [5]Sfx{
    .cyborg_punch_1, .cyborg_punch_2, .cyborg_punch_3, .cyborg_punch_4, .cyborg_punch_5,
};

// the user 2026-12-07: each punch level its own sound, not one scaled. Each lasts 50 ms more
// than the one before (its own parts: the fist's ring at 2, the plate's at 3 and the cave in's
// at 5 are held notes above); 1 to 3 strike at once, 4 vents and 5 draws back before the
// blow, and 5 alone strikes twice
test "the overdrive punch's levels are each their own event, level 5 two blows" {
    const t = std.testing;
    for (punch_levels[0..4], punch_levels[1..]) |a, b| {
        try t.expect(decoded(b).len > decoded(a).len + synth.rate / 20);
    }
    for (punch_levels, 0..) |s, k| {
        const hit = strikes(s);
        const lead = k >= 3;
        const blows: usize = if (k == 4) 2 else 1;
        if (hit.n == blows and (hit.first > 0.06) == lead and hit.first < 0.12) continue;
        std.debug.print("{t}: {d} strikes, first at {d:.3} s\n", .{ s, hit.n, hit.first });
        return error.TestUnexpectedResult;
    }
}

// the user 2026-12-07: the three sabers further apart, red and green mightier than blue. Blue
// the quick light one, by the human saber's swing; red and green 1.5 to 3 lu over it, 0.2 s
// longer, with at least 3 times its share under 150 hz (their sub layers); red torn (bright
// steps, 0.33), green smooth (0.07)
test "the cyborg's sabers: blue quick and light, red torn and green smooth, both mighty" {
    const t = std.testing;
    try t.expect(@abs(lufs_of(.cyborg_saber_1) - lufs_of(.swing_saber)) < 1);
    try t.expect(decoded(.cyborg_saber_1).len < synth.rate * 3 / 10);
    for ([_]Sfx{ .cyborg_saber_2, .cyborg_saber_3 }) |s| {
        const over = lufs_of(s) - lufs_of(.cyborg_saber_1);
        const longer = decoded(s).len > decoded(.cyborg_saber_1).len + synth.rate / 5;
        const sub = low_share(s, 150) > 3 * low_share(.cyborg_saber_1, 150);
        if (over > 1.5 and over < 3 and longer and sub) continue;
        std.debug.print("{t}: {d:.1} lu over blue, {d:.2} under 150 hz\n", .{
            s, over, low_share(s, 150),
        });
        return error.TestUnexpectedResult;
    }
    try t.expect(brightness(.cyborg_saber_2) > 0.25);
    try t.expect(brightness(.cyborg_saber_3) < 0.1);
}

// lu over the robot sound each stands beside: the spot and the stab as loud as the beep and the
// lunge, the count's beeps (every 15 ticks, then 8) and the kick's ratchet a little under, the
// feet under the player's steps, the burst well over a lunge, the death over the scrap
test "the tripod's sounds sit where they should beside the robot sounds" {
    try pinned(&.{
        .{ .s = .tripod_step, .like = .step, .over = -4.5 },
        .{ .s = .tripod_step_b, .like = .step, .over = -4.5 },
        .{ .s = .tripod_spot, .like = .robot_beep, .over = -1 },
        .{ .s = .tripod_plant, .like = .robot_lunge, .over = -7 },
        .{ .s = .tripod_tick, .like = .robot_beep, .over = -5 },
        .{ .s = .tripod_whine, .like = .robot_whine, .over = 0 },
        .{ .s = .tripod_crack, .like = .robot_lunge, .over = 6 },
        .{ .s = .tripod_lost, .like = .robot_beep, .over = -6.5 },
        .{ .s = .tripod_cool, .like = .robot_whine, .over = -6 },
        .{ .s = .tripod_cock, .like = .robot_whine, .over = -4 },
        .{ .s = .tripod_stab, .like = .robot_lunge, .over = 0 },
        .{ .s = .tripod_fold, .like = .clink, .over = -4 },
        .{ .s = .tripod_unfold, .like = .clink, .over = -5 },
        .{ .s = .tripod_wake, .like = .robot_whine, .over = 2 },
        .{ .s = .tripod_death, .like = .scrap, .over = 4 },
    });
}

// lu over the robot sound each stands beside: the herd's whistle carries over the beep, the
// nip's snap a parry cue as loud as a lunge, the trot under the player's steps; the bang the
// loudest machine sound, over the tripod's burst, the hiss a clear tell over a wind up
test "the collie's and the banger's sounds sit where they should beside the robot sounds" {
    try pinned(&.{
        .{ .s = .collie_whistle, .like = .robot_beep, .over = 1 },
        .{ .s = .collie_tell, .like = .robot_whine, .over = -4 },
        .{ .s = .collie_snap, .like = .robot_lunge },
        .{ .s = .collie_gather, .like = .robot_whine },
        .{ .s = .collie_gallop, .like = .robot_lunge, .over = -2 },
        .{ .s = .collie_trot, .like = .step, .over = -5 },
        .{ .s = .collie_trot_b, .like = .step, .over = -5 },
        .{ .s = .banger_hiss, .like = .robot_whine, .over = 1 },
        .{ .s = .banger_bang, .like = .tripod_crack, .over = 1 },
        .{ .s = .banger_vent, .like = .robot_whine, .over = -3 },
        .{ .s = .banger_kick, .like = .robot_whine, .over = -3 },
        .{ .s = .banger_stomp, .like = .robot_lunge, .over = -1 },
        .{ .s = .banger_ring, .like = .nova, .over = -1 },
    });
}

// a throat (roar, growl) under this; the roar read as a brush at 0.73 (the user 2026-12-04)
const voice_brightness = 0.05;

// how bright a sound is: the energy of its sample to sample steps over its energy (a low
// tone near 0, white noise near 2): hiss under a voice shows here, not in its loudness
fn brightness(s: Sfx) f32 {
    const x = decoded(s);
    var steps: f64 = 0;
    var energy: f64 = 0;
    for (x[1..], x[0 .. x.len - 1]) |a, b| {
        const d: f64 = @as(f64, @floatFromInt(a)) - @as(f64, @floatFromInt(b));
        steps += d * d;
        energy += @as(f64, @floatFromInt(a)) * @as(f64, @floatFromInt(a));
    }
    return @floatCast(steps / energy);
}

test "a voice carries no hiss: the roar and the growl stay dark" {
    for ([_]Sfx{ .wolf_roar, .wolf_growl }) |s| {
        if (brightness(s) < voice_brightness) continue;
        std.debug.print("{t}: brightness {d:.3}\n", .{ s, brightness(s) });
        return error.TestUnexpectedResult;
    }
}

test "level up: a second long, nearly as loud as a pickup, no clipping, the knock softer" {
    const x = decoded(.level_up);
    try std.testing.expect(x.len > synth.rate * 8 / 10 and x.len < synth.rate * 12 / 10);
    var peak: u16 = 0;
    for (x) |v| peak = @max(peak, @abs(v));
    try std.testing.expect(peak < 30000);
    try pinned(&.{.{ .s = .level_up, .like = .pickup, .over = -1.5 }});
    try std.testing.expect(lufs_of(.tree_knock) < lufs_of(.level_up) - 6);
}

// the codec's floor over every sound as rendered: the worst, banger_vent, read 22.1 db
// (2026-12-06), so a codec change that costs a db or more fails
const snr_floor_db = 21.0;

test "every sound survives the codec: snr against its render above the floor" {
    const gpa = std.testing.allocator;
    var worst: f64 = std.math.inf(f64);
    for (std.enums.values(Sfx)) |s| {
        const segs = sounds.segments.get(s);
        const pcm = try gpa.alloc(i16, synth.samples_of(segs));
        defer gpa.free(pcm);
        synth.render(segs, pcm);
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
