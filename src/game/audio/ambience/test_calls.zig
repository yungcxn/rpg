//! tests: live calls by day and night, water, crickets and the relics' ping and creak

const std = @import("std");
const engine = @import("engine");
const calls = @import("calls.zig");
const sfx = @import("../sfx.zig");
const ambience = @import("../ambience.zig");
const probe = @import("probe.zig");
const chorus_ticks = ambience.chorus_ticks;
const far_quiet = Heard.far_quiet;
const chorus_calls_most = ambience.chorus_calls_most;
const Counts = probe.Counts;
const day_birds = probe.day_birds;
const night_calls = probe.night_calls;
const near_loud = Heard.near_loud;
const pitch_jitter = Heard.pitch_jitter;
const cicada = ambience.cicada;
const call_gap_ticks = ambience.call_gap_ticks;
const crickets = @import("beds.zig").crickets;
const call = engine.call;
const Rng = @import("engine").Rng;
const recipes = @import("recipes");

const Heard = ambience.Heard;
const Where = ambience.Where;
const sounds = ambience.sounds;
const far = ambience.far;
const ticks_per_second = Rng.ticks_per_second;
const falloff = Heard.falloff;
const at_hour = probe.at_hour;
const near_to = probe.near_to;
const bed_gain = probe.bed_gain;
const heard = probe.heard;
const called = probe.called;
const total = probe.total;
const index_of = probe.index_of;
const Mixer = engine.Mixer;
const RelicSound = ambience.RelicSound;
const relic_away = ambience.relic_away;
const relic_heard = ambience.relic_heard;
test "birds by day, the night's callers and crickets at night, water only near water" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const noon = called(0, ten, .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } });
    try t.expect(total(noon, &day_birds) >= 5);
    try t.expectEqual(@as(u32, 0), total(noon, &night_calls));
    try t.expectEqual(@as(u32, 0), heard(0, ten, .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } })
        .get(.water));
    const dark: Where = .{ .tick = 0, .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } };
    const night = called(0, ten, dark);
    try t.expectEqual(@as(u32, 0), total(night, &day_birds));
    try t.expect(heard(0, 60 * ticks_per_second, dark).get(.water) >= 10);
    for (crickets) |c| try t.expect(bed_gain(sounds(dark), c) > 0);
    var day = dark;
    day.hour = 12;
    for (crickets) |c| try t.expectEqual(@as(u8, 0), bed_gain(sounds(day), c));
}

test "species by place: lark over the field, wren in the forest, reed bird at the pond" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const field = called(0, ten, .{ .tick = 0, .hour = 9, .at = .{ 0, 0 } });
    try t.expect(field[index_of(&calls.lark)] >= 3 and field[index_of(&calls.yellowhammer)] >= 2);
    try t.expectEqual(@as(u32, 0), field[index_of(&calls.wren)] + field[index_of(&calls.coot)]);
    const woods = called(0, ten, at_hour(9, near_to(.forest, 0)));
    const forest_birds = [_]*const call.Call{
        &calls.wren, &calls.chaffinch, &calls.great_tit, &calls.blackbird, &calls.pigeon,
    };
    for (forest_birds) |b| try t.expect(woods[index_of(b)] >= 2);
    const strays = woods[index_of(&calls.lark)] + woods[index_of(&calls.reed_warbler)];
    try t.expectEqual(@as(u32, 0), strays);
    const pond = called(0, ten, at_hour(9, near_to(.water, 0)));
    try t.expect(pond[index_of(&calls.reed_warbler)] >= 4 and pond[index_of(&calls.coot)] >= 2);
    try t.expectEqual(@as(u32, 0), pond[index_of(&calls.lark)]);
    for ([_]Counts{ field, woods, pond }) |n| try t.expect(n[index_of(&calls.crow)] >= 1);
}

test "a dawn chorus, a midday lull" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const at = struct {
        fn birds(hour: f32) u32 {
            const w = at_hour(hour, near_to(.forest, 3));
            return total(called(0, ten, w), &day_birds);
        }
    }.birds;
    const dawn = at(6);
    const morning = at(9);
    const noon = at(13);
    try t.expect(dawn > 2 * morning and morning > noon + noon / 3);
    try t.expectEqual(@as(u32, 0), at(3));
}

test "callers start at random ticks: gaps short and long (poisson), some answered" {
    const t = std.testing;
    const w: Where = .{ .tick = 0, .hour = 9, .near = near_to(.forest, 0), .at = .{ 0, 0 } };
    var last: ?u32 = null;
    var shortest: u32 = std.math.maxInt(u32);
    var longest: u32 = 0;
    var spans: u32 = 0;
    var gaps: u32 = 0;
    var answered: u32 = 0;
    var x = w;
    for (0..60 * 60 * ticks_per_second) |i| {
        x.tick = @intCast(i);
        for (sounds(x).calls.slice()) |e| {
            if (e.call != &calls.wren) continue;
            answered += @intFromBool(e.answers > 0);
            if (last) |l| {
                shortest = @min(shortest, x.tick - l);
                longest = @max(longest, x.tick - l);
                spans += x.tick - l;
                gaps += 1;
            }
            last = x.tick;
        }
    }
    const mean = spans / gaps;
    try t.expect(gaps >= 30 and shortest < mean / 4 and longest > 2 * mean);
    try t.expect(answered > gaps / 5 and answered < gaps * 3 / 4);
}

test "the night: owl pairs and steps by the forest, a nightjar over the field, a far fox" {
    const t = std.testing;
    const half_hour = 30 * 60 * ticks_per_second;
    const woods = called(0, half_hour, .{
        .tick = 0,
        .hour = 23,
        .near = near_to(.forest, 1),
        .at = .{ 0, 0 },
    });
    try t.expect(woods[index_of(&calls.owl)] >= 4 and woods[index_of(&calls.ke_wick)] >= 4);
    try t.expect(woods[index_of(&calls.steps)] >= 4 and woods[index_of(&calls.twig)] >= 4);
    const field = called(0, half_hour, .{ .tick = 0, .hour = 23, .at = .{ 0, 0 } });
    const nightjar = index_of(&calls.nightjar);
    try t.expect(field[nightjar] >= 4 and woods[nightjar] * 3 < field[nightjar]);
    try t.expectEqual(@as(u32, 0), total(field, &.{ &calls.owl, &calls.ke_wick, &calls.steps }));
    const fox = woods[index_of(&calls.fox)] + field[index_of(&calls.fox)];
    try t.expect(fox >= 2 and fox <= 30);
    var x: Where = .{ .tick = 0, .hour = 1, .at = .{ 0, 0 } };
    for (0..half_hour) |i| {
        x.tick = @intCast(i);
        for (sounds(x).calls.slice()) |e| if (e.call == &calls.fox) try t.expect(e.far >= 170);
    }
}

test "far calls are quieter: the gain falls with how far" {
    var h: Heard = .{};
    h.call_from(&calls.crow, 1, 0, 0, 0);
    h.call_from(&calls.crow, 1, 0, 255, 0);
    try std.testing.expectEqual(@as(u8, near_loud), h.calls.items[0].gain);
    try std.testing.expectEqual(@as(u8, near_loud - far_quiet), h.calls.items[1].gain);
}

test "one shots wander a little in pitch and loudness" {
    const t = std.testing;
    var pitches = std.AutoHashMapUnmanaged(i8, void).empty;
    defer pitches.deinit(t.allocator);
    var gains = std.AutoHashMapUnmanaged(u8, void).empty;
    defer gains.deinit(t.allocator);
    for (0..5 * 60 * ticks_per_second) |i| {
        const h = sounds(.{ .tick = @intCast(i), .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } });
        const water = h.shots.of(.water) orelse continue;
        const p = water.pitch;
        try t.expect(@abs(p) <= pitch_jitter);
        try pitches.put(t.allocator, p, {});
        try gains.put(t.allocator, water.gain, {});
    }
    try t.expect(pitches.count() >= 8 and gains.count() >= 8);
}

test "cicadas sing in choruses by day, never as a drone, the higurashi at dusk" {
    const t = std.testing;
    var noon_calls: u32 = 0;
    var longest_quiet: u32 = 0;
    var last: u32 = 0;
    for (0..ten_minutes) |i| {
        const tick: u32 = @intCast(i);
        const c = cicada(tick, 12) orelse continue;
        try t.expect(c == &calls.cicada or c == &calls.cicada_abura);
        noon_calls += 1;
        longest_quiet = @max(longest_quiet, tick - last);
        last = tick;
    }
    try t.expect(noon_calls >= 20 and noon_calls <= 10 * 20 * chorus_calls_most);
    try t.expect(longest_quiet >= chorus_ticks);
    var dusk: u32 = 0;
    for (0..ten_minutes) |i| {
        const c = cicada(@intCast(i), 18) orelse continue;
        try t.expectEqual(&calls.higurashi, c);
        dusk += 1;
    }
    try t.expect(dusk > 0);
    for (0..ten_minutes) |i| try t.expect(cicada(@intCast(i), 23) == null);
}

test "cicada calls never overlap each other" {
    var last: ?u32 = null;
    for (0..20 * 60 * ticks_per_second) |i| {
        const tick: u32 = @intCast(i);
        if (cicada(tick, 12) == null) continue;
        if (last) |l| try std.testing.expect(tick - l >= call_gap_ticks);
        last = tick;
    }
}

test "a cicada call ends before the next one of its chorus starts" {
    for ([_]*const call.Call{ &calls.cicada, &calls.cicada_abura, &calls.higurashi }) |c| {
        var most: u64 = 0;
        for (1..20) |seed| {
            var voice: call.Voice = .{};
            voice.start(.{ .call = c, .seed = @intCast(seed * 7919), .gain = 255, .pan = 0 });
            var frames: u64 = 0;
            var dry: [2 * 256]i32 = undefined;
            var send: [256]i32 = undefined;
            while (voice.first != null) : (frames += 256) {
                @memset(&dry, 0);
                voice.add(&dry, &send);
            }
            most = @max(most, frames);
        }
        try std.testing.expect(most * ticks_per_second < call_gap_ticks * engine.synth.rate);
    }
}

test "places: frogs and water louder nearer the pond, woodpecker by day" {
    const t = std.testing;
    const minutes = 5 * 60 * ticks_per_second;
    const pond: Where = .{ .tick = 0, .hour = 22, .water = .{ 16, 0 }, .at = .{ 0, 0 } };
    const frogs = called(0, minutes, pond);
    try t.expect(frogs[index_of(&calls.frog)] + frogs[index_of(&calls.frog_trill)] >= 30);
    var pond_day = pond;
    pond_day.hour = 12;
    const pond_noon = called(0, minutes, pond_day);
    try t.expectEqual(@as(u32, 0), pond_noon[index_of(&calls.frog)] +
        pond_noon[index_of(&calls.frog_trill)]);
    const dry_where: Where = .{ .tick = 0, .hour = 22, .at = .{ 0, 0 } };
    const dry = called(0, minutes, dry_where);
    try t.expectEqual(@as(u32, 0), dry[index_of(&calls.frog)] + dry[index_of(&calls.frog_trill)]);
    try t.expectEqual(@as(u32, 0), heard(0, minutes, dry_where).get(.water));
    const woods: Where = .{ .tick = 0, .hour = 10, .near = near_to(.forest, 2), .at = .{ 0, 0 } };
    const woods_day = called(0, minutes, woods);
    try t.expect(woods_day[index_of(&calls.woodpecker)] >= 5);
    var woods_late = woods;
    woods_late.hour = 23;
    try t.expectEqual(@as(u32, 0), called(0, minutes, woods_late)[index_of(&calls.woodpecker)]);
}

test "falloff: full at the source, quieter away, silent at the reach" {
    const t = std.testing;
    try t.expectEqual(@as(u8, sfx.full), falloff(0, 6));
    try t.expect(falloff(2, 6) < sfx.full and falloff(2, 6) > falloff(4, 6));
    try t.expectEqual(@as(u8, 0), falloff(6, 6));
    try t.expectEqual(@as(u8, 0), falloff(9, 6));
}

test "sounds from a place come from its side, louder nearer" {
    const t = std.testing;
    var left: ?Heard = null;
    var right: ?Heard = null;
    for (0..10 * 60 * ticks_per_second) |i| {
        const tick: u32 = @intCast(i);
        const far_left: [2]f32 = .{ -60, 0 };
        const l = sounds(.{ .tick = tick, .hour = 22, .water = far_left, .at = .{ 0, 0 } });
        if (l.shots.of(.water) != null) left = l;
        const near_right: [2]f32 = .{ 20, 10 };
        const r = sounds(.{ .tick = tick, .hour = 22, .water = near_right, .at = .{ 0, 0 } });
        if (r.shots.of(.water) != null) right = r;
    }
    try t.expect(left.?.shots.of(.water).?.pan < 0 and right.?.shots.of(.water).?.pan > 0);
    try t.expect(left.?.shots.of(.water).?.gain < right.?.shots.of(.water).?.gain);
}

test "a bang near: the day's birds keep quiet, the other sounds go on" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var scared = noon;
    scared.scared = true;
    try t.expect(total(called(0, ten, noon), &day_birds) >= 5);
    try t.expectEqual(@as(u32, 0), total(called(0, ten, scared), &day_birds));
    const cicadas = called(0, ten, scared);
    try t.expect(cicadas[index_of(&calls.cicada)] + cicadas[index_of(&calls.cicada_abura)] > 0);
}

const ten_minutes = 10 * 60 * ticks_per_second;

fn live(s: RelicSound) *const call.Call {
    return switch (s) {
        .ping => &calls.relic_ping,
        .creak => &calls.relic_creak,
    };
}

fn baked(s: RelicSound) recipes.Id {
    return switch (s) {
        .ping => .ping,
        .creak => .creak,
    };
}

test "relics: pings and creaks only near them, never a baked shot, creaks twice as often in wind" {
    const t = std.testing;
    const by: Where = .{ .tick = 0, .hour = 12, .near = near_to(.relic, 1), .at = .{ 0, 0 } };
    const still = called(0, ten_minutes, by);
    const pings = still[index_of(&calls.relic_ping)];
    const creaks = still[index_of(&calls.relic_creak)];
    try t.expect(pings >= 70 and pings <= 130);
    try t.expect(creaks >= 25 and creaks <= 60);
    var windy = by;
    windy.weather = .{ .kind = .windy, .strength = 1 };
    const gusts = called(0, ten_minutes, windy)[index_of(&calls.relic_creak)];
    try t.expect(gusts >= creaks * 3 / 2 and gusts <= creaks * 3);

    var away = by;
    away.near = near_to(.relic, relic_heard);
    const gone = called(0, ten_minutes, away);
    try t.expectEqual(0, gone[index_of(&calls.relic_ping)] + gone[index_of(&calls.relic_creak)]);

    const shots = probe.heard(0, ten_minutes, by);
    try t.expectEqual(0, shots.get(.ping) + shots.get(.creak));
}

test "relics: each tile away duller, wetter and quieter, every call its own singer" {
    const t = std.testing;
    for ([_]RelicSound{ .ping, .creak }) |s| {
        for (1..relic_heard) |tiles| {
            try t.expect(relic_away(s, @intCast(tiles)) > relic_away(s, @intCast(tiles - 1)));
        }
        for (relic_heard..256) |tiles| {
            try t.expectEqual(relic_away(s, relic_heard - 1), relic_away(s, @intCast(tiles)));
        }
    }
    var seeds: [2]?u32 = .{ null, null };
    var same_seed: u32 = 0;
    const by: Where = .{ .tick = 0, .hour = 12, .near = near_to(.relic, 0), .at = .{ 0, 0 } };
    var w = by;
    for (0..ten_minutes) |i| {
        w.tick = @intCast(i);
        const h = ambience.sounds(w);
        for (h.calls.slice()) |c| {
            const slot: usize = if (c.call == &calls.relic_ping) 0 else if (c.call ==
                &calls.relic_creak) 1 else continue;
            if (seeds[slot] == c.seed) same_seed += 1;
            seeds[slot] = c.seed;
        }
    }
    try t.expectEqual(0, same_seed);
}

const take_seeds = 32;
const seed_stride = 7919;
const take_seconds = std.enums.EnumArray(RelicSound, u32).init(.{ .ping = 2, .creak = 3 });

// lufs of `take_seeds` takes as the game plays them `tiles` from a relic, each alone through
// the mixer in the place's room, panned as the game scatters them: the old baked clip with its
// gain and pitch jitter, or the live call
fn takes_lufs(s: RelicSound, tiles: u8, is_live: bool) !f32 {
    const rate = engine.synth.rate;
    const channels = Mixer.channels;
    const frames = take_seconds.get(s) * rate;
    const out = try std.testing.allocator.alloc(i16, frames * channels);
    defer std.testing.allocator.free(out);
    const mixer = try std.testing.allocator.create(Mixer);
    defer std.testing.allocator.destroy(mixer);
    var loudness: engine.Meter.Loudness = .init(rate, channels);
    const by: Where = .{ .tick = 0, .hour = 12, .near = near_to(.relic, tiles), .at = .{ 0, 0 } };
    const room = ambience.sounds(by).room;
    for (1..take_seeds + 1) |k| {
        const tick: u32 = @intCast(k * seed_stride);
        mixer.* = .{};
        mixer.set_room(room);
        var h: Heard = .{ .tick = tick };
        const pan = Heard.scatter(Rng.mix(tick, 2));
        if (is_live) {
            h.call_from(live(s), Rng.hash(tick, 1), pan, relic_away(s, tiles), 0);
            mixer.play_call(h.calls.items[0]);
        } else {
            h.add(baked(s), Heard.falloff(@floatFromInt(tiles), relic_heard), pan);
            const shot = h.shots.items[0];
            mixer.play(sfx.clip(shot.sound), shot.gain, shot.pan, shot.pitch);
        }
        mixer.mix(out);
        loudness.add(out);
    }
    return loudness.integrated() orelse -std.math.inf(f32);
}

const near_within_lu = 1.0;
const farthest_under_lu = 3.0;

test "exhaustive: relics: within 1 lu of the baked sounds near, quieter every tile away" {
    try @import("engine").exhaustive.optimized_only();
    const t = std.testing;
    for ([_]RelicSound{ .ping, .creak }) |s| {
        const old = try takes_lufs(s, 0, false);
        const near = try takes_lufs(s, 0, true);
        try t.expect(@abs(near - old) <= near_within_lu);
        var last = near;
        for (1..relic_heard) |tiles| {
            const now = try takes_lufs(s, @intCast(tiles), true);
            try t.expect(now < last);
            last = now;
        }
        try t.expect(last <= near - farthest_under_lu);
    }
}
