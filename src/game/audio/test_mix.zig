//! tests: the mix by family: each sound's loudness beside the sounds it stands in for, its tone

const std = @import("std");
const recipes = @import("recipes");
const EngineDevMeter = @import("engine:dev/Meter.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const sfx = @import("sfx.zig");

// how loud a sound is alone: lufs over its 400 ms blocks, a shorter one padded with silence
// to one block (its momentary loudness)
fn lufs_of(sound: recipes.Id) f32 {
    const block = engine_audio_synth.rate * 2 / 5;
    const x = sfx.decoded(sound);
    const silence: [block]i16 = @splat(0);
    var l: EngineDevMeter.Loudness = .init(engine_audio_synth.rate, 1);
    l.add(x);
    l.add(silence[0..block -| x.len]);
    return l.integrated().?;
}

// a sound pinned `over` lu above the sound it sits beside, within 1 lu
const Pin = struct { sound: recipes.Id, like: recipes.Id, over: f32 = 0 };
fn pinned(pins: []const Pin) !void {
    var bad = false;
    for (pins) |pin| {
        const gap = lufs_of(pin.sound) - lufs_of(pin.like) - pin.over;
        if (@abs(gap) >= 1) {
            std.debug.print("{t}: {d:.1} lu off\n", .{ pin.sound, gap });
            bad = true;
        }
    }
    try std.testing.expect(!bad);
}

// lu over the sound they stand in for: a skitter plays every chase step (6 ticks), four in a
// step's 400 ms; the clamp's second clack and the hubcap's ring a little over
test "the crab's sounds sit as loud as the mob sounds they stand in for" {
    try pinned(&.{
        .{ .sound = .crab_skitter, .like = .step, .over = -6 },
        .{ .sound = .crab_skitter_b, .like = .step, .over = -6 },
        .{ .sound = .crab_clack, .like = .mob_lunge },
        .{ .sound = .crab_clack_b, .like = .mob_lunge, .over = 1 },
        .{ .sound = .crab_whirr, .like = .mob_whine },
        .{ .sound = .crab_clink, .like = .clink },
        .{ .sound = .crab_ring, .like = .scrap, .over = 1 },
    });
}

// lu by the sounds they echo: two mobs clashing as a heavy player blow on one, the swat at
// the bait under its drop
test "the annoying sounds sit by the hits and the drop they echo" {
    try pinned(&.{
        .{ .sound = .mob_clash, .like = .clank_heavy },
        .{ .sound = .bait_swat, .like = .bait_drop, .over = -3 },
    });
}

// lu against what they ride on or stand in for (plans/forms.txt loudness): a paw layer
// about as loud as the step it rides on (heavy: the user 2026-12-04), the roar over a swipe,
// what stands in for the human's a lu under it, the breath far under a step, the growl under
// the swipe
test "the wolf's sounds sit by the sounds they ride on or stand in for" {
    try pinned(&.{
        .{ .sound = .wolf_paw_grass, .like = .step, .over = 0 },
        .{ .sound = .wolf_paw_path, .like = .step_path, .over = -1.5 },
        .{ .sound = .wolf_paw_sand, .like = .step_sand, .over = 2.5 },
        .{ .sound = .wolf_paw_wood, .like = .step_wood, .over = -3.5 },
        .{ .sound = .wolf_paw_wet, .like = .step_wet, .over = -1 },
        .{ .sound = .wolf_scrabble, .like = .roll, .over = -8 },
        .{ .sound = .wolf_roar, .like = .claw, .over = 5 },
        .{ .sound = .wolf_growl, .like = .claw, .over = -4 },
        .{ .sound = .wolf_scrape, .like = .clink, .over = -1 },
        .{ .sound = .wolf_rip, .like = .thwack, .over = -5 },
        .{ .sound = .wolf_yelp, .like = .hurt, .over = -2 },
        .{ .sound = .wolf_whine, .like = .hurt, .over = -6 },
        .{ .sound = .wolf_pant, .like = .tired, .over = -1 },
        .{ .sound = .wolf_breath_in, .like = .step, .over = -12 },
        .{ .sound = .wolf_breath_out, .like = .step, .over = -12 },
        .{ .sound = .wolf_torn, .like = .morph_out, .over = -1 },
    });
}

// lu against the human's: the dash's jet a little over the roll it stands in for (3 db down
// under its servo layer), the servo its low body under it, the landing small, a step's size;
// the charge where the user heard it (round 4 page, option b at -25.4 lufs)
test "the cyborg's sounds sit by the human's they stand in for" {
    try pinned(&.{
        .{ .sound = .cyborg_dash, .like = .roll, .over = 1 },
        .{ .sound = .cyborg_servo, .like = .roll, .over = -6 },
        .{ .sound = .cyborg_land, .like = .step, .over = 1 },
        .{ .sound = .cyborg_charge, .like = .roll, .over = -6.7 },
    });
}

// share of a sound's energy under `hz` (its dc taken out first: a pulse's mean is no body)
fn low_share(sound: recipes.Id, hz: f32) f32 {
    const x = sfx.decoded(sound);
    const dc_pole = 1 - @exp(-std.math.tau * 30 / @as(f32, engine_audio_synth.rate));
    const pole = 1 - @exp(-std.math.tau * hz / @as(f32, engine_audio_synth.rate));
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
// body under 400 hz (dash 0.28, servo 0.01, charge 0.05); the charge ships an octave up (the
// user's pick of round 4): 0.13 under 400 hz, its weight is a narrow tone cap (below)
test "the cyborg's dash, its servo and the charge carry their weight under 400 hz" {
    const floors = [_]struct { sound: recipes.Id, least: f32 }{
        .{ .sound = .cyborg_dash, .least = 0.34 },
        .{ .sound = .cyborg_servo, .least = 0.5 },
        .{ .sound = .cyborg_charge, .least = 0.1 },
    };
    for (floors) |floor| {
        const low = low_share(floor.sound, 400);
        if (low >= floor.least) continue;
        std.debug.print("{t}: {d:.2} under 400 hz\n", .{ floor.sound, low });
        return error.TestUnexpectedResult;
    }
}

// the share of a sound's energy in one narrow tone over 700 hz, frame by frame (1024 samples,
// hann, half overlap): what the user heard as a squeak (round 3's charge ping 0.51)
fn narrow_tone(sound: recipes.Id) f32 {
    const n = 1024;
    const x = sfx.decoded(sound);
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
        const hz = @as(f32, @floatFromInt(best)) * engine_audio_synth.rate / n;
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

fn strikes(sound: recipes.Id) Strikes {
    const frame = engine_audio_synth.rate / 200;
    const x = sfx.decoded(sound);
    var steps: [engine_audio_synth.rate * 11 / 10 / frame]f32 = undefined;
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
            if (out.n == 0) out.first =
                @as(f32, @floatFromInt(f * frame)) / engine_audio_synth.rate;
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
    for ([2][5]recipes.Id{
        cannon_levels,
        punch_levels,
    }, [2]recipes.Id{ .bolt, .thwack }) |levels, like| {
        const over = lufs_of(levels[0]) - lufs_of(like);
        try t.expect(over > -4 and over < 7);
        for (levels[0..4], levels[1..]) |a, b| {
            if (lufs_of(b) <= lufs_of(a) + 1) std.debug.print("{t} not over {t}\n", .{ b, a });
            try t.expect(lufs_of(b) > lufs_of(a) + 1);
        }
    }
}

const cannon_levels = [5]recipes.Id{
    .cyborg_cannon_1, .cyborg_cannon_2, .cyborg_cannon_3, .cyborg_cannon_4, .cyborg_cannon_5,
};

const punch_levels = [5]recipes.Id{
    .cyborg_punch_1, .cyborg_punch_2, .cyborg_punch_3, .cyborg_punch_4, .cyborg_punch_5,
};

// the user 2026-12-07: each punch level its own sound, not one scaled; each lasts 50 ms more
// than the one before (its own parts: the fist's ring at 2, the plate's at 3 and the cave in's
// at 5 are held notes above); 1 to 3 strike at once, 4 vents and 5 draws back before the
// blow, and 5 alone strikes twice
test "the overdrive punch's levels are each their own event, level 5 two blows" {
    const t = std.testing;
    for (punch_levels[0..4], punch_levels[1..]) |a, b| {
        try t.expect(sfx.decoded(b).len > sfx.decoded(a).len + engine_audio_synth.rate / 20);
    }
    for (punch_levels, 0..) |sound, k| {
        const hit = strikes(sound);
        const lead = k >= 3;
        const blows: usize = if (k == 4) 2 else 1;
        if (hit.n == blows and (hit.first > 0.06) == lead and hit.first < 0.12) continue;
        std.debug.print("{t}: {d} strikes, first at {d:.3} s\n", .{ sound, hit.n, hit.first });
        return error.TestUnexpectedResult;
    }
}

// the user 2026-12-07: the three sabers further apart, red and green mightier than blue; blue
// the quick light one, by the human Glowy's swing; red and green 1.5 to 3 lu over it, 0.2 s
// longer, with at least 3 times its share under 150 hz (their sub layers); red torn (bright
// steps, 0.33), green smooth (0.07)
test "the cyborg's sabers: blue quick and light, red torn and green smooth, both mighty" {
    const t = std.testing;
    try t.expect(@abs(lufs_of(.cyborg_saber_1) - lufs_of(.swing_glowy)) < 1);
    try t.expect(sfx.decoded(.cyborg_saber_1).len < engine_audio_synth.rate * 3 / 10);
    for ([_]recipes.Id{ .cyborg_saber_2, .cyborg_saber_3 }) |sound| {
        const over = lufs_of(sound) - lufs_of(.cyborg_saber_1);
        const blue = sfx.decoded(.cyborg_saber_1).len;
        const longer = sfx.decoded(sound).len > blue + engine_audio_synth.rate / 5;
        const sub = low_share(sound, 150) > 3 * low_share(.cyborg_saber_1, 150);
        if (over > 1.5 and over < 3 and longer and sub) continue;
        std.debug.print("{t}: {d:.1} lu over blue, {d:.2} under 150 hz\n", .{
            sound, over, low_share(sound, 150),
        });
        return error.TestUnexpectedResult;
    }
    try t.expect(brightness(.cyborg_saber_2) > 0.25);
    try t.expect(brightness(.cyborg_saber_3) < 0.1);
}

// lu over the mob sound each stands beside: the spot and the stab as loud as the beep and the
// lunge, the count's beeps (every 15 ticks, then 8) and the kick's ratchet a little under, the
// feet under the player's steps, the burst well over a lunge, the death over the scrap
test "the tripod's sounds sit where they should beside the mob sounds" {
    try pinned(&.{
        .{ .sound = .tripod_step, .like = .step, .over = -4.5 },
        .{ .sound = .tripod_step_b, .like = .step, .over = -4.5 },
        .{ .sound = .tripod_spot, .like = .mob_beep, .over = -1 },
        .{ .sound = .tripod_plant, .like = .mob_lunge, .over = -7 },
        .{ .sound = .tripod_tick, .like = .mob_beep, .over = -5 },
        .{ .sound = .tripod_whine, .like = .mob_whine, .over = 0 },
        .{ .sound = .tripod_crack, .like = .mob_lunge, .over = 6 },
        .{ .sound = .tripod_lost, .like = .mob_beep, .over = -6.5 },
        .{ .sound = .tripod_cool, .like = .mob_whine, .over = -6 },
        .{ .sound = .tripod_cock, .like = .mob_whine, .over = -4 },
        .{ .sound = .tripod_stab, .like = .mob_lunge, .over = 0 },
        .{ .sound = .tripod_fold, .like = .clink, .over = -4 },
        .{ .sound = .tripod_unfold, .like = .clink, .over = -5 },
        .{ .sound = .tripod_wake, .like = .mob_whine, .over = 2 },
        .{ .sound = .tripod_death, .like = .scrap, .over = 4 },
    });
}

// lu over the mob sound each stands beside: the herd's whistle carries over the beep, the
// nip's snap a parry cue as loud as a lunge, the trot under the player's steps; the bang the
// loudest mob sound, over the tripod's burst, the hiss a clear tell over a wind up
test "the collie's and the banger's sounds sit where they should beside the mob sounds" {
    try pinned(&.{
        .{ .sound = .collie_whistle, .like = .mob_beep, .over = 1 },
        .{ .sound = .collie_tell, .like = .mob_whine, .over = -4 },
        .{ .sound = .collie_snap, .like = .mob_lunge },
        .{ .sound = .collie_gather, .like = .mob_whine },
        .{ .sound = .collie_gallop, .like = .mob_lunge, .over = -2 },
        .{ .sound = .collie_trot, .like = .step, .over = -5 },
        .{ .sound = .collie_trot_b, .like = .step, .over = -5 },
        .{ .sound = .banger_hiss, .like = .mob_whine, .over = 1 },
        .{ .sound = .banger_bang, .like = .tripod_crack, .over = 1 },
        .{ .sound = .banger_vent, .like = .mob_whine, .over = -3 },
        .{ .sound = .banger_kick, .like = .mob_whine, .over = -3 },
        .{ .sound = .banger_stomp, .like = .mob_lunge, .over = -1 },
        .{ .sound = .banger_ring, .like = .nova, .over = -1 },
    });
}

// a throat (roar, growl) under this; the roar read as a brush at 0.73 (the user 2026-12-04)
const voice_brightness = 0.05;

// how bright a sound is: the energy of its sample to sample steps over its energy (a low
// tone near 0, white noise near 2): hiss under a voice shows here, not in its loudness
fn brightness(sound: recipes.Id) f32 {
    const x = sfx.decoded(sound);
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
    for ([_]recipes.Id{ .wolf_roar, .wolf_growl }) |sound| {
        if (brightness(sound) < voice_brightness) continue;
        std.debug.print("{t}: brightness {d:.3}\n", .{ sound, brightness(sound) });
        return error.TestUnexpectedResult;
    }
}

test "level up: a second long, nearly as loud as a pickup, no clipping, the knock softer" {
    const x = sfx.decoded(.level_up);
    try std.testing.expect(
        x.len > engine_audio_synth.rate * 8 / 10 and x.len < engine_audio_synth.rate * 12 / 10,
    );
    var peak: u16 = 0;
    for (x) |v| peak = @max(peak, @abs(v));
    try std.testing.expect(peak < 30000);
    try pinned(&.{.{ .sound = .level_up, .like = .pickup, .over = -1.5 }});
    try std.testing.expect(lufs_of(.skilltree_knock) < lufs_of(.level_up) - 6);
}

// the user 2026-12-14 ("you miss the sounds still"): the flare under each swing was 9 lu under
// its hum, lost in play; level 2 burns about as loud as the hum, level 3 well over it
test "Glowy's fire is heard: level 2 by its hum, level 3 well over level 2" {
    const fires = [_][3]recipes.Id{
        .{ .swing_glowy, .glowy_fire_swing_2, .glowy_fire_swing_3 },
        .{ .glowy_flick, .glowy_fire_flick_2, .glowy_fire_flick_3 },
        .{ .glowy_whirl, .glowy_fire_whirl_2, .glowy_fire_whirl_3 },
        .{ .glowy_late, .glowy_fire_late_2, .glowy_fire_late_3 },
        .{ .glowy_throw, .glowy_fire_throw_2, .glowy_fire_throw_3 },
        .{ .glowy_spin, .glowy_fire_spin_2, .glowy_fire_spin_3 },
    };
    var bad = false;
    for (fires) |row| {
        const by_hum = lufs_of(row[1]) - lufs_of(row[0]);
        const hotter = lufs_of(row[2]) - lufs_of(row[1]);
        if (by_hum > -2 and hotter > 2.5) continue;
        std.debug.print("{t}: {d:.1} lu by its hum, {d:.1} hotter\n", .{ row[1], by_hum, hotter });
        bad = true;
    }
    try std.testing.expect(!bad);
}

// the user 2026-12-14: the heavies' bell under every Reach blow, smaller: the tap well under
// the bell, the thrusts' ring between them, each level louder than the one before
test "Reach's smaller bells: a tap under the ring under the heavies' bell, by level" {
    const t = std.testing;
    const levels = [_][3]recipes.Id{
        .{ .reach_tap_1, .reach_ring_1, .reach_bell_1 },
        .{ .reach_tap_2, .reach_ring_2, .reach_bell_2 },
        .{ .reach_tap_3, .reach_ring_3, .reach_bell_3 },
    };
    for (levels) |row| {
        const tap_under = lufs_of(row[2]) - lufs_of(row[0]);
        const ring_under = lufs_of(row[2]) - lufs_of(row[1]);
        if (tap_under > 5 and ring_under > 2 and ring_under < tap_under) continue;
        std.debug.print("{t}: {d:.1} lu under, {t}: {d:.1} lu under\n", .{
            row[0], tap_under, row[1], ring_under,
        });
        return error.TestUnexpectedResult;
    }
    for (levels[0..2], levels[1..]) |a, b| try t.expect(lufs_of(b[0]) > lufs_of(a[0]));
}
